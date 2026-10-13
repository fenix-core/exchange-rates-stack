#!/usr/bin/env bash
#
# Wrapper that runs generate_secrets.py to copy secrets_template/*_template.txt
# into secrets/<name>.txt, preserving any pre-existing real values.
#
# Usage:
#   ./generate_secrets.sh                                  # uses ./secrets_template → ./secrets
#   ./generate_secrets.sh path/to/source_dir               # custom source dir
#   ./generate_secrets.sh path/to/source_dir path/to/target_dir

set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PY="$HERE/generate_secrets.py"

SOURCE_DIR="${1:-$HERE/secrets_template}"
TARGET_DIR="${2:-$HERE/secrets}"

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 not found" >&2
  exit 1
fi

if [ ! -f "$PY" ]; then
  echo "generator not found: $PY" >&2
  exit 1
fi

python3 "$PY" "$SOURCE_DIR" "$TARGET_DIR"
