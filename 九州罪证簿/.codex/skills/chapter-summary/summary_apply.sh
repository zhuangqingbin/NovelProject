#!/usr/bin/env bash
# summary_apply: 按结构化 JSON 输入，机械更新 summaries/** 三份 dashboard + chapters_info.tsv + 定稿正文 + archive。
# Usage: bash .codex/skills/chapter-summary/summary_apply.sh <path/to/input.json>
set -euo pipefail

INPUT="${1:-}"
[[ -s "$INPUT" ]] || { echo "summary_apply_failed:input_missing:$INPUT" >&2; exit 1; }

command -v jq >/dev/null 2>&1 || { echo "summary_apply_failed:jq_unavailable" >&2; exit 1; }

CHAPTER=$(jq -r '.chapter_id' "$INPUT")
[[ "$CHAPTER" =~ ^ch[0-9]{3}$ ]] \
  || { echo "summary_apply_failed:invalid_chapter_id:$CHAPTER" >&2; exit 1; }

ROLLING=summaries/rolling-summary.md
CONTINUITY=summaries/continuity-dashboard.md
STABLE=summaries/stable-facts-dashboard.md
CHAPTERS_TSV=summaries/chapters_info.tsv

ANTI="manuscript/chapters/${CHAPTER}/proses/version1-anti.md"
if [[ ! -f "$ANTI" ]]; then
  ANTI=$(ls manuscript/chapters/${CHAPTER}/proses/version*-anti.md 2>/dev/null | sort -V | tail -1)
fi
[[ -s "$ANTI" ]] || { echo "summary_apply_failed:anti_missing:$ANTI" >&2; exit 1; }

