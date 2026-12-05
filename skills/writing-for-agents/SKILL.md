---
name: writing-for-agents
description: Write or edit a skill, AGENTS.md or CLAUDE.md. Use whenever creating, changing or reviewing one.
---

The goal: a document the user reads once, understands, and has nothing to add or remove afterwards. Models overdo instructions, so aim well below what feels complete. `next` shows the target size and tone.

## What goes in

- **The purpose first**: what the work is for, the result the user will judge it by and, where that result can be shown, the evidence the agent hands back: something the user can look at rather than its word. A wrong or missing purpose is what gets corrected first.
- **Direction, not procedure.** The agent decides order, tools, format and depth from the task in front of it. Whatever you write gets applied on every run, including the runs it doesn't fit, so leave out fixed rounds, phases, counts, templates and skeletons. Numbered steps only when the order is truly mechanical, as in `commit`.
- **What the agent can't find by looking**: the user's decisions and preferences, the reason behind a choice, an external quirk. Be exact there: the push command in `land` earns its length. Work that must come out the same every time goes in exact commands or a script beside the skill.
- **Nothing tied to one case.** Paths, ports, hosts and project commands get discovered at run time. A global skill works in any repo and under any agent, names no repo, date or incident, and still reads right in a year.
- **The defaults stay.** Model, effort and settings are inherited from the session, and Claude Code's behaviour stays as configured.
- **Autonomy.** The skill asks the user only what the agent can't settle alone: each written question or confirmation interrupts them on every run. Subagents spend their quota, so they appear only where they clearly pay off.

## What comes out

Before showing a draft, test each sentence: would the result change without it? How a tool works, a closing "done when" that restates the goal, a reminder to keep going until the end of the session: delete the whole sentence.

Say each thing once. Call the skill that already does the job, and keep a rule in one place: a skill, CLAUDE.md or a memory. Check first whether a built-in or a maintained skill covers the need. A file beside the skill holds only what some runs need.

## Words

Plain words the user understands on first read. A metaphor or coined term has to be explained, so state the behaviour: "This is a whiteboard session" becomes "Discuss; change no files." Say what to do rather than what to avoid, and prefer a strong default ("zero comments is the norm") to a nuanced rule. Global skills are in English, whatever language they handle.

## Changing an existing document

- Improving means simplifying as much as adding. Look first at what can go.
- Keep its length and voice: a small request is a small diff.
- Fix the cause of a reported problem. The user's complaint is not the text to add, and "be relevant" changes little where changing what the agent sees or how it runs changes a lot.
- One incident is not a rule. Generalise it or leave it out.

## Skills

- `disable-model-invocation: true` unless the agent or another skill must reach it, since a description stays loaded in every session. With it set, no other skill can call this one.
- `description`: one line on what it does, plus triggers only when model-invoked.
- `$ARGUMENTS` and `argument-hint` when the user would naturally pass something, with a sensible default when empty. No subcommands or flags to memorise.
- A failing `` !`cmd` `` stops the whole skill, so make it safe outside a git repo.
- Name: short, clear, not a built-in's. Offer a few alternatives when handing off.
- Global when it applies anywhere, the repo's `.claude/skills` when tied to that repo.
- Run the commands and scripts it relies on before reporting. The hand-off is a few lines: how to launch it and what changed.

## AGENTS.md and CLAUDE.md

Loaded every turn, so a few lines: only what looking at the repo wouldn't reveal. A rule for every repo belongs in the global CLAUDE.md. Ask first whether the file is needed at all.
