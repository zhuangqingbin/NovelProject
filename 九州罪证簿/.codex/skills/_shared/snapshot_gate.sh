#!/usr/bin/env bash
# Downstream-stage gate: verifies 3-layer snapshot existence + no hash drift.
# Usage: bash .codex/skills/_shared/snapshot_gate.sh <chapter_id> <version>
# Example: bash .codex/skills/_shared/snapshot_gate.sh ch009 v1
#
# Success (exit 0): stdout one line "CANON_PATH VOL_PATH CH_DELTA_PATH"
# Failure (exit 1): stderr "gate_fail:<reason>[:<detail>]"
set -euo pipefail

CHAPTER="${1:-}"
VERSION="${2:-}"

[[ -n "$CHAPTER" && -n "$VERSION" ]] \
  || { echo "usage: $0 <chapter_id> <version>" >&2; exit 2; }

CH_CTX="manuscript/chapters/${CHAPTER}/outlines/outline_${VERSION}-context.md"
CANON="manuscript/snapshots/canon.snapshot.md"

# 1. Layer 3 exists + non-empty
[[ -s "$CH_CTX" ]] \
  || { echo "gate_fail:chapter_context_missing:$CH_CTX" >&2; exit 1; }

# 2. Layer 1 exists + non-empty
[[ -s "$CANON" ]] \
  || { echo "gate_fail:canon_snapshot_missing:$CANON" >&2; exit 1; }

# 3. Extract volume from CH_CTX header (supports "volume: 1" or "volume: vol1")
VOL_RAW=$(awk '/^volume:[[:space:]]+/{ gsub(/^volume:[[:space:]]+/, ""); print; exit }' "$CH_CTX")
[[ -n "$VOL_RAW" ]] \
  || { echo "gate_fail:volume_header_missing:$CH_CTX" >&2; exit 1; }

# Normalize: bare number -> "vol<N>"
if [[ "$VOL_RAW" =~ ^[0-9]+$ ]]; then
  VOL="vol${VOL_RAW}"
else
  VOL="$VOL_RAW"
fi

VOL_SNAP="manuscript/snapshots/${VOL}.snapshot.md"
[[ -s "$VOL_SNAP" ]] \
  || { echo "gate_fail:vol_snapshot_missing:$VOL_SNAP" >&2; exit 1; }

# 4. Extract stored hashes from CH_CTX header
STORED_CANON=$(awk '/^global_snapshot_hash:[[:space:]]+/{ gsub(/^global_snapshot_hash:[[:space:]]+/, ""); print; exit }' "$CH_CTX")
STORED_VOL=$(awk '/^vol_snapshot_hash:[[:space:]]+/{ gsub(/^vol_snapshot_hash:[[:space:]]+/, ""); print; exit }' "$CH_CTX")

LIVE_CANON=$(shasum -a 1 "$CANON" | awk '{print $1}')
LIVE_VOL=$(shasum -a 1 "$VOL_SNAP" | awk '{print $1}')

# 5. Hash match (missing stored hash also counts as drift)
[[ -n "$STORED_CANON" ]] \
  || { echo "gate_fail:canon_snapshot_drift:stored=none live=$LIVE_CANON" >&2; exit 1; }
[[ "$STORED_CANON" == "$LIVE_CANON" ]] \
  || { echo "gate_fail:canon_snapshot_drift:stored=$STORED_CANON live=$LIVE_CANON" >&2; exit 1; }

[[ -n "$STORED_VOL" ]] \
  || { echo "gate_fail:vol_snapshot_drift:stored=none live=$LIVE_VOL" >&2; exit 1; }
[[ "$STORED_VOL" == "$LIVE_VOL" ]] \
  || { echo "gate_fail:vol_snapshot_drift:stored=$STORED_VOL live=$LIVE_VOL" >&2; exit 1; }

# 6. Emit three paths
printf '%s %s %s\n' "$CANON" "$VOL_SNAP" "$CH_CTX"
