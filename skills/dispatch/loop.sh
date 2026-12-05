#!/usr/bin/env bash
# Usage: loop.sh <run dir> <repo root>...
# Moves the run along alone and exits only when the dispatcher is needed, one line per reason:
# launches each brief of <repo dir>/queue once its predecessors have landed, starts land.sh (output in <repo dir>/land.out)
# whenever ready/ holds a branch, retire.sh (output there too) while retire/ holds one, and reports a new or changed file in questions/
# or failed/ or tests/, a blocked landing, a launch that failed, a retirement that failed, a session that stopped without readying or landing, a session still working past its budget, and "done <repo>" once every queued brief has landed or is parked.
# Queue line: <slug> <model> <effort> [risky] [budget=<minutes since launch>] [after=<slug>,<slug>]. A slug in <repo dir>/waiting/ is parked on the user:
# it doesn't launch, its session's state is not reported, and it counts as settled for "done".
set -uo pipefail
run=$1
shift
skill=$(dirname "$(readlink -f "$0")")
exec 8>"$run/loop.lock"
flock -n 8 || { echo "loop already running for $run"; exit 2; }
seen=$run/loop.seen
touch "$seen"

queued() { [ -f "$1/queue" ] && awk '$1 !~ /^#/ && NF >= 3' "$1/queue"; }

launch() {
    local repo=$1 dir=$2 slug model effort rest w risky after a ok out
    mkdir -p "$dir/launched"
    while read -r slug model effort rest; do
        [ -e "$dir/launched/$slug" ] || [ -e "$dir/waiting/$slug" ] && continue
        risky= after=
        for w in $rest; do
            case $w in risky) risky=risky ;; after=*) after=${w#after=} ;; esac
        done
        ok=1
        for a in ${after//,/ }; do [ -e "$dir/landed/$a" ] || ok=0; done
        [ $ok = 1 ] || continue
        out=$dir/launched/.$slug
        if bash "$skill/launch.sh" "$run" "$repo" "$slug" "$model" "$effort" $risky >"$out" 2>&1; then
            mv "$out" "$dir/launched/$slug"
        elif [ $? -eq 3 ]; then
            rm -f "$out"
            return 0
        fi
    done < <(queued "$dir")
}

land() {
    local repo=$1 dir=$2
    [ -n "$(ls -A "$dir/ready" 2>/dev/null)" ] || return 0
    setsid -f bash "$skill/land.sh" "$dir" "$repo" "$(git -C "$repo" symbolic-ref --short HEAD)" >>"$dir/land.out" 2>&1 </dev/null 8>&-
}

retire() {
    local repo=$1 dir=$2
    [ -n "$(ls -A "$dir/retire" 2>/dev/null)" ] || return 0
    bash "$skill/retire.sh" "$dir" "$repo" >>"$dir/land.out" 2>&1 </dev/null 8>&-
}

snap() {
    local repo=$1 dir=$2 name=${1##*/} d f slug state all
    for d in questions failed tests; do
        for f in "$dir/$d"/*; do
            [ -f "$f" ] && echo "$d $name/${f##*/} @$(cksum <"$f" | cut -d' ' -f1)"
        done
    done
    for f in "$dir/retire"/*.err; do
        [ -s "$f" ] && echo "retire $name/${f##*/}: $(tail -1 "$f") @$(cksum <"$f" | cut -d' ' -f1)"
    done
    [ -f "$dir/blocked" ] && echo "blocked $name: $dir/blocked @$(cksum <"$dir/blocked" | cut -d' ' -f1)"
    for f in "$dir/launched"/.*; do
        [ -f "$f" ] && echo "launch ${f##*/.} failed: $(tail -1 "$f") @$(cksum <"$f" | cut -d' ' -f1)"
    done
    claude agents --json --all --cwd "$repo" 2>/dev/null |
        jq -r '.[] | "\(.name // "") \(.state)"' |
        while read -r slug state; do
            [ -f "$dir/$slug.md" ] && [ "$slug" != conventions ] || continue
            [ "$state" = working ] || [ -e "$dir/waiting/$slug" ] || [ -f "$dir/ready/$slug" ] || [ -f "$dir/landed/$slug" ] && continue
            echo "session $slug $state"
        done
    now=$(date +%s)
    while read -r slug _ _ rest; do
        [[ " $rest " =~ \ budget=([0-9]+)\  ]] || continue
        [ -e "$dir/launched/$slug" ] && [ ! -e "$dir/ready/$slug" ] && [ ! -e "$dir/landed/$slug" ] && [ ! -e "$dir/waiting/$slug" ] || continue
        [ $((now - $(stat -c %Y "$dir/launched/$slug"))) -le $((BASH_REMATCH[1] * 60)) ] || echo "slow $name/$slug: past its ${BASH_REMATCH[1]} min budget"
    done < <(queued "$dir")
    all=$(queued "$dir" | awk '{print $1}')
    if [ -n "$all" ]; then
        for slug in $all; do [ -e "$dir/landed/$slug" ] || [ -e "$dir/waiting/$slug" ] || return 0; done
        echo "done $name"
    fi
}

for repo in "$@"; do
    [ -d "$run/${repo##*/}" ] || { echo "no repo dir $run/${repo##*/}"; exit 2; }
done
while :; do
    cur=$(for repo in "$@"; do
        dir=$run/${repo##*/}
        launch "$repo" "$dir"
        land "$repo" "$dir"
        retire "$repo" "$dir"
        snap "$repo" "$dir"
    done | sort)
    new=$(comm -13 "$seen" <(echo "$cur"))
    echo "$cur" >"$seen"
    if [ -n "$new" ]; then
        echo "$new" | sed 's/ @[0-9]*$//'
        exit 0
    fi
    sleep 30
done
