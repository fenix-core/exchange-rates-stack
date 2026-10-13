#!/usr/bin/env bash
#
# Wrapper that runs generate-env.py to merge env_template.env + overwrite.env into .env.
#
# Usage:
#   ./generate-env.sh                          # uses ./overwrite.env (if exists) and writes ./.env
#   ./generate-env.sh path/to/override.env     # custom override
#   ./generate-env.sh path/to/override.env path/to/out.env

set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PY="$HERE/generate-env.py"

TEMPLATE="$HERE/env_template.env"
OVERRIDE="${1:-$HERE/overwrite.env}"
OUT="${2:-$HERE/.env}"

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 not found" >&2
  exit 1
fi

if [ ! -f "$PY" ]; then
  echo "generator not found: $PY" >&2
  exit 1
fi

python3 "$PY" "$TEMPLATE" "$OVERRIDE" "$OUT"
