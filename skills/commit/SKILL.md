---
name: commit
description: Commit the current changes, as one commit or one per concern. Use for every commit, whether the user asked for it or the work reached a point worth committing.
allowed-tools: Bash(git add:*), Bash(git status:*), Bash(git commit:*), Bash(git diff:*), Bash(git reset:*), Bash(git apply:*), Bash(git log:*), Bash(git -C:*)
---

## Context

- Status: !`git status`
- Staged diff: !`git diff --staged`
- Unstaged diff: !`git diff`
- Recent commits: !`git log --oneline -10 2>/dev/null || echo "No commits yet"`

## User context

$ARGUMENTS

User context overrides the defaults below, for scope ("everything", "only X", "except Y") and for splitting ("one commit", "split").

## Scope

- **This conversation changed files** (its own edits or its subagents'): commit only those hunks. In a file that also holds hunks from elsewhere, stage just your own: write a patch of them to the scratchpad and `git apply --cached` it.
- **Otherwise**: commit the whole working tree, untracked files included.
- **Files in another repository** than the working directory: same steps there, with `git -C <repo>`.

Nothing in scope: say so and stop.

## Splitting

One commit, unless the scope holds clearly separate concerns (different apps, features, or commit types); then one commit per concern. Split a file's hunks across commits only when they belong to different concerns.

## Message

By default, a single-line Conventional Commit, `<type>(<scope>): <description>`:
- Types: feat, fix, refactor, perf, docs, style, test, build, ci, chore, revert; `!` after the type for breaking changes
- The description names the specific thing changed (component, function, feature)
- ≤72 chars, lowercase, imperative, no period

When the repo's CLAUDE.md or AGENTS.md, or its recent `git log`, shows another convention (language, a body, an attribution trailer or none), follow the repo. Each body paragraph and each trailer is its own literal `-m` argument.

## Steps

1. `git reset -q`, so the index starts empty.
2. Per commit: stage its files with `git add <paths>` (or its hunks with `git apply --cached`), then `git commit -m "<message>"` with no pathspec, so exactly the index is committed.
3. `git status` shows only what was left out of scope.

When the repo's instructions say other sessions share its working tree, leave the index as it is: no `git reset`, no `git apply --cached`. Read `git diff --cached`, then commit whole paths with `git commit --only -m "<message>" -- <paths>`; a new file needs `git add <path>` first. If a path also holds changes this session didn't make, stop and say which.

Write each command with literal paths and a literal message: heredocs, `$()` and loops miss the allowed-tools match.
