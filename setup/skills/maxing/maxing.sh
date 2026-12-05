#!/usr/bin/env bash
# The shell side of the maxing skill (~/.config/claude/skills/maxing): the
# run's state and branch, which subscription lane to burn, worker runs in the
# main checkout or a worktree, landing a worktree, the wait until a lane opens,
# and the push to the phone.
set -euo pipefail

readonly SELF=${0##*/}
readonly SKILL="$HOME/.config/claude/skills/maxing"
readonly LAND="$HOME/.config/claude/skills/dispatch/land.sh"
# Same files claude-statusline writes and `usage` reads: one per account,
# named after its config dir. /api/oauth/usage is never called, its hourly
# quota per OAuth session is shared with those two.
readonly SNAPSHOTS="${XDG_CACHE_HOME:-$HOME/.cache}/usage"
readonly DEEPSEEK_MODEL=deepseek-v4-flash
readonly CEIL=99
readonly WEEK=604800

declare -rA CLAUDE_DIR=(
  [claude-1]="$HOME/.config/claude"
  [claude-2]="$HOME/.config/claude-2"
)

usage() {
  cat <<EOF
usage: $SELF init                      open this repo's run, or start one: state dir, branch, checkout
       $SELF quota [--json]            lanes, their state, burn order
       $SELF work [--tree] <lane> <role> <slug> <task>
                                       one worker run, in the run's checkout or worktree <slug>
       $SELF land <slug>               ready worktree <slug> and land every ready tree on the run branch
       $SELF wait                      block until a lane can burn or INBOX.md changes
       $SELF note <text>               leave the run a note in INBOX.md
       $SELF notify <message>          push to the phone

lanes: claude-1 claude-2 codex deepseek     roles: planner builder reviewer
EOF
}

die() {
  echo "$SELF: $*" >&2
  exit 1
}

# The main checkout, also when called from inside a worktree.
main_checkout() {
  dirname "$(git rev-parse --path-format=absolute --git-common-dir)"
}

state_dir() {
  echo "${XDG_STATE_HOME:-$HOME/.local/state}/maxing/$(basename "$(main_checkout)")"
}

STATE=''
git rev-parse --git-dir >/dev/null 2>&1 && STATE=$(state_dir)

need_run() {
  [[ -n $STATE && -e $STATE/checkout ]] || die "no run in this repo: '$SELF init'"
}

# Every push URL rewritten to a remote helper that does not exist: fetches
# still work, pushes fail.
no_push() {
  local prefixes=(https: http: ssh: git@ git: file: / .) i=0
  for p in "${prefixes[@]}"; do
    export "GIT_CONFIG_KEY_$i=url.maxing-no-push:.pushInsteadOf" "GIT_CONFIG_VALUE_$i=$p"
    i=$((i + 1))
  done
  export GIT_CONFIG_COUNT=$i
}

claude_lane() {
  local lane=$1 snap
  snap="$SNAPSHOTS/$(basename "${CLAUDE_DIR[$lane]}").json"
  if [[ -r $snap ]]; then
    jq -c --arg lane "$lane" '{
      lane: $lane,
      h5: .five_hour.percent, h5_reset: .five_hour.resets_at,
      d7: .seven_day.percent, d7_reset: .seven_day.resets_at
    }' "$snap"
  else
    jq -nc --arg lane "$lane" '{lane: $lane}'
  fi
}

