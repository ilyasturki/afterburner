---
name: refactor
description: Refactor a whole codebase or one subsystem — find the changes worth making, rank them, land them one by one.
argument-hint: "[focus: paths, a subsystem or a pain point; defaults to the whole repo]"
disable-model-invocation: true
---

Make the codebase easier to change: less code, fewer layers, modules whose interface is small next to what they hide. Behaviour stays the same. The user judges the result by a smaller, plainer codebase and a suite as green as before.

Focus: $ARGUMENTS (the whole repo when empty)

- Run the suite first. A red baseline goes to the user before any change.
- Map the code and rank targets by payoff: pass-through layers and thin wrappers, logic duplicated across files, abstractions with one caller, tests pinned to internals rather than the interface. Show the ranked list and let the user pick before changing anything.
- Land each target on its own: cut inside an area without changing what it does, or replace a design with the simplest one that can be maintained. Run the suite after each and commit through `commit`.
- A feature cut, a changed persisted format or a broken public contract needs the user's yes.
- Never push; landing the branch is the user's call, through `land`.

End with the commits, the suite before and after, and what was left out and why.
