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

# Always pick the highest-numbered version*-anti.md. Revised chapters have
# v1, v2, ... and the finalized copy must be the latest approved version.
ANTI=$(ls manuscript/chapters/${CHAPTER}/proses/version*-anti.md 2>/dev/null | sort -V | tail -1)
[[ -s "$ANTI" ]] || { echo "summary_apply_failed:anti_missing:$ANTI" >&2; exit 1; }

replace_markdown_block_by_header() {
  local file="$1"
  local header="$2"
  local body="$3"
  local tmp
  local body_file
  tmp="$(mktemp)"
  body_file="$(mktemp)"
  printf '%s\n' "$body" > "$body_file"

  awk -v header="$header" -v body_file="$body_file" '
    function print_body(path, line) {
      while ((getline line < path) > 0) print line
      close(path)
    }
    BEGIN { skipping = 0; replaced = 0 }
    {
      if (!skipping && $0 == header) {
        print_body(body_file)
        replaced = 1
        skipping = 1
        next
      }
      if (skipping) {
        if ($0 ~ /^#### / || $0 ~ /^### / || $0 ~ /^## /) {
          skipping = 0
          print
        }
        next
      }
      print
    }
  ' "$file" > "$tmp"

  mv "$tmp" "$file"
  rm -f "$body_file"
}