# ---------------------------------------------------------------------------
# rebuild_rolling_summary <chapter_id> <new_entry> <prior_override_or_empty>
#
# Reads $ROLLING, merges all existing ### chNNN blocks with the new entry,
# sorts by chapter id, applies the 5-chapter sliding window, and rewrites
# $ROLLING with the canonical structure defined in spec §II.2.
# bash 3.2 compatible (no associative arrays; uses tmp dir as a map).
# ---------------------------------------------------------------------------
rebuild_rolling_summary() {
  local chapter_id="$1"
  local new_entry="$2"
  local prior_override="$3"

  local blk_dir
  blk_dir="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$blk_dir'" RETURN

  # ---- 1. Parse existing ### chNNN blocks from $ROLLING ----
  # Each block: from "^### chNNN" to (next "^### ch" or "^## " or EOF), exclusive.
  # Write each block to $blk_dir/<id>.md
  if [[ -f "$ROLLING" ]]; then
    awk '
      /^### ch[0-9][0-9][0-9]/ {
        if (cur_id != "") {
          # flush previous block (strip trailing blank lines)
          out = ""
          for (i = 1; i <= n; i++) out = out lines[i] "\n"
          print out > (blk_dir "/" cur_id ".md")
        }
        cur_id = substr($0, 5, 6)   # "chNNN"
        n = 1; lines[1] = $0
        next
      }
      cur_id != "" && /^## / {
        # hit next section header — flush and stop collecting
        out = ""
        for (i = 1; i <= n; i++) out = out lines[i] "\n"
        print out > (blk_dir "/" cur_id ".md")
        cur_id = ""
        n = 0
        next
      }
      cur_id != "" {
        n++; lines[n] = $0
        next
      }
    ' blk_dir="$blk_dir" "$ROLLING"
    # flush last block if file ended while inside a block
    # (awk END block handles this inline above — but awk print in END needs the
    #  variable in scope; rewrite with a simpler two-pass approach below if needed)
  fi

  # awk above may not flush the last block when EOF is reached inside a block.
  # Use a second awk pass dedicated to the last block only if blk_dir is missing it.
  if [[ -f "$ROLLING" ]]; then
    awk '
      /^### ch[0-9][0-9][0-9]/ {
        if (cur_id != "") {
          # not the last — already handled; reset
        }
        cur_id = substr($0, 5, 6)
        n = 1; lines[1] = $0
        next
      }
      cur_id != "" && /^## / {
        cur_id = ""; n = 0; next
      }
      cur_id != "" { n++; lines[n] = $0; next }
      END {
        if (cur_id != "") {
          out = ""
          for (i = 1; i <= n; i++) out = out lines[i] "\n"
          printf "%s", out > (blk_dir "/" cur_id ".md")
        }
      }
    ' blk_dir="$blk_dir" "$ROLLING"
  fi

  # ---- 2. Parse existing ## 前情压缩 body (for null-override preserve) ----
  local existing_prior=""
  if [[ -f "$ROLLING" ]]; then
    existing_prior="$(awk '
      /^## 前情压缩/ { in_block=1; next }
      in_block && /^## /  { exit }
      in_block { print }
    ' "$ROLLING" | sed '/[^[:space:]]/,$!d' | sed -e 's/[[:space:]]*$//')"
  fi

  # ---- 3. Parse existing ## 读取约定 body ----
  local convention_body=""
  if [[ -f "$ROLLING" ]]; then
    convention_body="$(awk '
      /^## 读取约定/ { in_block=1; next }
      in_block && /^## / { exit }
      in_block { print }
    ' "$ROLLING")"
  fi

  # ---- 4. Upsert new entry (overwrite same id → idempotency) ----
  printf '%s\n' "$new_entry" > "$blk_dir/${chapter_id}.md"

  # ---- 5. Collect and sort all ids ----
  local sorted_ids_file
  sorted_ids_file="$(mktemp)"
  # shellcheck disable=SC2064
  trap "rm -f '$sorted_ids_file'; rm -rf '$blk_dir'" RETURN

  # List ch*.md files → extract id → sort -V
  for f in "$blk_dir"/ch*.md; do
    [[ -f "$f" ]] || continue
    basename "$f" .md
  done | sort -V > "$sorted_ids_file"

  local total
  total=$(wc -l < "$sorted_ids_file" | tr -d ' ')

  # ---- 6. Compute zones ----
  local archive_count near_count
  if (( total > 5 )); then
    archive_count=$(( total - 5 ))
    near_count=5
  else
    archive_count=0
    near_count=$total
  fi

  # Read sorted ids into positional-safe variables via temp arrays
  # bash 3.2: read into array with mapfile-free approach
  local all_ids=()
  while IFS= read -r id; do
    [[ -n "$id" ]] && all_ids+=("$id")
  done < "$sorted_ids_file"
  rm -f "$sorted_ids_file"

  local archive_ids=()
  local near_ids=()
  local i
  for (( i=0; i<archive_count; i++ )); do
    archive_ids+=("${all_ids[$i]}")
  done
  for (( i=archive_count; i<total; i++ )); do
    near_ids+=("${all_ids[$i]}")
  done

  # ---- 7. Build prior section ----
  local prior_title prior_body
  if (( archive_count == 0 )); then
    prior_title="## 前情压缩（暂无归档章节）"
    prior_body="当前已定稿章节数未超过 5 章，暂不启用前情压缩。"
  else
    local arch_first arch_last
    arch_first="${archive_ids[0]}"
    arch_last="${archive_ids[$(( archive_count - 1 ))]}"
    prior_title="## 前情压缩（归档章节：${arch_first}-${arch_last}）"
    if [[ -n "$prior_override" && "$prior_override" != "null" ]]; then
      prior_body="$prior_override"
    elif [[ -n "$existing_prior" ]]; then
      prior_body="$existing_prior"
    else
      prior_body="（前情压缩待补）"
    fi
  fi

  # ---- 8. Build archive section body ----
  local archive_section
  if (( archive_count == 0 )); then
    archive_section="当前已定稿章节数未超过 5 章，暂无归档详细。"
  else
    archive_section=""
    for id in "${archive_ids[@]}"; do
      local blk
      blk="$(cat "$blk_dir/${id}.md")"
      # strip trailing newlines then add exactly one blank line separator
      blk="${blk%$'\n'}"
      archive_section="${archive_section}${blk}"$'\n\n'
    done
    # strip final trailing newline pair
    archive_section="${archive_section%$'\n\n'}"
  fi

  # ---- 9. Write canonical rolling-summary.md ----
  local tmp_out
  tmp_out="$(mktemp)"

  {
    printf '## 读取约定\n'
    printf '%s\n' "$convention_body"
    printf '\n%s\n' "$prior_title"
    printf '\n%s\n' "$prior_body"
    printf '\n## 近章详细\n'
    for id in "${near_ids[@]}"; do
      printf '\n'
      cat "$blk_dir/${id}.md"
    done
    printf '\n## 归档详细\n\n'
    printf '%s\n' "$archive_section"
  } > "$tmp_out"

  mv "$tmp_out" "$ROLLING" \
    || { echo "summary_apply_failed:rolling_rebuild:mv_failed" >&2; exit 1; }
}

# 1. rolling-summary: rebuild with sliding archive
NEAR_ENTRY=$(jq -r '.rolling_summary.near_detail_entry // ""' "$INPUT")
PRIOR_OVERRIDE=$(jq -r '.rolling_summary.prior_compression_override // ""' "$INPUT")

if [[ -n "$NEAR_ENTRY" ]]; then
  rebuild_rolling_summary "$CHAPTER" "$NEAR_ENTRY" "$PRIOR_OVERRIDE"
fi

