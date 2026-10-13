#!/usr/bin/env bash
#
# Wrapper that runs generate_random_secrets.py with an interactive menu so the
# operator picks which secret(s) to write into ./secrets/<name>.txt.
#
# Usage:
#   ./generate_random_secrets.sh                                 # defaults
#   ./generate_random_secrets.sh path/to/target_dir              # custom target
#   ./generate_random_secrets.sh path/to/target_dir path/to/templates_dir

set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PY="$HERE/generate_random_secrets.py"

TARGET_DIR="${1:-$HERE/secrets}"
TEMPLATES_DIR="${2:-$HERE/secrets_template}"

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 not found" >&2
  exit 1
fi

if [ ! -f "$PY" ]; then
  echo "generator not found: $PY" >&2
  exit 1
fi

python3 "$PY" "$TARGET_DIR" "$TEMPLATES_DIR"