upsert_stable_fact_entry() {
  local file="$1"
  local section_header="$2"
  local label_header="$3"
  local entry="$4"
  local tmp
  local entry_file
  tmp="$(mktemp)"
  entry_file="$(mktemp)"
  printf '%s\n' "$entry" > "$entry_file"

  awk -v section="$section_header" -v label="$label_header" -v entry_file="$entry_file" '
    function print_entry(path, line) {
      while ((getline line < path) > 0) print line
      close(path)
    }
    BEGIN { in_section = 0; skipping = 0; replaced = 0 }
    {
      if (!in_section && $0 == section) {
        in_section = 1
        print
        next
      }
      if (in_section && skipping) {
        if ($0 ~ /^#### / || $0 ~ /^### /) {
          skipping = 0
          if ($0 ~ /^### /) in_section = 0
          print
        }
        next
      }
      if (in_section && $0 == label) {
        print ""
        print_entry(entry_file)
        replaced = 1
        skipping = 1
        next
      }
      if (in_section && $0 ~ /^### /) {
        if (!replaced) {
          print ""
          print_entry(entry_file)
          replaced = 1
        }
        in_section = 0
        print
        next
      }
      print
    }
    END {
      if (in_section && !replaced) {
        print ""
        print_entry(entry_file)
      }
    }
  ' "$file" > "$tmp"

  mv "$tmp" "$file"
  rm -f "$entry_file"
}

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
        cur_id = substr($0, 5, 5)  # "chNNN" — fixed length 5 (was 6, which grabbed 1 extra byte and broke on ### ch007：heading with full-width 3-byte chars)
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
        cur_id = substr($0, 5, 5)  # "chNNN" — fixed length 5 (was 6, which grabbed 1 extra byte and broke on ### ch007：heading with full-width 3-byte chars)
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

  # ---- 3. Upsert new entry (overwrite same id → idempotency) ----
  printf '%s\n' "$new_entry" > "$blk_dir/${chapter_id}.md"

  # ---- 4. Collect and sort all ids ----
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

  # ---- 5. Compute zones ----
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

  # ---- 6. Build convention body ----
  local convention_body
  local all_first all_last near_first near_last
  all_first="${all_ids[0]}"
  all_last="${all_ids[$(( total - 1 ))]}"
  near_first="${near_ids[0]}"
  near_last="${near_ids[$(( near_count - 1 ))]}"
  convention_body=$(cat <<EOF
- 默认读取区：读取约定 + 前情压缩 + 近章详细
- 非默认读取区：归档详细
- 近章详细默认读取最近 5 章（当前默认锚点：${near_first}-${near_last}）
- 当前章节总范围：${all_first}-${all_last}
EOF
)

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

  if grep -Fqx -- "#### $KEY" "$CONTINUITY"; then
    replace_markdown_block_by_header "$CONTINUITY" "#### $KEY" "$BODY"
  elif grep -Fq -- "- $KEY" "$CONTINUITY"; then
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

  SECTION_HEADER=""
  SEC_LN=""
  for candidate in \
    "## ${SECTION}" \
    "## ${SECTION}稳定事实" \
    "### ${SECTION}" \
    "### ${SECTION}稳定事实"; do
    SEC_LN=$(grep -n "^${candidate}$" "$STABLE" | head -1 | cut -d: -f1 || true)
    if [[ -n "$SEC_LN" ]]; then
      SECTION_HEADER="$candidate"
      break
    fi
  done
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
  if awk -v start="$SEC_LN" -v end="$NEXT_SEC_LN" -v label="#### ${LABEL}" '
    NR < start { next }
    NR > end { exit }
    $0 == label { found = 1; exit }
    END { exit found ? 0 : 1 }
  ' "$STABLE"; then
    upsert_stable_fact_entry "$STABLE" "$SECTION_HEADER" "#### ${LABEL}" "$ENTRY"
  else
    tmp="$(mktemp)"
    { sed -n "1,${NEXT_SEC_LN}p" "$STABLE"; printf '\n%s\n' "$ENTRY"; sed -n "$((NEXT_SEC_LN+1)),\$p" "$STABLE"; } > "$tmp"
    mv "$tmp" "$STABLE"
  fi
done

# 3.6 dashboard banner: refresh `> 当前版本基于 ch001-chXXX。` head line on
#     continuity-dashboard.md / stable-facts-dashboard.md to the current chapter.
#     summary is called in ascending chapter order, so $CHAPTER is the latest id.
update_dashboard_banner() {
  local file="$1"
  [[ -f "$file" ]] || return 0
  local tmp
  tmp="$(mktemp)"
  awk -v ch="$CHAPTER" '
    /^> 当前版本基于 ch[0-9][0-9][0-9]-ch[0-9][0-9][0-9]。/ {
      print "> 当前版本基于 ch001-" ch "。"
      next
    }
    { print }
  ' "$file" > "$tmp"
  mv "$tmp" "$file"
}
update_dashboard_banner "$CONTINUITY"
update_dashboard_banner "$STABLE"

# 4. chapters_info.tsv upsert
#    - Overwrite the LLM-supplied finalized_at (last column) with the actual
#      archive-time wall clock; LLMs often hallucinate a timestamp.
#    - Upsert by chapter_id: if a row for this chapter already exists (from a
#      prior revise round), drop it first so we don't grow duplicates.
ROW=$(jq -r '.chapters_info_row' "$INPUT")
[[ -n "$ROW" ]] || { echo "summary_apply_failed:chapters_info_row_missing" >&2; exit 1; }
NOW_TS=$(date '+%Y-%m-%d %H:%M:%S')
ROW=$(printf '%s' "$ROW" | awk -F'\t' -v ts="$NOW_TS" 'BEGIN{OFS="\t"} {$NF=ts; print}')
if [[ ! -f "$CHAPTERS_TSV" ]]; then
  printf 'chapter_id\ttitle\tword_count\tone_line_summary\tvolume\tfinal_version\tarticle_score\tdecision\tthreshold\thard_blockers\tmajor_risks\tminor_risks\tlongline_focus\tending_hook\tfinalized_at\n' > "$CHAPTERS_TSV"
fi
# Remove any pre-existing row for this chapter_id (column 1), then append.
tmp_tsv=$(mktemp)
awk -F'\t' -v ch="$CHAPTER" 'NR==1 || $1 != ch' "$CHAPTERS_TSV" > "$tmp_tsv"
mv "$tmp_tsv" "$CHAPTERS_TSV"
printf '%s\n' "$ROW" >> "$CHAPTERS_TSV"

# 5. Finalized chapter copy — strip YAML frontmatter, ensure `# chXXX <title>` head
#    Draft/humanize stages embed metadata frontmatter in raw/anti; finalized chXXX.md
#    must be pure chapter body with a Markdown H1 title, never frontmatter.
TITLE_FROM_ROW=$(printf '%s' "$ROW" | awk -F'\t' '{print $2}')
[[ -z "$TITLE_FROM_ROW" || "$TITLE_FROM_ROW" == "无标题" ]] && TITLE_FROM_ROW=""
FALLBACK_TITLE="# ${CHAPTER}${TITLE_FROM_ROW:+ ${TITLE_FROM_ROW}}"
FINAL_FILE="manuscript/chapters/${CHAPTER}.md"
awk -v fallback="$FALLBACK_TITLE" '
  BEGIN { state = "start" }
  state == "start" {
    if ($0 == "---") { state = "in_fm"; next }
    state = "body_pre"
  }
  state == "in_fm" {
    if ($0 == "---") { state = "body_pre" }
    next
  }
  state == "body_pre" {
    if ($0 ~ /^[[:space:]]*$/) next
    if ($0 ~ /^#[[:space:]]/) {
      print
    } else {
      print fallback
      print ""
      print
    }
    state = "body"
    next
  }
  { print }
' "$ANTI" > "$FINAL_FILE" \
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

# ---------------------------------------------------------------------------
# 7. Soft budget checks (warn only; exit 0 regardless)
# ---------------------------------------------------------------------------

# 7.1 stable-facts: total entries > 15 or file > 15KB → warn
if [[ -f "$STABLE" ]]; then
  STABLE_TOTAL_ENTRIES=$(awk '/^#### /{c++} END{print c+0}' "$STABLE")
  STABLE_BYTES=$(wc -c < "$STABLE" | tr -d ' ')
  if (( STABLE_TOTAL_ENTRIES > 15 || STABLE_BYTES > 15360 )); then
    echo "warn:stable_facts_exceeds_budget:entries=${STABLE_TOTAL_ENTRIES},bytes=${STABLE_BYTES}; consider moving entries into planning/ and clearing here" >&2
  fi
  # Per-section counter in one awk pass: emit "<section>\t<count>" lines
  while IFS=$'\t' read -r section_name section_entries; do
    [[ -n "$section_name" ]] || continue
    if (( section_entries > 8 )); then
      echo "warn:stable_facts_section_exceeds_budget:${section_name}:entries=${section_entries}" >&2
    fi
  done < <(awk '
    /^### / {
      if (cur != "") print cur "\t" c;
      cur = $0; sub(/^### /, "", cur);
      c = 0; next
    }
    /^#### / { if (cur != "") c++ }
    END { if (cur != "") print cur "\t" c }
  ' "$STABLE")
fi

# 7.2 rolling-summary: 前情压缩 正文 > 5000 字符 → warn (soft only)
#     Budget intentionally generous: 前情压缩 is the ONLY surface that feeds
#     archived chapter推进 into outline/draft/review via vol snapshot, so we'd
#     rather keep rich detail here than force terse bullets that force those
#     stages to回查归档详细（which is explicitly禁止 except manual lookup）.
if [[ -f "$ROLLING" ]]; then
  PRIOR_BODY=$(awk '/^## 前情压缩/ { in_block=1; next } in_block && /^## / { exit } in_block { print }' "$ROLLING" | sed '/[^[:space:]]/,$!d')
  PRIOR_CHARS=$(printf '%s' "$PRIOR_BODY" | wc -m | tr -d ' ')
  if (( PRIOR_CHARS > 5000 )); then
    echo "warn:rolling_prior_compression_exceeds_budget:chars=${PRIOR_CHARS},limit=5000" >&2
  fi
fi

# 7.2b rolling-summary: 近章详细 单章 `### chNNN` 块字节上限 — soft 800 / hard 1200
#    连续性摘要每章条目应当是高密度四节速写（主要事件 / 延续 / 新立 / 钩子），
#    不是章节复述。超过 1200 字节会把 rolling-summary 推成 3-5 倍预算，
#    同时被 vol.snapshot.md 热区整段吸收，使后续章节 outline/draft/review 每次
#    多读几 KB 的冗余信息。
if [[ -f "$ROLLING" ]]; then
  while IFS=$'\t' read -r entry_id entry_bytes; do
    [[ -n "$entry_id" ]] || continue
    if (( entry_bytes > 1200 )); then
      echo "warn:rolling_near_entry_exceeds_hard_budget:${entry_id}:bytes=${entry_bytes},hard=1200" >&2
    elif (( entry_bytes > 800 )); then
      echo "warn:rolling_near_entry_exceeds_soft_budget:${entry_id}:bytes=${entry_bytes},soft=800" >&2
    fi
  done < <(awk '
    BEGIN { in_near = 0; cur = ""; bytes = 0 }
    /^## 近章详细/ { in_near = 1; next }
    in_near && /^## / {
      if (cur != "") print cur "\t" bytes
      in_near = 0; cur = ""; bytes = 0
      next
    }
    in_near && /^### ch[0-9][0-9][0-9]/ {
      if (cur != "") print cur "\t" bytes
      match($0, /ch[0-9][0-9][0-9]/)
      cur = substr($0, RSTART, RLENGTH)
      bytes = length($0) + 1
      next
    }
    in_near && cur != "" { bytes += length($0) + 1 }
    END { if (in_near && cur != "") print cur "\t" bytes }
  ' "$ROLLING")
fi

# 7.3 continuity hot zone: 单个 `相关章节索引` 超过 8 章仍按逐章列写 → warn
if [[ -f "$CONTINUITY" ]]; then
  while IFS= read -r line; do
    [[ -n "$line" ]] || continue
    ch_count=$(printf '%s' "$line" | awk '{n=gsub(/ch[0-9][0-9][0-9]/, "&"); print n}')
    has_range=$(printf '%s' "$line" | awk '{if (match($0, /ch[0-9][0-9][0-9]-ch[0-9][0-9][0-9]/)) print 1; else print 0}')
    if (( ch_count > 8 )) && (( has_range == 0 )); then
      echo "warn:continuity_index_exceeds_budget:${line}" >&2
    fi
  done < <(awk '/^- 相关章节索引/' "$CONTINUITY")
fi

echo "summary_apply_ok:${CHAPTER}"
