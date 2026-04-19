#!/usr/bin/env bash
# body_chars.sh — canonical body-character counter for chapter files.
#
# Counts Unicode characters in a chapter file's narrative body:
#   - Strips the leading YAML frontmatter block (first `---\n...\n---\n`)
#   - Drops heading lines (`^#`)
#   - Drops blank lines
#   - Removes all whitespace
#   - Counts Unicode code points (汉字 = 1, NOT bytes)
#
# Used by chapter-draft (字数自校落盘前锚点), chapter-review (body_word_count
# 裁决口径), run_chapters_core.sh (可选 orchestrator 层字数门禁)。
#
# Rationale: awk's length() on macOS/BSD awk counts bytes, not characters,
# so one 中文 char reports as 3. The SKILL口径 is Unicode 字符, not bytes.
# Also: `^---` regex only skips the delimiter lines; YAML body lines like
# `chapter: ch018` / `title: ...` were being miscounted as narrative text.
#
# Usage: body_chars.sh <file.md>
# Output: single integer on stdout, Unicode char count of the narrative body.

set -euo pipefail

if (( $# != 1 )); then
  echo "Usage: $0 <chapter-file.md>" >&2
  exit 64
fi

FILE="$1"
[[ -r "$FILE" ]] || { echo "body_chars: unreadable file: $FILE" >&2; exit 66; }

python3 - "$FILE" <<'PY'
import re, sys
path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    text = f.read()
# Strip a single leading YAML frontmatter block, if present.
text = re.sub(r'^---\n.*?\n---\n', '', text, count=1, flags=re.DOTALL)
total = 0
for line in text.splitlines():
    if not line.strip():
        continue
    if line.lstrip().startswith('#'):
        continue
    total += len(re.sub(r'\s', '', line))
print(total)
PY
