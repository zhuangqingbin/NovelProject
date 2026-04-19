#!/usr/bin/env bash
# Archive a finalized chapter's summary products.
#
# Responsibilities (mechanical, deterministic — no LLM reasoning needed):
#   1. Verify 4 summary outputs exist (3 dashboards + chapters_info.tsv)
#   2. Verify the canonical chXXX.md exists
#   3. mkdir -p 3 snapshot dirs if missing
#   4. cp current dashboards to snapshots/snapshot-after-chXXX.md (3 files)
#
# Intended caller: chapter-summary skill, invoked once after the agent's
# apply_patch on the 4 summary targets + chXXX.md. This script replaces the
# 3 manual `cp` commands + `mkdir -p` the agent used to emit, so the summary
# stage produces only data (apply_patch) + one shell call (this script),
# not ad-hoc orchestration.
#
# Idempotent: re-running on the same chapter overwrites the 3 snapshot
# files with current dashboards. Exits non-zero on any precondition miss.
#
# Usage: archive_chapter.sh <novel_root> <chapter_id>
#   novel_root : absolute or relative path to the novel directory
#                (contains summaries/, manuscript/chapters/, planning/)
#   chapter_id : chNNN form, e.g. ch006
set -euo pipefail

if (( $# != 2 )); then
  echo "Usage: $0 <novel_root> <chapter_id>" >&2
  exit 64
fi

NOVEL_ROOT="$1"
CHAPTER_ID="$2"

if [[ ! "$CHAPTER_ID" =~ ^ch[0-9]{3}$ ]]; then
  echo "Invalid chapter_id (expected chNNN, got '$CHAPTER_ID')" >&2
  exit 64
fi

if [[ ! -d "$NOVEL_ROOT" ]]; then
  echo "Novel root not found: $NOVEL_ROOT" >&2
  exit 66
fi

NOVEL_ROOT="$(cd -- "$NOVEL_ROOT" && pwd)"
cd "$NOVEL_ROOT"

# Precondition: novel directory shape
for marker in summaries manuscript/chapters planning CLAUDE.md; do
  if [[ ! -e "$marker" ]]; then
    echo "Not a valid novel root (missing $marker): $NOVEL_ROOT" >&2
    exit 66
  fi
done

# Precondition: summary outputs from the agent are in place
missing=()
for f in summaries/rolling-summary.md \
         summaries/continuity-dashboard.md \
         summaries/stable-facts-dashboard.md \
         summaries/chapters_info.tsv; do
  [[ -f "$f" ]] || missing+=("$f")
done
if (( ${#missing[@]} > 0 )); then
  echo "Summary outputs missing — run summary agent first:" >&2
  printf '  - %s\n' "${missing[@]}" >&2
  exit 65
fi

chapter_md="manuscript/chapters/${CHAPTER_ID}.md"
if [[ ! -f "$chapter_md" ]]; then
  echo "Canonical chapter file missing: $chapter_md" >&2
  exit 65
fi

# Confirm chapters_info.tsv's last row matches CHAPTER_ID (catches the
# common failure mode where the agent forgot to append the row)
last_ch="$(awk -F'\t' 'NR>1{r=$1} END{print r}' summaries/chapters_info.tsv)"
if [[ "$last_ch" != "$CHAPTER_ID" ]]; then
  echo "chapters_info.tsv last row chapter_id='$last_ch' != expected '$CHAPTER_ID'" >&2
  echo "Appended row may be missing or out-of-order." >&2
  exit 65
fi

mkdir -p summaries/rolling-summary-snapshots \
         summaries/continuity-snapshots \
         summaries/stable-facts-snapshots

cp summaries/rolling-summary.md        "summaries/rolling-summary-snapshots/snapshot-after-${CHAPTER_ID}.md"
cp summaries/continuity-dashboard.md   "summaries/continuity-snapshots/snapshot-after-${CHAPTER_ID}.md"
cp summaries/stable-facts-dashboard.md "summaries/stable-facts-snapshots/snapshot-after-${CHAPTER_ID}.md"

printf 'archived chapter=%s snapshots=3 chapter_md=%s\n' "$CHAPTER_ID" "$chapter_md"
