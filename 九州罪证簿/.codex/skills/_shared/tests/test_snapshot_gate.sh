#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
GATE_SCRIPT="$SCRIPT_DIR/../snapshot_gate.sh"
TMP_DIR="$(mktemp -d)"

cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

fail() { echo "FAIL: $1" >&2; exit 1; }
pass() { echo "PASS: $1"; }

# Base fixture: all three layers present, hash matches
make_good_fixture() {
  local ROOT="$1"
  mkdir -p "$ROOT/manuscript/snapshots"
  mkdir -p "$ROOT/manuscript/chapters/ch009/outlines"
  mkdir -p "$ROOT/.codex/skills/_shared"
  cp "$GATE_SCRIPT" "$ROOT/.codex/skills/_shared/snapshot_gate.sh"
  chmod +x "$ROOT/.codex/skills/_shared/snapshot_gate.sh"

  echo "canon body fixture" > "$ROOT/manuscript/snapshots/canon.snapshot.md"
  echo "vol body fixture" > "$ROOT/manuscript/snapshots/vol1.snapshot.md"

  local CANON_SHA VOL_SHA
  CANON_SHA=$(shasum -a 1 "$ROOT/manuscript/snapshots/canon.snapshot.md" | awk '{print $1}')
  VOL_SHA=$(shasum -a 1 "$ROOT/manuscript/snapshots/vol1.snapshot.md" | awk '{print $1}')

  cat > "$ROOT/manuscript/chapters/ch009/outlines/outline_v1-context.md" <<EOF
# ch009 context snapshot
volume: 1
global_snapshot_hash: ${CANON_SHA}
vol_snapshot_hash: ${VOL_SHA}

---

body delta content
EOF
}

# Test 1: all OK -> exit 0, stdout three paths
test_success_three_paths() {
  local ROOT="$TMP_DIR/gate1"
  make_good_fixture "$ROOT"
  local OUT
  OUT=$(cd "$ROOT" && bash .codex/skills/_shared/snapshot_gate.sh ch009 v1)
  [[ "$(echo "$OUT" | wc -w | tr -d ' ')" == "3" ]] || fail "expected 3 paths on stdout, got: $OUT"
  echo "$OUT" | grep -Fq "canon.snapshot.md" || fail "stdout missing canon path"
  echo "$OUT" | grep -Fq "vol1.snapshot.md"  || fail "stdout missing vol path"
  echo "$OUT" | grep -Fq "outline_v1-context.md" || fail "stdout missing chapter-delta path"
  pass "test_success_three_paths"
}

# Test 2: Layer 3 missing -> gate_fail:chapter_context_missing
test_fail_missing_chapter_context() {
  local ROOT="$TMP_DIR/gate2"
  make_good_fixture "$ROOT"
  rm "$ROOT/manuscript/chapters/ch009/outlines/outline_v1-context.md"
  local ERR rc=0
  ERR=$(cd "$ROOT" && bash .codex/skills/_shared/snapshot_gate.sh ch009 v1 2>&1 >/dev/null) || rc=$?
  [[ "$rc" -ne 0 ]] || fail "expected non-zero exit on missing chapter-delta"
  echo "$ERR" | grep -Fq "gate_fail:chapter_context_missing" \
    || fail "expected gate_fail:chapter_context_missing; got: $ERR"
  pass "test_fail_missing_chapter_context"
}

# Test 3: Layer 1 missing -> gate_fail:canon_snapshot_missing
test_fail_missing_canon() {
  local ROOT="$TMP_DIR/gate3"
  make_good_fixture "$ROOT"
  rm "$ROOT/manuscript/snapshots/canon.snapshot.md"
  local ERR rc=0
  ERR=$(cd "$ROOT" && bash .codex/skills/_shared/snapshot_gate.sh ch009 v1 2>&1 >/dev/null) || rc=$?
  [[ "$rc" -ne 0 ]] || fail "expected non-zero exit on missing canon"
  echo "$ERR" | grep -Fq "gate_fail:canon_snapshot_missing" || fail "expected canon missing error; got: $ERR"
  pass "test_fail_missing_canon"
}

# Test 4: Layer 2 missing -> gate_fail:vol_snapshot_missing
test_fail_missing_vol() {
  local ROOT="$TMP_DIR/gate4"
  make_good_fixture "$ROOT"
  rm "$ROOT/manuscript/snapshots/vol1.snapshot.md"
  local ERR rc=0
  ERR=$(cd "$ROOT" && bash .codex/skills/_shared/snapshot_gate.sh ch009 v1 2>&1 >/dev/null) || rc=$?
  [[ "$rc" -ne 0 ]] || fail "expected non-zero exit on missing vol"
  echo "$ERR" | grep -Fq "gate_fail:vol_snapshot_missing" || fail "expected vol missing error; got: $ERR"
  pass "test_fail_missing_vol"
}

# Test 5: volume: header missing -> gate_fail:volume_header_missing
test_fail_missing_volume_header() {
  local ROOT="$TMP_DIR/gate5"
  make_good_fixture "$ROOT"
  cat > "$ROOT/manuscript/chapters/ch009/outlines/outline_v1-context.md" <<'EOF'
# ch009 context snapshot

---

body
EOF
  local ERR rc=0
  ERR=$(cd "$ROOT" && bash .codex/skills/_shared/snapshot_gate.sh ch009 v1 2>&1 >/dev/null) || rc=$?
  [[ "$rc" -ne 0 ]] || fail "expected non-zero exit on missing volume header"
  echo "$ERR" | grep -Fq "gate_fail:volume_header_missing" || fail "expected volume header missing error; got: $ERR"
  pass "test_fail_missing_volume_header"
}

# Test 6: canon hash drift -> gate_fail:canon_snapshot_drift
test_fail_canon_drift() {
  local ROOT="$TMP_DIR/gate6"
  make_good_fixture "$ROOT"
  echo "tampered!" >> "$ROOT/manuscript/snapshots/canon.snapshot.md"
  local ERR rc=0
  ERR=$(cd "$ROOT" && bash .codex/skills/_shared/snapshot_gate.sh ch009 v1 2>&1 >/dev/null) || rc=$?
  [[ "$rc" -ne 0 ]] || fail "expected non-zero exit on canon drift"
  echo "$ERR" | grep -Fq "gate_fail:canon_snapshot_drift" || fail "expected canon drift error; got: $ERR"
  pass "test_fail_canon_drift"
}

# Test 7: vol hash drift -> gate_fail:vol_snapshot_drift
test_fail_vol_drift() {
  local ROOT="$TMP_DIR/gate7"
  make_good_fixture "$ROOT"
  echo "tampered!" >> "$ROOT/manuscript/snapshots/vol1.snapshot.md"
  local ERR rc=0
  ERR=$(cd "$ROOT" && bash .codex/skills/_shared/snapshot_gate.sh ch009 v1 2>&1 >/dev/null) || rc=$?
  [[ "$rc" -ne 0 ]] || fail "expected non-zero exit on vol drift"
  echo "$ERR" | grep -Fq "gate_fail:vol_snapshot_drift" || fail "expected vol drift error; got: $ERR"
  pass "test_fail_vol_drift"
}

echo "=== test_snapshot_gate.sh ==="
test_success_three_paths
test_fail_missing_chapter_context
test_fail_missing_canon
test_fail_missing_vol
test_fail_missing_volume_header
test_fail_canon_drift
test_fail_vol_drift
echo "=== ALL PASS ==="
