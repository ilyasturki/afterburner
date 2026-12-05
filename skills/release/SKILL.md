---
name: release
description: "Release the current repo: changelog, bump, tag, push, and the published release checked. Use when the user asks to release, cut or publish a version."
argument-hint: "[patch|minor|major|X.Y.Z]"
---

## User's Prompt

$ARGUMENTS

## Context

Branch and tree:
!`git status --short --branch | head -20`

The last release:
!`git show --stat --format='%h %s' "$(git describe --tags --abbrev=0 2>/dev/null)" 2>/dev/null | head -30 || true`

Commits since:
!`{ t=$(git describe --tags --abbrev=0 2>/dev/null) && git log --no-merges --format='%h %s' "$t..HEAD" || git log --no-merges --format='%h %s'; } | head -200`

What this repo can't show by itself:
!`cat .claude/release.md 2>/dev/null || echo "(none)"`

## Your Task

The last release is the **precedent**: its commit and tag, its changelog section, the tools it ran, what its push published. Release the same way, through the same tools. Running /release asks for its commits, its tag and its push.

1. **Ready**: a clean tree on the default branch, CI green on HEAD (push and wait when HEAD is ahead), every secret the release workflow reads set.
2. **Level**: the prompt's, else deduced from the commits (semver; before 1.0 a breaking change is a minor, and 0.0.x stays on patch) and confirmed with AskUserQuestion.
3. **Notes**: the section in the changelog's house style, written for whoever reads it where it shows. Done when every commit since the precedent is in an entry or deliberately left out, and the README and docs agree with every entry. A release that changes what users see refreshes the captures with the repo's own tool; look at each one.
4. **Bump** with the precedent's tool, once the repo's full check passes on the release tree.
5. **Ship**: push what the precedent pushed and follow every run it starts to green. Done when what got published shows the section and its artifacts.

A repo missing a changelog, a bump or a release workflow gets it first: a `CHANGELOG.md` rebuilt from the tags in Keep a Changelog form (`## [X.Y.Z] - YYYY-MM-DD`; Breaking, Added, Changed, Fixed, Performance, Removed; compare links at the bottom), the ecosystem's own bump (a `just bump` recipe when there is a justfile) committing `chore(release): vX.Y.Z` with an annotated `vX.Y.Z` tag, and a workflow on `v*` tags that smoke-tests the artifact before publishing the section as the GitHub release body.
