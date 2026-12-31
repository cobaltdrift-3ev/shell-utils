#!/usr/bin/env bash
# Report days until the TLS certificate of each host expires.
set -euo pipefail

WARN_DAYS=14
HOSTS=()

usage() {
    cat <<'EOF'
usage: cert-check.sh [--warn DAYS] HOST[:PORT] [HOST[:PORT] ...]

Exit status is 1 when any certificate expires within the warning window.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --warn) WARN_DAYS="$2"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        -*) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
        *) HOSTS+=("$1"); shift ;;
    esac
done

[[ ${#HOSTS[@]} -gt 0 ]] || { usage >&2; exit 2; }

command -v openssl >/dev/null || { echo "openssl not found" >&2; exit 2; }

warn=0
for target in "${HOSTS[@]}"; do
    # Accept host, host:port and [ipv6]:port. A bare IPv6 address (no port) is
    # ambiguous with host:port, so require brackets when a port is given.
    if [[ "$target" =~ ^\[(.+)\]:([0-9]+)$ ]]; then
        host="${BASH_REMATCH[1]}"
        port="${BASH_REMATCH[2]}"
    elif [[ "$target" == *:* && "${target##*:}" =~ ^[0-9]+$ && "${target%:*}" != *:* ]]; then
        host="${target%:*}"
        port="${target##*:}"
    else
        host="$target"
        port=443
    fi

    end_date="$(echo | timeout 10 openssl s_client -servername "$host" -connect "$host:$port" 2>/dev/null \
        | openssl x509 -noout -enddate 2>/dev/null | cut -d= -f2 || true)"

    if [[ -z "$end_date" ]]; then
        echo "FAIL  $host:$port  (could not read certificate)"
        warn=1
        continue
    fi

    end_epoch="$(date -d "$end_date" +%s 2>/dev/null || date -j -f "%b %d %T %Y %Z" "$end_date" +%s)"
    now_epoch="$(date +%s)"
    days=$(( (end_epoch - now_epoch) / 86400 ))

    if (( days < 0 )); then
        echo "EXPIRED  $host:$port  ($end_date)"
        warn=1
    elif (( days <= WARN_DAYS )); then
        echo "WARN     $host:$port  ${days}d left ($end_date)"
        warn=1
    else
        echo "ok       $host:$port  ${days}d left"
    fi
done

exit "$warn"
