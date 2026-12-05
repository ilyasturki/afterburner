---
name: land
description: Rebase the worktree's branch onto the base branch and fast-forward the base to it. Use when the user asks to land, merge or ship a worktree branch.
argument-hint: "[optional: base branch — defaults to main, else master]"
allowed-tools: Bash(git:*), Read, Edit, ExitWorktree
---

## User's Prompt

$ARGUMENTS

## Context

- Current branch: !`git branch --show-current`
- Working tree: !`git status --short`
- Base candidates: !`git branch --list main master`

## Steps

Run every step yourself; report once, at the end. Leave the worktree and its branch in place. **Not landed** = halt there, report (step 4).

1. **Preflight.** `FEATURE` = current branch, `BASE` = `$ARGUMENTS` else `main` else `master`. The repository has a **main checkout** when `git rev-parse --path-format=absolute --git-common-dir` ends in `/.git`. Not landed if: detached HEAD, `FEATURE` == `BASE`, dirty tree, `BASE` doesn't exist, or a main checkout with `git config --bool core.bare` = `true` (next: `git config core.bare false`).

2. **Rebase.** `git rebase <BASE>`. Conflicts → resolve only hunks whose combined result is unambiguous (`git diff`, `git log --merge`), `git add`, `git rebase --continue`. An ambiguous hunk, or one whose resolution would drop either side's work: capture the competing hunks, `git rebase --abort`, not landed. Never `git rebase --skip` — it drops a commit.

3. **Fast-forward `BASE`.** Run exactly, dropping `-c core.bare=false` when there is no main checkout:

   ```
   git push --receive-pack='git -c core.bare=false -c receive.denyCurrentBranch=updateInstead receive-pack' . <FEATURE>:<BASE>
   ```

   A local push to `.` works from inside the worktree and also refreshes `BASE`'s checkout. receive-pack reads `core.bare` once, as the push starts: a `true` there (another worktree's tests flipping it) moves `BASE` and silently skips the main checkout, and `core.bare=false` pins it. If git rejects it (`BASE` moved, or its worktree is dirty): not landed, with what git printed — never force.

   If the session refuses the command before git runs it (worktree isolation, not git), leave the worktree with `ExitWorktree` `keep`, then in `BASE`'s checkout, once `git status` shows it clean and on `BASE`, run `git merge --ff-only <FEATURE>`.

   Completion: `git rev-parse <BASE>` == `git rev-parse <FEATURE>`.

4. **Report.** The verdict is the first line, nothing before it.

   Landed: `**LANDED** — <FEATURE> → <BASE>`, then N commits, `<old-tip>`→`<new-tip>`; conflicts resolved, if any.

   Not landed: `**NOT LANDED** — <reason>`, then:
   - `<BASE>` unchanged at `<tip>`; `<FEATURE>` holds N unlanded commits at `<tip>` (rebased or untouched), as applies
   - the evidence: competing hunks, or what git printed
   - next: the one action that unblocks it (re-run `/land`; for a conflict, how the hunks should be resolved)
