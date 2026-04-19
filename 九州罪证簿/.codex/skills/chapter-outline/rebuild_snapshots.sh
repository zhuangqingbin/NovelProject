#!/usr/bin/env bash
# Layered snapshot rebuilder. Idempotently builds Layer 1/2 snapshots from planning/** + summaries/**.
# Usage: bash .codex/skills/chapter-outline/rebuild_snapshots.sh <chapter_id>
# Emits on stdout:
#   CANON_CORE_SHA=<40 hex>
#   CANON_EXT_SHA=<40 hex>
#   VOL_SHA=<40 hex>
#   VOL=<vol1|vol2|...>
set -euo pipefail

CHAPTER="${1:-}"
[[ -n "$CHAPTER" ]] || { echo "usage: $0 <chapter_id>" >&2; exit 2; }
[[ "$CHAPTER" =~ ^ch[0-9]{3}$ ]] \
  || { echo "invalid chapter id: $CHAPTER (expected chNNN)" >&2; exit 2; }

# Novel root: script at .codex/skills/chapter-outline/rebuild_snapshots.sh, so walk up 3.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
NOVEL_ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd)"
cd "$NOVEL_ROOT"

# ---------- 1. Resolve volume ----------
VOL=""
shopt -s nullglob
for chapters_md in planning/story/outline_volumes/vol*/chapters.md; do
  [[ -f "$chapters_md" ]] || continue
  if grep -qE "^##[[:space:]]+${CHAPTER}([[:space:]]|$)" "$chapters_md"; then
    VOL=$(basename "$(dirname "$chapters_md")")
    break
  fi
done
shopt -u nullglob

# Fallback: if no chapters.md matched but segment-map has this chapter and only vol1 exists
if [[ -z "$VOL" && -f "planning/story/outline_volumes/vol1/chapters.md" ]]; then
  if grep -qE "^${CHAPTER}[[:space:]]" planning/core/chapter-segment-map.md 2>/dev/null; then
    VOL="vol1"
  fi
fi

[[ -n "$VOL" ]] || { echo "cannot resolve volume for $CHAPTER" >&2; exit 1; }

mkdir -p manuscript/snapshots

# ---------- 2. Layer 1: canon-core + canon-extended ----------
# canon-core: 每章硬必需(硬事实 + 贯穿线 + 稳定事实), 体积 ~20KB
CANON_CORE_SRC=(
  planning/core/canon.md
  planning/story/master-case/four-lines.md
  summaries/stable-facts-dashboard.md
)

# canon-extended: 按需使用(世界观背景 + README 结构), 体积 ~40KB
CANON_EXT_SRC=(
  planning/core/concept.md
  planning/story/master-case/README.md
  planning/characters/README.md
  planning/characters/CAST_INDEX.md
  planning/systems/institutions/README.md
  planning/systems/power-system/README.md
)

for f in "${CANON_CORE_SRC[@]}" "${CANON_EXT_SRC[@]}"; do
  [[ -f "$f" ]] || { echo "missing required canon source: $f" >&2; exit 1; }
done

{
  printf '# Canon core snapshot (rebuilt %s)\n\n' "$(date -u +%FT%TZ)"
  for f in "${CANON_CORE_SRC[@]}"; do
    printf '\n## %s\n\n' "$f"
    cat "$f"
    printf '\n---\n'
  done
} > manuscript/snapshots/canon-core.snapshot.md

{
  printf '# Canon extended snapshot (rebuilt %s)\n\n' "$(date -u +%FT%TZ)"
  for f in "${CANON_EXT_SRC[@]}"; do
    printf '\n## %s\n\n' "$f"
    cat "$f"
    printf '\n---\n'
  done
} > manuscript/snapshots/canon-extended.snapshot.md

# ---------- 3. Layer 2: vol<N>.snapshot.md ----------
SEGMAP="planning/core/chapter-segment-map.md"
[[ -f "$SEGMAP" ]] || { echo "missing segment-map: $SEGMAP" >&2; exit 1; }

# 3.1 Enumerate chapters belonging to this volume
#     Primary: scan chapters.md for `## ch0NN` headings (preferred but optional).
#     Fallback: if chapters.md doesn't use that ID format, take every chapter
#     registered in chapter-segment-map.md (currently only one volume exists).
VOL_CHAPTERS=$(grep -oE "^##[[:space:]]+ch[0-9]{3}" "planning/story/outline_volumes/${VOL}/chapters.md" 2>/dev/null \
               | grep -oE 'ch[0-9]{3}' | sort -u || true)
if [[ -z "$VOL_CHAPTERS" ]]; then
  VOL_CHAPTERS=$(grep -oE '^ch[0-9]{3}' "$SEGMAP" 2>/dev/null | sort -u || true)
