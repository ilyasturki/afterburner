#!/usr/bin/env bash
# Usage: slot.sh <command>...
# Runs the command holding one of the machine's slots for heavy work (a check, browser specs), waiting while none is free.
# The first slot, fast.lock, is always there. The next ones, fast.lock.2 and on, up to one per 2 CPU threads or as many as $DISPATCH_LOCKS/slots says
# (default the dispatch state dir), are taken only while memory has room: 1 GiB, plus 3 GiB for this run and for each start of the last minute.
set -uo pipefail
dir=${DISPATCH_LOCKS:-${XDG_STATE_HOME:-$HOME/.local/state}/dispatch}
busy=222
self=$(readlink -f "$0")
# 3 GiB is the peak of a browser suite with its dev server; a start takes about a minute to show in MemAvailable.
claim() {
    (
        flock 9
        now=$(date +%s)
        recent=$(awk -v t=$((now - 60)) '$1 > t' "$dir/starts" 2>/dev/null)
        if [ "$1" != 1 ]; then
            awk -v n="$(grep -c . <<<"$recent")" '/^MemAvailable:/ {exit $2 < (4 + 3 * n) * 1048576}' "${DISPATCH_MEMINFO:-/proc/meminfo}" || exit 1
        fi
        printf '%s\n' $recent "$now" >"$dir/starts"
    ) 9>>"$dir/gate.lock"
}
if [ "${1:-}" = --held ]; then
    i=$2
    shift 2
    claim "$i" || exit $busy
    exec "$@"
fi
mkdir -p "$dir"
n=$(cat "$dir/slots" 2>/dev/null || echo $(($(nproc) / 2)))
[ "$n" -ge 1 ] || n=1
while :; do
    for ((i = 1; i <= n; i++)); do
        lock=$dir/fast.lock
        [ "$i" = 1 ] || lock=$lock.$i
        flock -n -E $busy -o "$lock" bash "$self" --held "$i" "$@"
        rc=$?
        [ $rc = $busy ] || exit $rc
    done
    sleep 1
done
