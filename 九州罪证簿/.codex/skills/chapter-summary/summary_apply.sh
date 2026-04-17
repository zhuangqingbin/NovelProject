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

# 1. rolling-summary: near-detail append
NEAR_ENTRY=$(jq -r '.rolling_summary.near_detail_entry // ""' "$INPUT")
PRIOR_OVERRIDE=$(jq -r '.rolling_summary.prior_compression_override // ""' "$INPUT")

if [[ -n "$NEAR_ENTRY" ]]; then
  ARCHIVE_LN=$(grep -n '^## 归档详细' "$ROLLING" | head -1 | cut -d: -f1 || true)
  if [[ -n "$ARCHIVE_LN" ]]; then
    INSERT_LN=$((ARCHIVE_LN - 1))
    tmp="$(mktemp)"
    { sed -n "1,${INSERT_LN}p" "$ROLLING"; printf '%s\n\n' "$NEAR_ENTRY"; sed -n "${ARCHIVE_LN},\$p" "$ROLLING"; } > "$tmp"
    mv "$tmp" "$ROLLING"
  else
    printf '\n%s\n' "$NEAR_ENTRY" >> "$ROLLING"
  fi
fi

if [[ -n "$PRIOR_OVERRIDE" && "$PRIOR_OVERRIDE" != "null" ]]; then
  tmp="$(mktemp)"
  awk -v ov="$PRIOR_OVERRIDE" '
    /^## 前情压缩/ { print; print ""; print ov; in_block=1; next }
    in_block && /^## / { in_block=0 }
    !in_block { print }
  ' "$ROLLING" > "$tmp"
  mv "$tmp" "$ROLLING"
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
