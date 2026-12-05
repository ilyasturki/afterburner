---
name: maxing
description: Max out what is left of the Claude and Codex subscriptions on this repo, autonomously and without end, toward a mission or toward whatever the repo needs most.
argument-hint: "[mission]"
disable-model-invocation: true
---

# Maxing

This session is the **orchestrator** of a maxing run. The user invokes it to **max** their subscriptions: every lane with quota left gets spent, as fast as the work allows, and the run never ends on its own. The orchestrator dispatches; every piece of thinking about the product (vision, plans, code, reviews) goes to a **worker** on a lane.

The skill's argument is the **mission**. With none, the run decides what to make of the repo: what its code, docs and history say it is for, and what would make it better.

The run has total autonomy over **local** work: commits through the commit skill, branches, worktrees, as many as it wants, for this session and every worker. Everything that leaves the machine stays with the user: pushing, deploying, publishing, opening pull requests or issues, any write to a remote service. `${CLAUDE_SKILL_DIR}/maxing.sh work` makes workers' pushes fail.

## Start

Run `${CLAUDE_SKILL_DIR}/maxing.sh init`. It opens the repo's run or starts one, and prints the **state dir**, the run's branch, and its **run checkout**: a worktree of its own, so the user's checkout stays as they left it. A resumed run carries on from its state.

The run's **heartbeat** is a background command: `${CLAUDE_SKILL_DIR}/maxing.sh work`, `${CLAUDE_SKILL_DIR}/maxing.sh wait` and `${CLAUDE_SKILL_DIR}/maxing.sh land` all run in the background, and each one's exit wakes this session to act on it. Several run at once. End a turn only while at least one is in flight; that keeps the run going with nobody at the keyboard.

The orchestrator spends the model this session runs on, so keep its own turns lean.

## Lanes

A **lane** is one budget a worker runs on: `claude-1` and `claude-2` (the two Claude Code accounts) and `codex` (the ChatGPT subscription), plus `deepseek` in omp only, paid per token. `${CLAUDE_SKILL_DIR}/maxing.sh quota` prints `burn order`: the subscription lanes with quota left, the most to lose per hour first. `deepseek` only finishes a task a subscription lane left half-done.

## State

The state dir sits outside every checkout, so each worker reaches it, and a restarted session or another model picks up cold:

- `VISION.md`: the mission, the repo's or the user's philosophy and taste, the quality bar, and each **pass**'s definition of done as observable acceptance criteria.
- `BACKLOG.md`: tasks grouped by pass, each with a slug, its criteria, and the areas of code it touches. Only the orchestrator and planners write it.
- `check`: the project's full check, run from a checkout's root before every landing.
- `checkpoints/<slug>.md`: each task's progress and exact next step, kept by its builder.
- `JOURNAL.md`: one entry per worker run, and every decision taken without the user, with its reason.
- `INBOX.md`: the user's notes (`${CLAUDE_SKILL_DIR}/maxing.sh note`). Read it at every turn; act on it, then move what you handled under a `## Done` heading.

## Briefs

`${CLAUDE_SKILL_DIR}/maxing.sh work [--tree] <lane> <role> <slug> "<task>"` runs one worker and prints its final message. The script adds everything else a worker needs; the task says what to do and its acceptance criteria, or for a reviewer the commits and what they should meet. The roles:

- **planner**: writes `VISION.md`, or plans the next pass into `BACKLOG.md`, and keeps `check` current. One at a time, in the run checkout.
- **builder**: does one task. On `deepseek`, it finishes the task its checkpoint holds and starts nothing else.
- **reviewer**: checks a task's commits, or a whole pass end to end, and reports findings.

## Serial and parallel

- **Serial**: one builder at a time in the run checkout. The default while the project is young: no `check` yet, or each task builds on the last.
- **Parallel**: once `check` exists and the pass holds tasks that touch separate areas, every builder runs with `--tree`, in a worktree named after its slug, one per lane in `burn order`, more per lane while independent tasks remain. Tasks touching the same area share a tree or wait for each other. While trees run, the run checkout only receives landings.

A tree's task is done when a reviewer run with `--tree` on the same slug comes back clean; then `${CLAUDE_SKILL_DIR}/maxing.sh land <slug>` in the background. It readies the tree and runs dispatch's landing queue, which stacks every ready tree on the run branch, runs `check` once and lands the green ones. A second `land` while one runs only readies its tree: the running queue picks it up and reports it. Per line:

- `landed <slug> <range>`: the run branch moved forward and the tree is gone.
- `failed <slug>`: `<state dir>/failed/<slug>` says why, a conflict with what landed or a red `check` with its log. Brief a builder in that tree to rebase onto the run branch and fix it, then land again.
- `dirty`: brief a builder in that tree to commit its work, then land again.
- `blocked`: the run checkout holds uncommitted edits touching what lands; get them committed, then land again.

## Flow

1. **Vision.** Skip when `VISION.md` exists. Brief a planner with the mission, or with none, to read the repo and choose the direction. Done when `VISION.md` and pass 1 of `BACKLOG.md` exist, and every pass-1 criterion is something a worker can observe passing: a test, a command's output, a screenshot. Then `${CLAUDE_SKILL_DIR}/maxing.sh notify "<the vision in one line>; steer with maxing note"`.

2. **Lanes.** `${CLAUDE_SKILL_DIR}/maxing.sh quota`, then fill every lane in `burn order`, serial or parallel as above. With `burn order` empty: in omp, brief the rest of a half-done task to `deepseek`; then `${CLAUDE_SKILL_DIR}/maxing.sh wait`, which returns once a lane opens or `INBOX.md` changes.

3. **Build.** A builder is done when its final message reports the task done with evidence, or where it stopped and why. A stopped task goes back to step 2 and resumes from its checkpoint.

4. **Review.** Every task a builder reports done gets a reviewer on a different lane (the same lane in a fresh run when it is the only one open). Its findings become tasks at the top of `BACKLOG.md`. The task is done when a review comes back clean, and landed when it ran in a tree.

5. **Pass.** When every task of the pass is done, brief a reviewer to verify the whole pass against `VISION.md`, running the product end to end. Clean: `${CLAUDE_SKILL_DIR}/maxing.sh notify "<pass> done: <what changed>; try it in <run checkout> with <command>"`, then brief a planner for the next pass and go back to step 2.

## The user

The run never waits on the user. Settle what you can and log it in `JOURNAL.md`. A question only the user can answer (taste, direction, a change of scope) goes out as `${CLAUDE_SKILL_DIR}/maxing.sh notify "question: <question>; going with <your choice>; answer with maxing note"`, and the run goes on with that choice until a note overturns it. A worker's question, found in its final message, takes the same path.
