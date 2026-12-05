---
name: writing
description: Write or audit the user's composed deliverables in their name — site copy, UI microcopy, documents, step-by-step guides, professional and admin emails, GitHub PRs / issues / commits. Chat messages and social posts belong to writing-for-socials; blog posts to writing-blog.
---

# Writing (composed voice)

Sober, direct, concrete. The point in the first sentence, each point once, then stop. If a sentence could sit on anyone else's site, it has failed. No emojis. The rules every register shares are in [references/prose.md](references/prose.md): read it every time.

## Sources

Research before asking: the user's notes, documents, repos, `gh`, the web. Most of what a draft needs is already on their machine. Interview them only when the substance exists nowhere else: [references/interview.md](references/interview.md).

The voice comes from `~/.claude/voice/prompts.md`, the user's unassisted typing and speech. Text they sent with an AI's help never becomes a sample; one enters the folder only when they confirm they wrote it alone. With no `~/.claude/voice/` yet, say so, ask for a few things they wrote alone, and file them there, one file per register.

## Registers

| Element | Load or apply |
| --- | --- |
| Professional or admin email | `~/.claude/voice/pro-email.md` |
| GitHub PR, issue, commit, review | `~/.claude/voice/github-dev.md` |
| Site copy | Concrete claims a visitor can check; language follows the audience. |
| UI microcopy | Verb-first, the product's existing terms. A button says what it does; an empty state says what to do next. Copy is written in its own language, never translated from another. |
| Step-by-step guide | One short line per step, each with a screenshot of the screen it acts on, the target marked. When the screen sits behind the reader's account, take the vendor's own help-page screenshots. |
| Documents (letters, plans) | The ask early. Courteous, never pompous. |
