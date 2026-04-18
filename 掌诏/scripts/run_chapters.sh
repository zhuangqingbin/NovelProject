#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
NOVEL_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd -- "$NOVEL_ROOT/.." && pwd)"
CORE_SCRIPT="$REPO_ROOT/scripts/run_chapters_core.sh"

if [[ ! -x "$CORE_SCRIPT" ]]; then
  echo "Shared runner not found or not executable: $CORE_SCRIPT" >&2
  exit 1
fi

NOVEL_PROJECT_ROOT="$NOVEL_ROOT" \
NOVEL_RUN_BASE_DIR="$NOVEL_ROOT/manuscript/logs" \
exec "$CORE_SCRIPT" "$@"