fi

# 3.1b Segment-union window (token-bloat guard)
#      Whole-volume segment union grows linearly with chapter count and pushes
#      vol snapshot past the ≤ 40KB budget by mid-volume. Restrict segment
#      union to a ±WINDOW neighborhood around the current chapter. Planning
#      files cited outside the window can still enter via Layer 3 if a chapter
#      actually needs them (chapter-outline lists them in source_manifest).
CH_NUM=$((10#${CHAPTER#ch}))
VOL_SEGMENT_WINDOW="${VOL_SEGMENT_WINDOW:-3}"
WIN_LO=$(( CH_NUM - VOL_SEGMENT_WINDOW ))
WIN_HI=$(( CH_NUM + VOL_SEGMENT_WINDOW ))
(( WIN_LO < 1 )) && WIN_LO=1
VOL_CHAPTERS_FOR_SEGMENT=""
for CH in $VOL_CHAPTERS; do
  N=$((10#${CH#ch}))
  if (( N >= WIN_LO && N <= WIN_HI )); then
    VOL_CHAPTERS_FOR_SEGMENT="$VOL_CHAPTERS_FOR_SEGMENT $CH"
  fi
done
[[ -z "$VOL_CHAPTERS_FOR_SEGMENT" ]] && VOL_CHAPTERS_FOR_SEGMENT="$CHAPTER"

# 3.2 For each category, extract the windowed chapters' entries from segment-map
collect_segments() {
  local category="$1"
  local dir_prefix=""
  case "$category" in
    master-case)  dir_prefix="planning/story/master-case" ;;
    institutions) dir_prefix="planning/systems/institutions" ;;
    power-system) dir_prefix="planning/systems/power-system" ;;
  esac
  local CH
  for CH in $VOL_CHAPTERS_FOR_SEGMENT; do
    grep -E "^${CH}[[:space:]]" "$SEGMAP" 2>/dev/null \
      | sed -nE "s/.*${category}=\\[([^]]*)\\].*/\\1/p" \
      | tr ',' '\n'
  done | sort -u | while read -r name; do
    [[ -n "$name" ]] || continue
    [[ "$name" == "README" ]] && continue  # README already in Layer 1
    echo "${dir_prefix}/${name}.md"
  done
}

{
  printf '# %s snapshot (rebuilt %s)\n\n' "${VOL}" "$(date -u +%FT%TZ)"

  # 3.2.1 vol overview (full; ~7KB)
  f="planning/story/outline_volumes/${VOL}/overview.md"
  [[ -f "$f" ]] || { echo "missing vol source: $f" >&2; exit 1; }
  printf '\n## %s\n\n' "$f"
  cat "$f"
  printf '\n---\n'

  # 3.2.2 vol chapters (preferred): if chapters-table.md exists, use it.
  #       Compact table maintained by author.
  #       Fallback: act-based slice of chapters.md (3.2.3).
  chapters_table="planning/story/outline_volumes/${VOL}/chapters-table.md"
  if [[ -s "$chapters_table" ]]; then
    printf '\n## %s (volume chapter index table)\n\n' "$chapters_table"
    cat "$chapters_table"
    printf '\n---\n'
  else
    # 3.2.3 Fallback: slice chapters.md to the "act" (幕) covering current chapter
    #       Preamble (up to first 幕) + matching act only. Fallback to full on match failure.
    #       CH_NUM is already set in §3.1b above.
    chapters_md="planning/story/outline_volumes/${VOL}/chapters.md"
    [[ -f "$chapters_md" ]] || { echo "missing vol source: $chapters_md" >&2; exit 1; }

    first_act_line=$(grep -nE '^####[[:space:]]+第.幕' "$chapters_md" 2>/dev/null | head -1 | cut -d: -f1 || true)
    target_start=""; target_end=""
    if [[ -n "$first_act_line" ]]; then
      while IFS= read -r act_line_info; do
        ln="${act_line_info%%:*}"
        text="${act_line_info#*:}"
        if [[ "$text" =~ ([0-9]+)[–-]([0-9]+) ]]; then
          a="${BASH_REMATCH[1]}"; b="${BASH_REMATCH[2]}"
          if (( CH_NUM >= a && CH_NUM <= b )); then
            target_start="$ln"
            break
          fi
        fi
      done < <(grep -nE '^####[[:space:]]+第.幕' "$chapters_md")
      if [[ -n "$target_start" ]]; then
        target_end=$(awk -v s="$target_start" 'NR>s && /^####[[:space:]]+第.幕/{print NR-1; exit}' "$chapters_md")
        [[ -z "$target_end" ]] && target_end=$(wc -l < "$chapters_md")
      fi
    fi

    if [[ -n "$target_start" && -n "$target_end" ]]; then
      printf '\n## %s (preamble + 幕 covering ch%03d)\n\n' "$chapters_md" "$CH_NUM"
      sed -n "1,$((first_act_line - 1))p" "$chapters_md"
      sed -n "${target_start},${target_end}p" "$chapters_md"
    else
      printf '\n## %s (full, 幕 slice failed)\n\n' "$chapters_md"
      cat "$chapters_md"
    fi
    printf '\n---\n'
  fi

  # 3.2.2 master-case / institutions / power-system (volume union)
  for category in master-case institutions power-system; do
    while IFS= read -r f; do
      [[ -f "$f" ]] || continue
      printf '\n## %s\n\n' "$f"
      cat "$f"
      printf '\n---\n'
    done < <(collect_segments "$category")
  done

  # 3.2.3 rolling-summary hot zone (everything before "## 归档详细"),
  #       with 近章详细 trimmed to the most recent N `### chXXX` blocks
  #       (VOL_ROLLING_NEAR_CHAPTERS, default 3) to cap vol snapshot token bloat.
  #       The full 5-chapter sliding window still lives in rolling-summary.md
  #       for later回查；downstream stages that need more can read it directly.
  if [[ -f summaries/rolling-summary.md ]]; then
    ARCHIVE_LINE=$(grep -n '^## 归档详细' summaries/rolling-summary.md | head -1 | cut -d: -f1 || true)
    VOL_ROLLING_NEAR_CHAPTERS="${VOL_ROLLING_NEAR_CHAPTERS:-3}"
    printf '\n## summaries/rolling-summary.md (hot, trimmed to last %s chapters)\n\n' "$VOL_ROLLING_NEAR_CHAPTERS"
    if [[ -z "$ARCHIVE_LINE" ]]; then
      ARCHIVE_LINE=$(( $(wc -l < summaries/rolling-summary.md) + 1 ))
    fi
    ch_lines=$(awk -v end="$ARCHIVE_LINE" 'NR<end && /^### ch[0-9][0-9][0-9]/{print NR}' summaries/rolling-summary.md)
    total_ch=$(printf '%s\n' "$ch_lines" | awk 'NF{c++} END{print c+0}')
    if (( total_ch > VOL_ROLLING_NEAR_CHAPTERS )); then
      skip_ch=$(( total_ch - VOL_ROLLING_NEAR_CHAPTERS ))
      keep_start=$(printf '%s\n' "$ch_lines" | awk -v s="$skip_ch" 'NF{c++; if(c==s+1){print; exit}}')
      first_ch=$(printf '%s\n' "$ch_lines" | awk 'NF{print; exit}')
      sed -n "1,$(( first_ch - 1 ))p" summaries/rolling-summary.md
      sed -n "${keep_start},$(( ARCHIVE_LINE - 1 ))p" summaries/rolling-summary.md
    else
      sed -n "1,$(( ARCHIVE_LINE - 1 ))p" summaries/rolling-summary.md
    fi
    printf '\n---\n'
  fi

  # 3.2.4 continuity-dashboard hot zone (everything before "## 冷区")
  if [[ -f summaries/continuity-dashboard.md ]]; then
    COLD_LINE=$(grep -n '^## 冷区' summaries/continuity-dashboard.md | head -1 | cut -d: -f1 || true)
    printf '\n## summaries/continuity-dashboard.md (hot)\n\n'
    if [[ -n "$COLD_LINE" ]]; then
      sed -n "1,$((COLD_LINE-1))p" summaries/continuity-dashboard.md
    else
      cat summaries/continuity-dashboard.md
    fi
    printf '\n---\n'
  fi
} > manuscript/snapshots/${VOL}.snapshot.md

# ---------- 4. Emit hashes for outline LLM ----------
CANON_CORE_SHA=$(shasum -a 1 manuscript/snapshots/canon-core.snapshot.md | awk '{print $1}')
CANON_EXT_SHA=$(shasum -a 1 manuscript/snapshots/canon-extended.snapshot.md | awk '{print $1}')
VOL_SHA=$(shasum -a 1 manuscript/snapshots/${VOL}.snapshot.md | awk '{print $1}')
printf 'CANON_CORE_SHA=%s\n' "$CANON_CORE_SHA"
printf 'CANON_EXT_SHA=%s\n'  "$CANON_EXT_SHA"
printf 'VOL_SHA=%s\n'        "$VOL_SHA"
printf 'VOL=%s\n'            "$VOL"
