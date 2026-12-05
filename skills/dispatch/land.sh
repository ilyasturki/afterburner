#!/usr/bin/env bash
# Usage: land.sh <run dir> <repo> <base> [branch prefix]
# Lands every branch named in <run dir>/ready/<slug> (its tip sha), checked out as <branch prefix><slug> (default worktree-<slug>):
# one stack on <base>, one <run dir>/check-fast run with the stack's base sha as its argument, one fast-forward.
# The check runs through slot.sh, like every session's check-fast.
# A branch whose ready file was removed or rewritten during the check stays out. Removes its worktree <run dir>/land on exit.
# Red: bisects the stack, lands the green prefix, the culprit goes to failed/. Conflict: that branch goes to failed/.
# A landed branch goes to <run dir>/retire/ for retire.sh, which this runs after each fast-forward.
# A landed branch that deletes test files, cuts lines from them or adds a skip lists them in <run dir>/tests/<slug>.
# Prints one line per outcome: landed <slug> <range>, retire.sh's lines, failed <slug>, or blocked (git's refusal in <run dir>/blocked).
set -uo pipefail
run=$1 repo=$2 base=$3 prefix=${4:-worktree-}
skill=$(dirname "$(readlink -f "$0")")
exec 9>"$run/land.lock"
flock -n 9 || exit 0
mkdir -p "$run/ready" "$run/questions" "$run/landed" "$run/failed" "$run/retire" "$run/tests"
wt=$run/land
log=$run/land.log
[ -d "$wt" ] || git -C "$repo" worktree add -q --detach "$wt" "$base" || exit 1
trap 'git -C "$repo" worktree remove --force "$wt"' EXIT

goto() { git -C "$wt" reset -q --hard && git -C "$wt" checkout -q --detach "$1"; }

# The latest red log is always the culprit's: each red found moves the bisection's upper bound down to it.
check_at() {
    goto "$1" || return 1
    (cd "$wt" && bash "$skill/slot.sh" sh "$run/check-fast" "$tip") >"$log" 2>&1 && return 0
    cp "$log" "$log.red"
    return 1
}

fail() {
    { echo "$2"; echo; cat; } >"$run/failed/$1"
    [ "$(cat "$run/ready/$1" 2>/dev/null)" = "$3" ] && rm -f "$run/ready/$1"
    echo "failed $1"
}

specs=(':(glob)**/*.test.*' ':(glob)**/*.spec.*' ':(glob)**/*_test.*' ':(glob)**/test_*' ':(glob)**/test/**' ':(glob)**/tests/**' ':(glob)**/__tests__/**' ':(glob)**/e2e/**')
weakened() {
    git -C "$wt" diff --numstat --diff-filter=M "$1" "$2" -- "${specs[@]}" | awk '$1 != "-" && $2 > $1 {print "cut " $2 - $1 " lines: " $3}'
    git -C "$wt" diff --name-only --diff-filter=D "$1" "$2" -- "${specs[@]}" | sed 's/^/deleted: /'
    git -C "$wt" diff -U0 "$1" "$2" -- "${specs[@]}" | grep -E '^\+[^+]' |
        grep -E '\.(skip|only|fixme|todo)\(|\bx(it|describe|test)\(|@pytest\.mark\.(skip|xfail)|#\[ignore\]|\bt\.Skip' | sed 's/^+/skip: /'
}

# A checkout of <base> takes the fast-forward through merge, which keeps local edits to the files it doesn't touch.
advance() {
    local where
    where=$(git -C "$repo" worktree list --porcelain | awk -v b="branch refs/heads/$base" '/^worktree /{w=substr($0,10)} $0==b{print w}')
    if [ -n "$where" ]; then
        git -C "$where" merge -q --ff-only "$1" 2>"$run/advance.err"
    else
        git -C "$repo" update-ref "refs/heads/$base" "$1" "$tip" 2>"$run/advance.err"
    fi
}

while :; do
    mapfile -t queue < <(ls -tr "$run/ready")
    [ ${#queue[@]} -gt 0 ] || exit 0
    tip=$(git -C "$repo" rev-parse "$base")
    goto "$tip" || exit 1
    slugs=() shas=() tips=("$tip")
    for slug in "${queue[@]}"; do
        sha=$(cat "$run/ready/$slug")
        top=$(git -C "$wt" rev-parse HEAD)
        if git -C "$wt" rebase -q --onto "$top" "$tip" "$sha" >"$log" 2>&1; then
            slugs+=("$slug") shas+=("$sha") tips+=("$(git -C "$wt" rev-parse HEAD)")
            continue
        fi
        mapfile -t files < <(git -C "$wt" diff --name-only --diff-filter=U)
        git -C "$wt" rebase --abort 2>/dev/null
        goto "$top"
        fork=$(git -C "$wt" merge-base "$sha" "$top" 2>/dev/null || echo "$tip")
        {
            echo "conflicting files, and the commits the branch didn't have that touched them:"
            for f in "${files[@]}"; do
                echo "$f"
                git -C "$wt" log --format='  %s' "$fork..$top" -- "$f"
            done
        } | fail "$slug" "conflict stacking $sha on $base: rebase on $base, resolve, ready again" "$sha"
    done
    n=${#slugs[@]}
    [ "$n" -gt 0 ] || continue

    good=$n
    if ! check_at "${tips[n]}"; then
        lo=0 hi=$n
        while [ $((hi - lo)) -gt 1 ]; do
            mid=$(((lo + hi) / 2))
            if check_at "${tips[mid]}"; then lo=$mid; else hi=$mid; fi
        done
        tail -n 60 "$log.red" | fail "${slugs[hi - 1]}" "red check with ${slugs[hi - 1]} stacked on $base: fix, commit, ready again" "${shas[hi - 1]}"
        good=$lo
    fi
    for ((i = 0; i < good; i++)); do
        [ "$(cat "$run/ready/${slugs[i]}" 2>/dev/null)" = "${shas[i]}" ] || { good=$i; break; }
    done
    [ "$good" -gt 0 ] || continue

    if ! advance "${tips[good]}"; then
        [ "$(git -C "$repo" rev-parse "$base")" != "$tip" ] && continue
        echo "blocked"
        mv "$run/advance.err" "$run/blocked"
        cat "$run/blocked"
        exit 3
    fi
    rm -f "$run/advance.err" "$run/blocked"
    for ((i = 0; i < good; i++)); do
        slug=${slugs[i]}
        [ "${tips[i]}" = "${tips[i + 1]}" ] && [ -s "$run/landed/$slug" ] || echo "${tips[i]}..${tips[i + 1]}" >"$run/landed/$slug"
        [ "$(cat "$run/ready/$slug" 2>/dev/null)" = "${shas[i]}" ] && rm -f "$run/ready/$slug"
        rm -f "$run/failed/$slug"
        echo "landed $slug ${tips[i]:0:7}..${tips[i + 1]:0:7}"
        weakened "${tips[i]}" "${tips[i + 1]}" >"$run/tests/$slug"
        [ -s "$run/tests/$slug" ] || rm -f "$run/tests/$slug"
        echo "${shas[i]}" >"$run/retire/$slug"
    done
    bash "$skill/retire.sh" "$run" "$repo" "$prefix"
done
