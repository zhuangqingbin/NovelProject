#!/usr/bin/env bash
# Downstream-stage gate: verifies 4-layer snapshot existence + no hash drift.
# Usage: bash .codex/skills/_shared/snapshot_gate.sh <chapter_id> <version>
#
# Success (exit 0): stdout one line "CANON_CORE CANON_EXT VOL_CTX CH_DELTA_PATH"
# Failure (exit 1): stderr "gate_fail:<reason>[:<detail>]"
set -euo pipefail

CHAPTER="${1:-}"
VERSION="${2:-}"

[[ -n "$CHAPTER" && -n "$VERSION" ]] \
  || { echo "usage: $0 <chapter_id> <version>" >&2; exit 2; }

CH_CTX="manuscript/chapters/${CHAPTER}/outlines/outline_${VERSION}-context.md"
CANON_CORE="manuscript/snapshots/canon-core.snapshot.md"
CANON_EXT="manuscript/snapshots/canon-extended.snapshot.md"

# 1. Layer 3 exists + non-empty
[[ -s "$CH_CTX" ]] \
  || { echo "gate_fail:chapter_context_missing:$CH_CTX" >&2; exit 1; }

# 2. canon-core exists + non-empty
[[ -s "$CANON_CORE" ]] \
  || { echo "gate_fail:canon_core_snapshot_missing:$CANON_CORE" >&2; exit 1; }

# 3. canon-extended exists + non-empty
[[ -s "$CANON_EXT" ]] \
  || { echo "gate_fail:canon_extended_snapshot_missing:$CANON_EXT" >&2; exit 1; }

# 4. Extract volume from CH_CTX header (supports "volume: 1" or "volume: vol1")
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

# 5. Extract stored hashes from CH_CTX header (3 hashes)
STORED_CANON_CORE=$(awk '/^canon_core_snapshot_hash:[[:space:]]+/{ gsub(/^canon_core_snapshot_hash:[[:space:]]+/, ""); print; exit }' "$CH_CTX")
STORED_CANON_EXT=$(awk '/^canon_ext_snapshot_hash:[[:space:]]+/{ gsub(/^canon_ext_snapshot_hash:[[:space:]]+/, ""); print; exit }' "$CH_CTX")
STORED_VOL=$(awk '/^vol_snapshot_hash:[[:space:]]+/{ gsub(/^vol_snapshot_hash:[[:space:]]+/, ""); print; exit }' "$CH_CTX")

LIVE_CANON_CORE=$(shasum -a 1 "$CANON_CORE" | awk '{print $1}')
LIVE_CANON_EXT=$(shasum -a 1 "$CANON_EXT" | awk '{print $1}')
LIVE_VOL=$(shasum -a 1 "$VOL_SNAP" | awk '{print $1}')

# 6. Hash match (missing stored hash also counts as drift)
[[ -n "$STORED_CANON_CORE" ]] \
  || { echo "gate_fail:canon_core_snapshot_drift:stored=none live=$LIVE_CANON_CORE" >&2; exit 1; }
[[ "$STORED_CANON_CORE" == "$LIVE_CANON_CORE" ]] \
  || { echo "gate_fail:canon_core_snapshot_drift:stored=$STORED_CANON_CORE live=$LIVE_CANON_CORE" >&2; exit 1; }

[[ -n "$STORED_CANON_EXT" ]] \
  || { echo "gate_fail:canon_extended_snapshot_drift:stored=none live=$LIVE_CANON_EXT" >&2; exit 1; }
[[ "$STORED_CANON_EXT" == "$LIVE_CANON_EXT" ]] \
  || { echo "gate_fail:canon_extended_snapshot_drift:stored=$STORED_CANON_EXT live=$LIVE_CANON_EXT" >&2; exit 1; }

[[ -n "$STORED_VOL" ]] \
  || { echo "gate_fail:vol_snapshot_drift:stored=none live=$LIVE_VOL" >&2; exit 1; }
[[ "$STORED_VOL" == "$LIVE_VOL" ]] \
  || { echo "gate_fail:vol_snapshot_drift:stored=$STORED_VOL live=$LIVE_VOL" >&2; exit 1; }

# 7. Emit 4 paths
printf '%s %s %s %s\n' "$CANON_CORE" "$CANON_EXT" "$VOL_SNAP" "$CH_CTX"
