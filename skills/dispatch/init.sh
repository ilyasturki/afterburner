#!/usr/bin/env bash
# Usage: init.sh <run dir> <repo root>...
# Makes the run dir and a repo dir per repo. A run that has a report goes to the trash first, all but what
# each repo dir keeps: check, check-fast, conventions.md, its other scripts, any git worktree, and its parked briefs
# (waiting/<slug>) with their queue lines, for the next run.
# Says when a repo's branch is behind its upstream.
set -euo pipefail
run=$1
shift
mkdir -p "$run"
report=$(ls -t "$run"/report.* 2>/dev/null | head -1 || true)
if [ -n "$report" ]; then
    old=$run/$(date -r "$report" +%F-%H%M)
    mkdir -p "$old"
    for f in "$run"/*; do
        [ "$f" = "$old" ] || [ -d "$f/landed" ] || [ -e "$f/.git" ] || mv "$f" "$old/"
    done
    for d in "$run"/*/; do
        [ -d "$d/landed" ] || continue
        name=$(basename "$d")
        mkdir -p "$old/$name"
        parked=$(ls "$d/waiting" 2>/dev/null || true)
        for f in "$d"*; do
            [ -x "$f" ] && [ -f "$f" ] || [ -e "$f/.git" ] && continue
            grep -qxF "$(basename "$f" .md)" <<<"$parked" && continue
            case ${f##*/} in check | check-fast | conventions.md | land.lock | waiting) ;; *) mv "$f" "$old/$name/" ;; esac
        done
        for slug in $parked; do grep "^$slug " "$old/$name/queue" | sed 's/ after=[^ ]*//'; done >"$d/queue" 2>/dev/null || true
        mkdir -p "$d/launched"
        for slug in $parked; do [ ! -e "$old/$name/launched/$slug" ] || touch "$d/launched/$slug"; done
    done
    trash "$old"
    echo "trashed the previous run"
fi
for repo in "$@"; do
    git -C "$repo" rev-parse --verify -q HEAD >/dev/null || { echo "no commit in $repo"; exit 1; }
    git -C "$repo" fetch -q 2>/dev/null || true
    behind=$(git -C "$repo" rev-list --count HEAD..@{u} 2>/dev/null || echo 0)
    [ "$behind" = 0 ] || echo "$repo is $behind commits behind its upstream"
    for d in ready questions failed landed owed proposals waiting; do mkdir -p "$run/${repo##*/}/$d"; done
done
