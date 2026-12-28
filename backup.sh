#!/usr/bin/env bash
# rsync a directory into a dated snapshot and prune old snapshots.
set -euo pipefail

SRC=""
DST=""
KEEP=7
YES=0
COMPRESS=0

usage() {
    cat <<'EOF'
usage: backup.sh --src DIR --dst DIR [--keep N] [--compress] [--yes]

  --src DIR      directory to back up
  --dst DIR      where snapshots are written
  --keep N       number of snapshots to keep (default 7)
  --compress     pass --compress to rsync
  --yes          do not prompt before pruning
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --src) SRC="$2"; shift 2 ;;
        --dst) DST="$2"; shift 2 ;;
        --keep) KEEP="$2"; shift 2 ;;
        --compress) COMPRESS=1; shift ;;
        --yes) YES=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
    esac
done

[[ -n "$SRC" && -n "$DST" ]] || { usage >&2; exit 2; }
[[ -d "$SRC" ]] || { echo "source is not a directory: $SRC" >&2; exit 2; }
mkdir -p "$DST"

STAMP="$(date +%Y-%m-%d_%H%M)"
TARGET="$DST/$STAMP"
LATEST="$(find "$DST" -maxdepth 1 -type d -name '20??-??-??_????' | sort | tail -n 1 || true)"

RSYNC_OPTS=(-a --delete --numeric-ids)
[[ $COMPRESS -eq 1 ]] && RSYNC_OPTS+=(--compress)
[[ -n "$LATEST" ]] && RSYNC_OPTS+=(--link-dest="$LATEST")

echo "backing up $SRC -> $TARGET"
if [[ -n "$LATEST" ]]; then
    echo "hard-linking against $LATEST"
fi
rsync "${RSYNC_OPTS[@]}" "$SRC/" "$TARGET/"

mapfile -t OLD < <(find "$DST" -maxdepth 1 -type d -name '20??-??-??_????' | sort | head -n -"$KEEP")
if [[ ${#OLD[@]} -eq 0 ]]; then
    echo "nothing to prune (keeping $KEEP)"
    exit 0
fi

echo "would remove ${#OLD[@]} old snapshot(s):"
printf '  %s\n' "${OLD[@]}"
if [[ $YES -eq 0 && -t 0 ]]; then
    read -r -p "remove them? [y/N] " answer
    [[ "$answer" == "y" || "$answer" == "Y" ]] || { echo "aborted"; exit 1; }
fi
printf '%s\n' "${OLD[@]}" | xargs -r rm -rf --
echo "done"
