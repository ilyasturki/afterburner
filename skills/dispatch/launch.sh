#!/usr/bin/env bash
# Usage: launch.sh <run dir> <repo root> <slug> <model> <effort> [risky]
# Starts the background worktree session for brief <run dir>/<repo>/<slug>.md on the branch <repo> has checked out,
# unless the sessions live across every run in the dispatch state dir, parked ones aside, reach <run dir>/cap (default 10),
# or less than 4 GiB of memory is free (exit 3 either way). Only a risky brief keeps the advisor. No session can ask the user: nobody watches it.
set -euo pipefail
run=${1%/} repo=$2 slug=$3 model=$4 effort=$5 risky=${6:-}
skill=$(dirname "$(readlink -f "$0")")
dir=$run/${repo##*/}
[ -f "$dir/$slug.md" ] || { echo "no brief $dir/$slug.md"; exit 1; }
[ -s "$run/dispatcher" ] || { echo "no $run/dispatcher: write this session's name there first"; exit 1; }
briefs=$(for b in "${run%/*}"/*/*/*.md; do s=$(basename "$b" .md); [ -e "${b%/*}/waiting/$s" ] || echo "$s"; done)
working=$(claude agents --json | jq --arg b "$briefs" '($b | split("\n")) as $s | [.[] | select(.state != "done" and .state != "failed" and (.name as $n | $s | index([$n])))] | length')
cap=$(cat "$run/cap" 2>/dev/null || echo 10)
[ "$working" -lt "$cap" ] || { echo "cap: $working sessions live"; exit 3; }
free=$(awk '/^MemAvailable:/ {print int($2 / 1048576)}' /proc/meminfo 2>/dev/null || echo 99)
[ "${free:-99}" -ge 4 ] || { echo "cap: $free GiB free"; exit 3; }
base=$(git -C "$repo" symbolic-ref --short HEAD)
review= advisor='"env":{"CLAUDE_CODE_DISABLE_ADVISOR_TOOL":"1"},'
[ "$risky" = risky ] && advisor= review=", then /code-review high --fix has run on branch worktree-$slug with its fixes committed"
status=0
out=$(env -C "$repo" claude --add-dir "$run" "$skill" -w "$slug" -n "$slug" --disallowedTools AskUserQuestion --model "$model" --effort "$effort" --permission-mode auto --autocompact 250k --bg \
    --settings "{$advisor\"hooks\":{\"SessionStart\":[{\"matcher\":\"compact\",\"hooks\":[{\"type\":\"command\",\"command\":\"echo 'Run dir $run, repo dir $dir, slug $slug, base $base. Re-read $skill/session.md and your brief $dir/$slug.md before going on.'\"}]}]}}" \
    "/goal every item of $dir/$slug.md is done and committed$review, and the branch is readied as $skill/session.md says (the queue consuming the ready file into landed/ keeps it met), with $dir/owed/$slug.md listing what the branch cannot exercise, for the dispatcher to run after landing (or saying none). Run dir $run, repo dir $dir, slug $slug, base $base. Follow $skill/session.md; run git from your worktree, never with -C. Commit as you go through the commit skill, for this whole session, including the changes the dispatcher sends you.") || status=$?
printf '%s\n' "$out"
# Read by activity-watch, which shows the job under the session running this script.
job=$(sed -n 's/^backgrounded · \([0-9a-f]\{8\}\) · .*/\1/p' <<<"$out")
[ -z "$job" ] || [ -z "${CLAUDE_PID:-}" ] || printf '{"launch":"%s","by":%s}\n' "$job" "$CLAUDE_PID" >"${XDG_RUNTIME_DIR:-/tmp}/agents/launch-$job.json"
exit $status
