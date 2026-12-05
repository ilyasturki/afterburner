#!/usr/bin/env bash
cmd=$(jq -r '.tool_input.command // ""')
grep -qE '(^|[^[:alnum:]_-])p(kill|grep)([[:space:]]+-[[:alnum:]]+)*[[:space:]]+-[[:alnum:]]*f' <<<"$cmd" || exit 0
grep -qE 'p(kill|grep)([[:space:]]+-[[:alnum:]]+)*[[:space:]]+-[[:alnum:]]*f[[:alnum:]]*[[:space:]]+["'\'']?\[' <<<"$cmd" && exit 0
jq -n '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny",
  permissionDecisionReason: "pkill -f and pgrep -f match this Bash call'\''s own shell, whose command line holds the pattern: pkill kills it (exit 144) and pgrep reports it. Bracket the first letter (pkill -f \"[v]ite dev\"), or stop a server by its port (fuser -k 5391/tcp)."}}'
