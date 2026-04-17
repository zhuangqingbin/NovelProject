#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REBUILD_SCRIPT="$SCRIPT_DIR/../rebuild_snapshots.sh"
TMP_DIR="$(mktemp -d)"

cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

fail() { echo "FAIL: $1" >&2; exit 1; }
pass() { echo "PASS: $1"; }

assert_file_exists() { [[ -s "$1" ]] || fail "expected non-empty file: $1"; }
assert_file_contains() { grep -Fq -- "$2" "$1" || fail "[$1] does not contain [$2]"; }

# ---------- Fixture factory ----------
setup_novel_fixture() {
  local ROOT="$1"
  mkdir -p "$ROOT/planning/core"
  mkdir -p "$ROOT/planning/story/master-case"
  mkdir -p "$ROOT/planning/story/outline_volumes/vol1"
  mkdir -p "$ROOT/planning/characters"
  mkdir -p "$ROOT/planning/systems/institutions"
  mkdir -p "$ROOT/planning/systems/power-system"
  mkdir -p "$ROOT/summaries"
  mkdir -p "$ROOT/manuscript/snapshots"

  # Layer 1 sources
  echo "# canon fixture" > "$ROOT/planning/core/canon.md"
  echo "# concept fixture" > "$ROOT/planning/core/concept.md"
  echo "# master-case README" > "$ROOT/planning/story/master-case/README.md"
  echo "# four-lines fixture" > "$ROOT/planning/story/master-case/four-lines.md"
  echo "# characters README" > "$ROOT/planning/characters/README.md"
  echo "# CAST_INDEX fixture" > "$ROOT/planning/characters/CAST_INDEX.md"
  echo "# institutions README" > "$ROOT/planning/systems/institutions/README.md"
  echo "# power-system README" > "$ROOT/planning/systems/power-system/README.md"
  echo "# stable-facts fixture" > "$ROOT/summaries/stable-facts-dashboard.md"

  # Layer 2 sources
  echo "# vol1 overview fixture" > "$ROOT/planning/story/outline_volumes/vol1/overview.md"
  cat > "$ROOT/planning/story/outline_volumes/vol1/chapters.md" <<'EOF'
## ch009 sample
chapter entry content
## ch010 sample
chapter entry content
EOF

  echo "# process fixture" > "$ROOT/planning/systems/institutions/process.md"
  echo "# zuizheng fixture" > "$ROOT/planning/systems/institutions/zuizheng-hierarchy.md"
  echo "# night-library fixture" > "$ROOT/planning/systems/institutions/night-library.md"
  echo "# paths fixture" > "$ROOT/planning/systems/power-system/paths.md"

  # rolling-summary sample
  cat > "$ROOT/summaries/rolling-summary.md" <<'EOF'
## 读取约定
lorem
## 前情压缩
lorem
## 近章详细
### ch008
ch008 content
### ch009
ch009 content
## 归档详细
archived
EOF

  # continuity-dashboard sample
  cat > "$ROOT/summaries/continuity-dashboard.md" <<'EOF'
## 热区
hot zone content
## 冷区
cold zone content
EOF

  # chapter-segment-map
  cat > "$ROOT/planning/core/chapter-segment-map.md" <<'EOF'
## entries

```text
ch009  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy,night-library]  power-system=[README,paths]
ch010  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths]
```
EOF
}

install_script() {
  local ROOT="$1"
  mkdir -p "$ROOT/.codex/skills/chapter-outline"
  cp "$REBUILD_SCRIPT" "$ROOT/.codex/skills/chapter-outline/rebuild_snapshots.sh"
  chmod +x "$ROOT/.codex/skills/chapter-outline/rebuild_snapshots.sh"
}

# ---------- Test cases ----------

# Test 1: basic successful rebuild for ch009
test_basic_rebuild() {
  local ROOT="$TMP_DIR/novel1"
  setup_novel_fixture "$ROOT"
  install_script "$ROOT"

  (cd "$ROOT" && bash .codex/skills/chapter-outline/rebuild_snapshots.sh ch009) >/dev/null

  assert_file_exists "$ROOT/manuscript/snapshots/canon-core.snapshot.md"
  assert_file_exists "$ROOT/manuscript/snapshots/canon-extended.snapshot.md"
  assert_file_exists "$ROOT/manuscript/snapshots/vol1.snapshot.md"
  assert_file_contains "$ROOT/manuscript/snapshots/canon-core.snapshot.md" "canon fixture"
  assert_file_contains "$ROOT/manuscript/snapshots/canon-core.snapshot.md" "stable-facts fixture"
  assert_file_contains "$ROOT/manuscript/snapshots/canon-core.snapshot.md" "four-lines fixture"
  assert_file_contains "$ROOT/manuscript/snapshots/canon-extended.snapshot.md" "concept fixture"
  assert_file_contains "$ROOT/manuscript/snapshots/canon-extended.snapshot.md" "CAST_INDEX fixture"
  assert_file_contains "$ROOT/manuscript/snapshots/vol1.snapshot.md" "vol1 overview fixture"
  assert_file_contains "$ROOT/manuscript/snapshots/vol1.snapshot.md" "zuizheng fixture"
  assert_file_contains "$ROOT/manuscript/snapshots/vol1.snapshot.md" "night-library fixture"
  assert_file_contains "$ROOT/manuscript/snapshots/vol1.snapshot.md" "hot zone content"
  # cold zone should NOT be in vol snapshot
  ! grep -Fq "cold zone content" "$ROOT/manuscript/snapshots/vol1.snapshot.md" \
    || fail "vol1.snapshot should not contain cold-zone"
  pass "test_basic_rebuild"
}

