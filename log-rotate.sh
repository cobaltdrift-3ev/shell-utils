#!/usr/bin/env bash
# Compress and remove old log files without pulling in logrotate.
set -euo pipefail

DIR=""
DAYS=7
GZIP=0
YES=0
PATTERN="*.log"

usage() {
    cat <<'EOF'
usage: log-rotate.sh --dir DIR [--days N] [--pattern GLOB] [--gzip] [--yes]

  --dir DIR        directory containing the logs
  --days N         age threshold in days (default 7)
  --pattern GLOB   filename glob, quoted (default *.log)
  --gzip           gzip files instead of deleting them
  --yes            skip the confirmation prompt
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dir) DIR="$2"; shift 2 ;;
        --days) DAYS="$2"; shift 2 ;;
        --pattern) PATTERN="$2"; shift 2 ;;
        --gzip) GZIP=1; shift ;;
        --yes) YES=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
    esac
done

[[ -n "$DIR" ]] || { usage >&2; exit 2; }
[[ -d "$DIR" ]] || { echo "not a directory: $DIR" >&2; exit 2; }

mapfile -t FILES < <(find "$DIR" -maxdepth 1 -type f -name "$PATTERN" -mtime +"$DAYS" | sort)
if [[ ${#FILES[@]} -eq 0 ]]; then
    echo "no files older than $DAYS day(s)"
    exit 0
fi

echo "found ${#FILES[@]} file(s) older than $DAYS day(s) in $DIR"
printf '  %s\n' "${FILES[@]}"

if [[ $YES -eq 0 && -t 0 ]]; then
    read -r -p "continue? [y/N] " answer
    [[ "$answer" == "y" || "$answer" == "Y" ]] || { echo "aborted"; exit 1; }
fi

for f in "${FILES[@]}"; do
    if [[ $GZIP -eq 1 ]]; then
        gzip -9 -- "$f"
        echo "gz   $f"
    else
        rm -f -- "$f"
        echo "rm   $f"
    fi
done
echo "done"