# 2. continuity: hot upserts + cold downgrades
HOT_LN_TOTAL=$(jq -r '.continuity_dashboard.hot_upserts | length' "$INPUT")
for ((i=0; i<HOT_LN_TOTAL; i++)); do
  KEY=$(jq -r ".continuity_dashboard.hot_upserts[$i].key" "$INPUT")
  BODY=$(jq -r ".continuity_dashboard.hot_upserts[$i].body" "$INPUT")

  if grep -Fq -- "- $KEY" "$CONTINUITY"; then
    tmp="$(mktemp)"
    key_escaped=$(printf '%s' "$KEY" | sed -e 's/[\/&]/\\&/g')
    body_escaped=$(printf '%s' "$BODY" | sed -e 's/[\/&]/\\&/g')
    sed "s|^- ${key_escaped}.*|${body_escaped}|" "$CONTINUITY" > "$tmp"
    mv "$tmp" "$CONTINUITY"
  else
    COLD_LN=$(grep -n '^## 冷区' "$CONTINUITY" | head -1 | cut -d: -f1 || true)
    if [[ -n "$COLD_LN" ]]; then
      INSERT_LN=$((COLD_LN - 1))
      tmp="$(mktemp)"
      { sed -n "1,${INSERT_LN}p" "$CONTINUITY"; printf '%s\n' "$BODY"; sed -n "${COLD_LN},\$p" "$CONTINUITY"; } > "$tmp"
      mv "$tmp" "$CONTINUITY"
    else
      printf '\n%s\n' "$BODY" >> "$CONTINUITY"
    fi
  fi
done

# 3. stable-facts: upserts
STABLE_TOTAL=$(jq -r '.stable_facts.upserts | length' "$INPUT")
for ((i=0; i<STABLE_TOTAL; i++)); do
  SECTION=$(jq -r ".stable_facts.upserts[$i].section" "$INPUT")
  LABEL=$(jq -r ".stable_facts.upserts[$i].label" "$INPUT")
  UNTIL=$(jq -r ".stable_facts.upserts[$i].until" "$INPUT")
  SOURCES=$(jq -r ".stable_facts.upserts[$i].sources // \"\"" "$INPUT")
  CONTENT=$(jq -r ".stable_facts.upserts[$i].content" "$INPUT")
  CONSTRAINT=$(jq -r ".stable_facts.upserts[$i].constraint // \"\"" "$INPUT")
  STATUS=$(jq -r ".stable_facts.upserts[$i].status // \"待人工接入 planning\"" "$INPUT")
  NOTE=$(jq -r ".stable_facts.upserts[$i].note // \"\"" "$INPUT")

  SEC_LN=$(grep -n "^### ${SECTION}" "$STABLE" | head -1 | cut -d: -f1 || true)
  [[ -n "$SEC_LN" ]] || { echo "summary_apply_failed:stable_section_missing:$SECTION" >&2; exit 1; }

  NEXT_SEC_LN=$(awk -v s="$SEC_LN" 'NR>s && /^### /{print NR-1; exit}' "$STABLE")
  [[ -z "$NEXT_SEC_LN" ]] && NEXT_SEC_LN=$(wc -l < "$STABLE")

  ENTRY="#### ${LABEL}
- 截至：${UNTIL}
- 来源章节：${SOURCES}
- 事实内容：${CONTENT}
- 对后续约束：${CONSTRAINT}
- 当前状态：${STATUS}
- 备注：${NOTE}
"

  tmp="$(mktemp)"
  { sed -n "1,${NEXT_SEC_LN}p" "$STABLE"; printf '\n%s\n' "$ENTRY"; sed -n "$((NEXT_SEC_LN+1)),\$p" "$STABLE"; } > "$tmp"
  mv "$tmp" "$STABLE"
done

# 4. chapters_info.tsv append
ROW=$(jq -r '.chapters_info_row' "$INPUT")
[[ -n "$ROW" ]] || { echo "summary_apply_failed:chapters_info_row_missing" >&2; exit 1; }
if [[ ! -f "$CHAPTERS_TSV" ]]; then
  printf 'chapter_id\ttitle\tword_count\tone_line_summary\tvolume\tfinal_version\tarticle_score\tdecision\tthreshold\thard_blockers\tmajor_risks\tminor_risks\tlongline_focus\tending_hook\tfinalized_at\n' > "$CHAPTERS_TSV"
fi
printf '%s\n' "$ROW" >> "$CHAPTERS_TSV"

# 5. Finalized chapter copy
cp "$ANTI" "manuscript/chapters/${CHAPTER}.md" \
  || { echo "summary_apply_failed:chapter_cp:$ANTI" >&2; exit 1; }

# 6. Archive
if [[ -x scripts/archive_chapter.sh ]]; then
  ARCHIVE=scripts/archive_chapter.sh
elif [[ -x ../scripts/archive_chapter.sh ]]; then
  ARCHIVE=../scripts/archive_chapter.sh
else
  echo "summary_apply_failed:archive_script_missing" >&2
  exit 1
fi

"$ARCHIVE" . "$CHAPTER" \
  || { echo "summary_apply_failed:archive_failed" >&2; exit 1; }

echo "summary_apply_ok:${CHAPTER}"
