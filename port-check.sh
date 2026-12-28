#!/usr/bin/env bash
# Parallel TCP connect test for host:port pairs.
set -euo pipefail

TIMEOUT=3
JOBS=8
TARGETS=()

usage() {
    cat <<'EOF'
usage: port-check.sh [--timeout SEC] [--jobs N] HOST:PORT [HOST:PORT ...]

Exit status is 0 only when every target accepts a TCP connection.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --timeout) TIMEOUT="$2"; shift 2 ;;
        --jobs) JOBS="$2"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        -*) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
        *) TARGETS+=("$1"); shift ;;
    esac
done

[[ ${#TARGETS[@]} -gt 0 ]] || { usage >&2; exit 2; }

check_one() {
    local target="$1" host port
    host="${target%:*}"
    port="${target##*:}"
    if [[ "$host" == "$target" || -z "$port" ]]; then
        echo "bad target: $target (expected host:port)" >&2
        return 2
    fi
    if timeout "$TIMEOUT" bash -c "exec 3<>/dev/tcp/$host/$port" 2>/dev/null; then
        echo "ok    $host:$port"
        return 0
    fi
    echo "fail  $host:$port"
    return 1
}

export -f check_one
export TIMEOUT

failures=0
while IFS= read -r line; do
    [[ "$line" == "fail"* ]] && failures=$((failures + 1))
done < <(printf '%s\n' "${TARGETS[@]}" | xargs -P "$JOBS" -I{} bash -c 'check_one "$@"' _ {})

echo "---"
if [[ $failures -gt 0 ]]; then
    echo "$failures of ${#TARGETS[@]} target(s) unreachable"
    exit 1
fi
echo "all ${#TARGETS[@]} target(s) reachable"