# Test 2: idempotency (body-level byte-identical after 2 runs)
test_idempotent() {
  local ROOT="$TMP_DIR/novel2"
  setup_novel_fixture "$ROOT"
  install_script "$ROOT"

  (cd "$ROOT" && bash .codex/skills/chapter-outline/rebuild_snapshots.sh ch009) >/dev/null

  local CANON_CORE_BODY1=$(tail -n +2 "$ROOT/manuscript/snapshots/canon-core.snapshot.md" | shasum -a 1 | awk '{print $1}')
  local CANON_EXT_BODY1=$(tail -n +2 "$ROOT/manuscript/snapshots/canon-extended.snapshot.md" | shasum -a 1 | awk '{print $1}')
  local VOL_BODY1=$(tail -n +2 "$ROOT/manuscript/snapshots/vol1.snapshot.md" | shasum -a 1 | awk '{print $1}')

  sleep 1
  (cd "$ROOT" && bash .codex/skills/chapter-outline/rebuild_snapshots.sh ch009) >/dev/null

  local CANON_CORE_BODY2=$(tail -n +2 "$ROOT/manuscript/snapshots/canon-core.snapshot.md" | shasum -a 1 | awk '{print $1}')
  local CANON_EXT_BODY2=$(tail -n +2 "$ROOT/manuscript/snapshots/canon-extended.snapshot.md" | shasum -a 1 | awk '{print $1}')
  local VOL_BODY2=$(tail -n +2 "$ROOT/manuscript/snapshots/vol1.snapshot.md" | shasum -a 1 | awk '{print $1}')

  [[ "$CANON_CORE_BODY1" == "$CANON_CORE_BODY2" ]] || fail "canon-core.snapshot.md body not idempotent"
  [[ "$CANON_EXT_BODY1" == "$CANON_EXT_BODY2" ]] || fail "canon-extended.snapshot.md body not idempotent"
  [[ "$VOL_BODY1" == "$VOL_BODY2" ]] || fail "vol1.snapshot.md body not idempotent"
  pass "test_idempotent"
}

# Test 3: missing source -> exit 1
test_missing_source() {
  local ROOT="$TMP_DIR/novel3"
  setup_novel_fixture "$ROOT"
  rm "$ROOT/planning/core/canon.md"
  install_script "$ROOT"

  local rc=0
  (cd "$ROOT" && bash .codex/skills/chapter-outline/rebuild_snapshots.sh ch009) >/dev/null 2>&1 || rc=$?
  [[ "$rc" -ne 0 ]] || fail "expected non-zero exit when canon.md missing"
  pass "test_missing_source"
}

# Test 4: unregistered chapter -> fail-fast
test_unregistered_chapter() {
  local ROOT="$TMP_DIR/novel4"
  setup_novel_fixture "$ROOT"
  install_script "$ROOT"

  local rc=0
  (cd "$ROOT" && bash .codex/skills/chapter-outline/rebuild_snapshots.sh ch099) >/dev/null 2>&1 || rc=$?
  [[ "$rc" -ne 0 ]] || fail "expected non-zero exit for chapter with unresolvable volume"
  pass "test_unregistered_chapter"
}

# Test 5: stdout emits CANON_SHA / VOL_SHA / VOL lines
test_stdout_hashes() {
  local ROOT="$TMP_DIR/novel5"
  setup_novel_fixture "$ROOT"
  install_script "$ROOT"

  local OUT
  OUT=$(cd "$ROOT" && bash .codex/skills/chapter-outline/rebuild_snapshots.sh ch009)

  echo "$OUT" | grep -qE '^CANON_CORE_SHA=[a-f0-9]{40}$' || fail "stdout missing CANON_CORE_SHA line"
  echo "$OUT" | grep -qE '^CANON_EXT_SHA=[a-f0-9]{40}$'  || fail "stdout missing CANON_EXT_SHA line"
  echo "$OUT" | grep -qE '^VOL_SHA=[a-f0-9]{40}$'        || fail "stdout missing VOL_SHA line"
  echo "$OUT" | grep -qE '^VOL=vol1$'                    || fail "stdout missing VOL=vol1"
  pass "test_stdout_hashes"
}

echo "=== test_rebuild_snapshots.sh ==="
test_basic_rebuild
test_idempotent
test_missing_source
test_unregistered_chapter
test_stdout_hashes
echo "=== ALL PASS ==="
