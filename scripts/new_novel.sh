#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
TEMPLATE_DIR="$REPO_ROOT/NovelTemplate"

usage() {
  cat <<'EOF'
Usage: scripts/new_novel.sh "小说名"

Create a new novel directory from NovelTemplate under the repository root.
This script only performs the deterministic directory-skeleton copy (Step 1).

For AI-assisted scaffolding (Step 2 content analysis + Step 3 OVERRIDE
generation), invoke the Codex skill instead:

  /new-novel

Skill location: .codex/skills/new-novel/SKILL.md
EOF
}

fail() {
  echo "new_novel.sh: $1" >&2
  exit 1
}

display_path() {
  local path="$1"
  if [[ "$path" == "$REPO_ROOT" ]]; then
    printf '.\n'
  elif [[ "$path" == "$REPO_ROOT"/* ]]; then
    printf './%s\n' "${path#"$REPO_ROOT"/}"
  else
    printf '%s\n' "$path"
  fi
}

replace_placeholder() {
  local root="$1"
  local placeholder="$2"
  local novel_name="$3"
  local file

  while IFS= read -r -d '' file; do
    if grep -Iq . "$file"; then
      PLACEHOLDER="$placeholder" NOVEL_NAME="$novel_name" \
        perl -0pi -e 's/\Q$ENV{PLACEHOLDER}\E/$ENV{NOVEL_NAME}/g' "$file"
    fi
  done < <(find "$root" -type f ! -name '.gitkeep' -print0)
}

if (( $# != 1 )); then
  usage >&2
  exit 1
fi

NOVEL_NAME="$1"

if [[ -z "$NOVEL_NAME" ]]; then
  fail "novel name cannot be empty"
fi

if [[ "$NOVEL_NAME" == *"/"* ]]; then
  fail "novel name cannot contain '/'"
fi

if [[ ! -d "$TEMPLATE_DIR" ]]; then
  fail "template directory not found: $(display_path "$TEMPLATE_DIR")"
fi

TARGET_DIR="$REPO_ROOT/$NOVEL_NAME"

if [[ -e "$TARGET_DIR" ]]; then
  fail "target already exists: $(display_path "$TARGET_DIR")"
fi

mkdir -p "$TARGET_DIR"
cp -R "$TEMPLATE_DIR"/. "$TARGET_DIR"

replace_placeholder "$TARGET_DIR" "小说名" "$NOVEL_NAME"

echo "Created novel project: $(display_path "$TARGET_DIR")"
echo "Next steps:"
echo "1. Fill in $(display_path "$TARGET_DIR/CLAUDE.md")"
echo "2. Refine $(display_path "$TARGET_DIR/AGENTS.md") and planning files"
echo "3. Complete OVERRIDE.md files under $(display_path "$TARGET_DIR/.codex/skills")"
echo ""
echo "Or invoke /new-novel Codex skill to auto-fill planning + OVERRIDE.md"
echo "from original material in $(display_path "$TARGET_DIR/context/origin/")."
