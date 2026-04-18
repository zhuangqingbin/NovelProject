#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
TMP_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "$TMP_DIR"
}

trap cleanup EXIT

fail() {
  echo "new_novel_test.sh: $1" >&2
  exit 1
}

assert_exists() {
  local path="$1"
  [[ -e "$path" ]] || fail "expected path to exist: $path"
}

assert_executable() {
  local path="$1"
  [[ -x "$path" ]] || fail "expected path to be executable: $path"
}

assert_contains() {
  local file="$1"
  local pattern="$2"
  grep -Fq -- "$pattern" "$file" || fail "expected [$file] to contain [$pattern]"
}

TEST_REPO_DIR="$TMP_DIR/NovelProject"
mkdir -p "$TEST_REPO_DIR/scripts"

cp "$REPO_ROOT/scripts/new_novel.sh" "$TEST_REPO_DIR/scripts/new_novel.sh"
cp -R "$REPO_ROOT/NovelTemplate" "$TEST_REPO_DIR/NovelTemplate"

bash "$TEST_REPO_DIR/scripts/new_novel.sh" "测试小说" > "$TMP_DIR/stdout.log" 2> "$TMP_DIR/stderr.log"

TARGET_DIR="$TEST_REPO_DIR/测试小说"
assert_exists "$TARGET_DIR"
assert_exists "$TARGET_DIR/.codex/skills/_shared/context-baseline.md"
assert_exists "$TARGET_DIR/.codex/skills/chapter-outline/SKILL.md"
assert_exists "$TARGET_DIR/.codex/skills/chapter-draft/SKILL.md"
assert_exists "$TARGET_DIR/.codex/skills/chapter-humanize/SKILL.md"
assert_exists "$TARGET_DIR/.codex/skills/chapter-review/SKILL.md"
assert_exists "$TARGET_DIR/.codex/skills/chapter-summary/SKILL.md"
assert_exists "$TARGET_DIR/.codex/skills/chapter-pipeline/SKILL.md"
legacy_writer_suffix="chapter"
legacy_writer_suffix+="-writer"
legacy_summary_suffix="summary"
legacy_summary_suffix+="-updater"
[[ ! -e "$TARGET_DIR/.codex/skills/$legacy_writer_suffix" ]] || fail "legacy outline writer skill should not exist in scaffold"
[[ ! -e "$TARGET_DIR/.codex/skills/$legacy_summary_suffix" ]] || fail "legacy summary skill should not exist in scaffold"
assert_exists "$TARGET_DIR/docs/superpowers/specs"
assert_exists "$TARGET_DIR/docs/superpowers/plans"
assert_exists "$TARGET_DIR/scripts/run_chapters.sh"
assert_executable "$TARGET_DIR/scripts/run_chapters.sh"
assert_contains "$TARGET_DIR/AGENTS.md" "# 《测试小说》项目流程与文件约定"
assert_contains "$TARGET_DIR/AGENTS.md" "chapter-pipeline"
assert_contains "$TARGET_DIR/CLAUDE.md" "# 《测试小说》写作规则"
assert_contains "$TMP_DIR/stdout.log" "Created novel project: ./测试小说"

if bash "$TEST_REPO_DIR/scripts/new_novel.sh" "测试小说" > "$TMP_DIR/repeat.stdout" 2> "$TMP_DIR/repeat.stderr"; then
  fail "expected duplicate project creation to fail"
fi
assert_contains "$TMP_DIR/repeat.stderr" "target already exists: ./测试小说"

if bash "$TEST_REPO_DIR/scripts/new_novel.sh" "错误/名字" > "$TMP_DIR/invalid.stdout" 2> "$TMP_DIR/invalid.stderr"; then
  fail "expected invalid name to fail"
fi
assert_contains "$TMP_DIR/invalid.stderr" "novel name cannot contain '/'"

echo "new_novel_test.sh: ok"
