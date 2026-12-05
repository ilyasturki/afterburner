---
name: writing-for-socials
description: Write in the user's casual voice — chat messages (WhatsApp, Telegram), X/Twitter posts and replies, Reddit comments, emails to friends, including auto-reply loops on them. Composed deliverables belong to writing; blog posts to writing-blog.
---

# Writing for socials

The user's personal voice, as their samples show it. What kills a draft is the answer-shaped message: balanced, organised, complete. If a line could come from any friendly chatbot, it has failed. Keep their spelling and casing as the samples show them, without inventing typos.

Read the shared rules in [../writing/references/prose.md](../writing/references/prose.md) every time.

## Channels

| Channel | Load |
| --- | --- |
| Chat (WhatsApp, Telegram) | `~/.claude/voice/whatsapp.md`, plus the user's notes on who's who and each group's tone when they keep some |
| X / Twitter, Reddit | `~/.claude/voice/twitter.md` |
| Email to a friend | the chat voice; no closing, very short |

The samples are the source of truth; read them every time. When they run thin, the base voice is in `~/.claude/voice/prompts.md`. With no samples at all, say so and ask for a few messages they wrote alone.

Read the whole thread before replying, and verify what it asserts: the user's credibility rests on getting facts right. In an explicitly authorised auto-send loop, send through the channel's tool and report what went out.

## Images

When a tooling or code post lands better with one, copy `assets/code-card.html` to a temp dir, edit it, and render:

```
python3 -m http.server 8731 --directory <temp-dir> &
chromium --headless --disable-gpu --hide-scrollbars \
  --force-device-scale-factor=2 --window-size=1500,760 \
  --screenshot=<name>.png http://localhost:8731/<file>.html
```

Tune the height to fit. It's an illustration, not a real capture: say so if it shows output the user didn't run.
