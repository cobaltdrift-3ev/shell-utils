#!/usr/bin/env bash
# Show the largest directories under a path, one screen at a time.
set -euo pipefail

ROOT="${1:-.}"
DEPTH="${2:-1}"

if [[ ! -d "$ROOT" ]]; then
    echo "not a directory: $ROOT" >&2
    exit 2
fi

echo "top $DEPTH level(s) under $ROOT"
du -h --max-depth="$DEPTH" "$ROOT" 2>/dev/null | sort -hr | head -n 25
echo "---"
df -h "$ROOT" | tail -n 1
