#!/usr/bin/env bash
input=$(cat)
cmd=$(jq -r '.tool_input.command // ""' <<<"$input")
grep -qE '(^|[;&|(`[:space:]])git([[:space:]]+(-C|-c)[[:space:]]+[^[:space:]]+|[[:space:]]+--[a-z-]+(=[^[:space:]]+)?)*[[:space:]]+commit([[:space:]]|$)' <<<"$cmd" || exit 0
transcript=$(jq -r '.agent_transcript_path // .transcript_path // ""' <<<"$input")
# Inside a subagent, transcript_path is the parent's; the subagent's own sits beside it, named by agent_id.
agent=$(jq -r '.agent_id // empty' <<<"$input")
[ -n "$agent" ] && [ -f "${transcript%.jsonl}/subagents/agent-$agent.jsonl" ] && transcript=${transcript%.jsonl}/subagents/agent-$agent.jsonl
[ -f "$transcript" ] || exit 0
# S = a commit-skill call, E = a file edit outside /tmp; the latest one decides.
last=$(jq -r '
  if .type == "assistant" then
    .message.content[]? | select(.type == "tool_use")
    | if .name == "Skill" and ((.input.skill // "") | test("(^|:)commit$")) then "S"
      elif (.name | test("^(Edit|Write|MultiEdit|NotebookEdit)$"))
        and (((.input.file_path // .input.notebook_path // "") | startswith("/tmp/")) | not) then "E"
      else empty end
  elif .type == "user" then
    .message.content
    | (if type == "string" then . else ([.[]? | select(.type == "text") | .text] | join(" ")) end)
    | select(test("<command-name>/?([a-z0-9-]+:)?commit</command-name>")) | "S"
  else empty end' "$transcript" 2>/dev/null | tail -n 1)
[ "$last" = S ] && exit 0
jq -n '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny",
  permissionDecisionReason: "Every commit goes through the commit skill, one call per batch: invoke the commit skill (Skill tool, skill \"commit\") now; it stages and commits. A skill call made before your latest file edit does not cover this commit."}}'
