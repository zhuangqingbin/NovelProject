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

# Outline version is pinned to v1 for a given chapter — revise loops bump
# only the prose version (draft/humanize/review vN), never outline. VERSION
# here is the prose version, carried for logging/self-check purposes; it
# must NOT be used to locate outline_vN-context.md, which is always v1.
CH_CTX="manuscript/chapters/${CHAPTER}/outlines/outline_v1-context.md"
CANON_CORE="manuscript/snapshots/canon-core.snapshot.md"
CANON_EXT="manuscript/snapshots/canon-extended.snapshot.md"

# Reason codes (shell-only; SKILL.md Reason 代码表保持同步):
#   ch_ctx_miss[章ctx缺失]         Layer 3 不存在 / 为空
#   canon_core_miss[canon_core缺失] canon-core snapshot 不存在 / 为空
#   canon_ext_miss[canon_ext缺失]   canon-extended snapshot 不存在 / 为空
#   vol_head_miss[卷号头缺失]       Layer 3 头部 volume 字段缺失
#   vol_miss[卷快照缺失]            vol<N>.snapshot.md 不存在 / 为空
#   canon_core_drift[canon_core漂移] canon-core 当前 SHA 与 Layer 3 存储不一致
#   canon_ext_drift[canon_ext漂移]  canon-extended SHA 漂移
#   vol_drift[卷快照漂移]           vol<N> SHA 漂移

# 1. Layer 3 exists + non-empty
[[ -s "$CH_CTX" ]] \
  || { echo "gate_fail:ch_ctx_miss[章ctx缺失]:$CH_CTX" >&2; exit 1; }

# 2. canon-core exists + non-empty
[[ -s "$CANON_CORE" ]] \
  || { echo "gate_fail:canon_core_miss[canon_core缺失]:$CANON_CORE" >&2; exit 1; }

# 3. canon-extended exists + non-empty
[[ -s "$CANON_EXT" ]] \
  || { echo "gate_fail:canon_ext_miss[canon_ext缺失]:$CANON_EXT" >&2; exit 1; }

# 4. Extract volume from CH_CTX header (supports "volume: 1" or "volume: vol1")
VOL_RAW=$(awk '/^volume:[[:space:]]+/{ gsub(/^volume:[[:space:]]+/, ""); print; exit }' "$CH_CTX")
[[ -n "$VOL_RAW" ]] \
  || { echo "gate_fail:vol_head_miss[卷号头缺失]:$CH_CTX" >&2; exit 1; }

# Normalize: bare number -> "vol<N>"
if [[ "$VOL_RAW" =~ ^[0-9]+$ ]]; then
  VOL="vol${VOL_RAW}"
else
  VOL="$VOL_RAW"
fi

VOL_SNAP="manuscript/snapshots/${VOL}.snapshot.md"
[[ -s "$VOL_SNAP" ]] \
  || { echo "gate_fail:vol_miss[卷快照缺失]:$VOL_SNAP" >&2; exit 1; }

# 5. Extract stored hashes from CH_CTX header (3 hashes)
STORED_CANON_CORE=$(awk '/^canon_core_snapshot_hash:[[:space:]]+/{ gsub(/^canon_core_snapshot_hash:[[:space:]]+/, ""); print; exit }' "$CH_CTX")
STORED_CANON_EXT=$(awk '/^canon_ext_snapshot_hash:[[:space:]]+/{ gsub(/^canon_ext_snapshot_hash:[[:space:]]+/, ""); print; exit }' "$CH_CTX")
STORED_VOL=$(awk '/^vol_snapshot_hash:[[:space:]]+/{ gsub(/^vol_snapshot_hash:[[:space:]]+/, ""); print; exit }' "$CH_CTX")

LIVE_CANON_CORE=$(shasum -a 1 "$CANON_CORE" | awk '{print $1}')
LIVE_CANON_EXT=$(shasum -a 1 "$CANON_EXT" | awk '{print $1}')
LIVE_VOL=$(shasum -a 1 "$VOL_SNAP" | awk '{print $1}')

# 6. Hash match (missing stored hash also counts as drift)
[[ -n "$STORED_CANON_CORE" ]] \
  || { echo "gate_fail:canon_core_drift[canon_core漂移]:stored=none live=$LIVE_CANON_CORE" >&2; exit 1; }
[[ "$STORED_CANON_CORE" == "$LIVE_CANON_CORE" ]] \
  || { echo "gate_fail:canon_core_drift[canon_core漂移]:stored=$STORED_CANON_CORE live=$LIVE_CANON_CORE" >&2; exit 1; }

[[ -n "$STORED_CANON_EXT" ]] \
  || { echo "gate_fail:canon_ext_drift[canon_ext漂移]:stored=none live=$LIVE_CANON_EXT" >&2; exit 1; }
[[ "$STORED_CANON_EXT" == "$LIVE_CANON_EXT" ]] \
  || { echo "gate_fail:canon_ext_drift[canon_ext漂移]:stored=$STORED_CANON_EXT live=$LIVE_CANON_EXT" >&2; exit 1; }

[[ -n "$STORED_VOL" ]] \
  || { echo "gate_fail:vol_drift[卷快照漂移]:stored=none live=$LIVE_VOL" >&2; exit 1; }
[[ "$STORED_VOL" == "$LIVE_VOL" ]] \
  || { echo "gate_fail:vol_drift[卷快照漂移]:stored=$STORED_VOL live=$LIVE_VOL" >&2; exit 1; }

# 7. Emit 4 paths
printf '%s %s %s %s\n' "$CANON_CORE" "$CANON_EXT" "$VOL_SNAP" "$CH_CTX"