codex_lane() {
  omp usage --json -p openai-codex 2>/dev/null | jq -c '
    [.reports[].limits[] | {
      short: (.window.durationMs <= 21600000),
      pct: (.amount.usedFraction * 100 | round),
      reset: (.window.resetsAt / 1000 | floor)
    }] as $l
    | {lane: "codex"}
      + ($l | map(select(.short)) | first // {} | {h5: .pct, h5_reset: .reset})
      + ($l | map(select(.short | not)) | first // {} | {d7: .pct, d7_reset: .reset})
  ' || jq -nc '{lane: "codex"}'
}

quota_json() {
  local now
  now=$(date +%s)
  {
    claude_lane claude-1
    claude_lane claude-2
    codex_lane
  } | jq -sc --argjson now "$now" --argjson ceil "$CEIL" --argjson week "$WEEK" '
    # A window past its reset has rolled over: nothing used in the new one yet.
    map(
      (if .h5_reset != null and .h5_reset <= $now then .h5 = 0 | .h5_reset = null else . end)
      | (if .d7_reset != null and .d7_reset <= $now then .d7 = 0 | .d7_reset += $week else . end)
      | .state = (
          if .d7 == null then "unknown"
          elif .d7 >= $ceil then "spent"
          elif (.h5 // 0) >= $ceil then "cooldown"
          else "burn" end)
      | .opens = (
          if .state == "cooldown" then .h5_reset
          elif .state == "spent" then .d7_reset
          else null end)
      | .urgency = (if .state == "burn" then (100 - .d7) / ([((.d7_reset // ($now + $week)) - $now) / 3600, 1] | max) else 0 end)
    )
    | {
        now: $now,
        lanes: .,
        order: ((map(select(.state == "burn")) | sort_by(-.urgency)) + map(select(.state == "unknown")) | map(.lane)),
        wake: (map(.opens // empty) | min)
      }'
}

quota() {
  local json
  json=$(quota_json)
  if [[ ${1-} == --json ]]; then
    echo "$json"
    return
  fi
  jq -r '
    def when: if . == null then "-" else strflocaltime("%a %d %H:%M") end;
    def pct: if . == null then "-" else "\(.)%" end;
    (["lane", "5h", "5h reset", "7d", "7d reset", "state", "opens"] | @tsv),
    (.lanes[] | [.lane, (.h5 | pct), (.h5_reset | when), (.d7 | pct), (.d7_reset | when), .state, (.opens | when)] | @tsv)
  ' <<<"$json" | column -t -s $'\t'
  jq -r '
    "",
    "burn order: \(.order | join(" ") | if . == "" then "none" else . end)",
    "wake: \(.wake | if . == null then "-" else strflocaltime("%a %d %H:%M") end)"
  ' <<<"$json"
}

# Writes the account's snapshot from the last rate_limit_event of a stream-json
# run, under claude-statusline's rule: a snapshot gives way only to a later
# 5h window, or to more usage inside the one it already holds.
record_claude() {
  local lane=$1 log=$2 snap new tmp
  snap="$SNAPSHOTS/$(basename "${CLAUDE_DIR[$lane]}").json"
  new=$(jq -c 'select(.type == "rate_limit_event") | .rate_limit_info.unifiedWindows
    | {five_hour: {percent: (.five_hour.utilization * 100 | round), resets_at: .five_hour.resetsAt},
       seven_day: {percent: (.seven_day.utilization * 100 | round), resets_at: .seven_day.resetsAt}}' "$log" 2>/dev/null | tail -n 1 || true)
  [[ -n $new ]] || return 0
  if [[ -r $snap ]] && jq -e --argjson new "$new" '
      .five_hour.resets_at > $new.five_hour.resets_at
      or (.five_hour.resets_at == $new.five_hour.resets_at and .five_hour.percent > $new.five_hour.percent)
    ' "$snap" >/dev/null; then
    return 0
  fi
  mkdir -p "$SNAPSHOTS"
  tmp="$snap.$$"
  printf '%s\n' "$new" >"$tmp" && mv -f "$tmp" "$snap"
}

work() {
  local tree=false
  [[ ${1-} == --tree ]] && tree=true && shift
  (($# == 4)) || die "work takes [--tree] <lane> <role> <slug> <task>"
  need_run
  local lane=$1 role=$2 slug=$3 task=$4 run branch dir log prompt status=0
  run=$(<"$STATE/branch")
  branch=$run
  dir=$(<"$STATE/checkout")
  if $tree; then
    branch="$run--$slug"
    dir="$STATE/trees/$slug"
    if [[ ! -d $dir ]]; then
      if git show-ref -q --verify "refs/heads/$branch"; then
        git worktree add -q "$dir" "$branch"
      else
        git worktree add -q -b "$branch" "$dir" "$run"
      fi
    fi
  fi
  no_push
  mkdir -p "$STATE/logs"
  log="$STATE/logs/$(date +%F-%H%M%S)-$slug-$role-$lane.log"
  prompt="Read $SKILL/worker.md and follow it as a $role. Run state: $STATE. Task $slug: $task Commit as you go through the commit skill, on branch $branch, for this whole session."
  case $lane in
    claude-1 | claude-2)
      # The leading keyword opts the worker into Workflow fan-out.
      env -C "$dir" CLAUDE_CONFIG_DIR="${CLAUDE_DIR[$lane]}" timeout 4h \
        claude -p "ultracode. $prompt" --add-dir "$STATE" --permission-mode auto \
        --output-format stream-json --verbose >"$log" 2>&1 || status=$?
      record_claude "$lane" "$log"
      jq -r 'select(.type == "result") | .result // "(no result)", "is_error: \(.is_error)"' "$log" 2>/dev/null |
        tail -n 200 || true
      ;;
    # Rides omp's default model role, which points at the Codex subscription.
    codex)
      env -C "$dir" timeout 4h omp -p --no-title --add-dir "$STATE" "$prompt" >"$log" 2>&1 || status=$?
      tail -n 200 "$log"
      ;;
    deepseek)
      env -C "$dir" timeout 4h omp -p --no-title --add-dir "$STATE" \
        --model "deepseek/$DEEPSEEK_MODEL:high" "$prompt" >"$log" 2>&1 || status=$?
      tail -n 200 "$log"
      ;;
    *) die "unknown lane: $lane" ;;
  esac
  echo "exit: $status   log: $log"
  return "$status"
}

# Readies the tree's tip and runs dispatch's landing queue on the run branch;
# a tree whose branch landed as readied goes, branch with it.
land() {
  (($# == 1)) || die "land takes a slug"
  need_run
  local slug=$1 run main tree out line s
  run=$(<"$STATE/branch")
  main=$(<"$STATE/checkout")
  tree="$STATE/trees/$slug"
  [[ -d $tree ]] || die "no worktree $tree"
  if [[ -n $(git -C "$tree" status --porcelain) ]]; then
    echo "dirty: $tree has uncommitted changes"
    return 1
  fi
  [[ -x $STATE/check ]] || die "no $STATE/check: trees land only once it exists"
  mkdir -p "$STATE/ready"
  git -C "$tree" rev-parse HEAD >"$STATE/ready/$slug"
  out=$(bash "$LAND" "$STATE" "$main" "$run" "$run--") || true
  [[ -n $out ]] && echo "$out"
  while read -r line; do
    [[ $line == landed\ * ]] || continue
    s=$(cut -d' ' -f2 <<<"$line")
    grep -q "^kept $s:" <<<"$out" && continue
    git -C "$main" worktree remove --force "$STATE/trees/$s"
    git -C "$main" branch -q -D "$run--$s"
  done <<<"$out"
}

inbox_stamp() {
  stat -c %Y "$STATE/INBOX.md" 2>/dev/null || echo 0
}

wait_lane() {
  local json now wake inbox
  inbox=$(inbox_stamp)
  while :; do
    json=$(quota_json)
    if jq -e '.order | length > 0' <<<"$json" >/dev/null; then
      jq -r '"lane open: \(.order[0])"' <<<"$json"
      return
    fi
    if [[ $(inbox_stamp) != "$inbox" ]]; then
      echo "INBOX.md changed"
      return
    fi
    now=$(date +%s)
    wake=$(jq -r '.wake // 0' <<<"$json")
    # Rechecks at least every 30 min: Codex's figures only move when polled.
    sleep $((wake && wake > now && wake - now < 1800 ? wake - now + 30 : 1800))
  done
}

note() {
  (($# > 0)) || die "note takes a text"
  need_run
  printf -- '- %s: %s\n' "$(date '+%F %H:%M')" "$*" >>"$STATE/INBOX.md"
}

notify() {
  (($# > 0)) || die "notify takes a message"
  fish -c 'notify $argv' "maxing · $(basename "$(main_checkout 2>/dev/null || pwd)"): $*"
}

# The run works in its own worktree, so the user's checkout, its branch and
# its uncommitted edits stay untouched. A repo with no commit yet has nothing
# to branch a worktree from, so the run takes it over in place.
init() {
  (($# == 0)) || die "init takes no argument"
  local branch checkout
  if [[ -n $STATE && -e $STATE/checkout ]]; then
    echo "run: resumed"
  else
    branch=maxing/$(date +%F-%H%M)
    if [[ -z $STATE ]]; then
      git init -q -b "$branch"
      STATE=$(state_dir)
      checkout=$PWD
    elif ! git rev-parse -q --verify HEAD >/dev/null; then
      git symbolic-ref HEAD "refs/heads/$branch"
      checkout=$(main_checkout)
    else
      checkout=$STATE/run
      mkdir -p "$STATE"
      git worktree add -q -b "$branch" "$checkout" HEAD
    fi
    mkdir -p "$STATE"
    echo "$branch" >"$STATE/branch"
    echo "$checkout" >"$STATE/checkout"
    echo "run: new"
  fi
  echo "state: $STATE"
  echo "branch: $(<"$STATE/branch")"
  echo "checkout: $(<"$STATE/checkout")"
}

case ${1-} in
  init | quota | work | land | note | notify) cmd=$1 && shift && "$cmd" "$@" ;;
  wait) shift && wait_lane ;;
  -h | --help | '') usage ;;
  *) usage >&2 && exit 1 ;;
esac
