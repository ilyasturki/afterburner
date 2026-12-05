#!/usr/bin/env bash
# Usage: retire.sh <run dir> <repo> [branch prefix]
# Retires each landed branch named in <run dir>/retire/<slug> (its ready sha), checked out as <branch prefix><slug> (default worktree-<slug>):
# its sessions are stopped and its worktree unlocked (Claude Code locks it while a session lives, done ones included), its worktree goes,
# then its sessions through `claude rm` (which keeps a session while its worktree exists), then its branch. Run again until retire/ is empty; land.sh and loop.sh both do.
# Pending while its session is working, unless RETIRE_WORKING is set, as at the report, where such a session is stuck. Dropped with a kept line when the branch moved past what landed, its worktree holds
# uncommitted changes, or the slug is back in ready/, failed/, questions/ or waiting/.
# Retired once the branch is gone; a failure leaves the slug pending, with what failed in <run dir>/retire/<slug>.err.
# Prints one line per outcome: retired <slug>, or kept <slug>: <reason>.
set -uo pipefail
run=$1 repo=$2 prefix=${3:-worktree-}
mkdir -p "$run/retire"
exec 7>"$run/retire.lock"
flock -n 7 || exit 0

worktree_of() { git -C "$repo" worktree list --porcelain | awk -v b="branch refs/heads/$1" '/^worktree /{w=substr($0,10)} $0==b{print w}'; }

for f in "$run/retire"/*; do
    [ -f "$f" ] && [ "${f%.err}" = "$f" ] || continue
    slug=${f##*/} sha=$(cat "$f") branch=$prefix${f##*/}
    drop() { rm -f "$f" "$f.err"; [ -z "${1:-}" ] || echo "kept $slug: $1"; }
    for d in ready failed questions waiting; do
        [ -e "$run/$d/$slug" ] || [ -e "$run/$d/$slug.md" ] && { drop "back in $d/"; continue 2; }
    done
    tip=$(git -C "$repo" rev-parse -q --verify "refs/heads/$branch") || { drop; continue; }
    [ "$tip" = "$sha" ] || { drop "$branch has commits after its ready"; continue; }
    where=$(worktree_of "$branch")
    [ -z "$where" ] || [ -z "$(git -C "$where" status --porcelain 2>/dev/null)" ] || { drop "uncommitted changes in $where"; continue; }
    if ! sessions=$(claude agents --json --all --cwd "$repo" 2>"$f.err" | jq -c --arg s "$slug" '[.[] | select(.name == $s)]'); then
        continue
    fi
    [ -n "${RETIRE_WORKING:-}" ] || [ "$(jq '[.[] | select(.state == "working")] | length' <<<"$sessions")" = 0 ] || { rm -f "$f.err"; continue; }
    : >"$f.err"
    if [ -n "$where" ]; then
        while read -r id; do timeout 60 claude stop "$id" >/dev/null 2>&1; done < <(jq -r '.[].id' <<<"$sessions")
        git -C "$repo" worktree unlock "$where" 2>/dev/null
        git -C "$repo" worktree remove "$where" 2>>"$f.err" || continue
    fi
    while read -r id; do
        out=$(claude rm "$id" 2>&1)
        tok=$(grep -o -- '--discard-unpushed [0-9a-f]*@[0-9a-f]*' <<<"$out" | head -1)
        [ -z "$tok" ] || out=$(claude rm "$id" $tok 2>&1)
        echo "claude rm $id: $out" >>"$f.err"
    done < <(jq -r '.[].id' <<<"$sessions")
    left=$(claude agents --json --all --cwd "$repo" 2>>"$f.err" | jq --arg s "$slug" '[.[] | select(.name == $s)] | length') || continue
    [ "$left" = 0 ] || continue
    git -C "$repo" rev-parse -q --verify "refs/heads/$branch" >/dev/null && { git -C "$repo" branch -q -D "$branch" 2>>"$f.err" || continue; }
    drop
    echo "retired $slug"
done
