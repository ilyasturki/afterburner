# afterburner

English · [Français](README.fr.md)

How I work with Claude Code: my skills, my rules, my settings and the extensions I wrote, exported from the config I use every day.

```
claude plugin install afterburner --marketplace ilyasturki/afterburner
```

## Ask before building

![A Claude Code session where /clarify reads the code, then asks one question with its recommendation first](assets/clarify.png)

I type one vague line. `/clarify` reads the code first, so no question is about a fact, then asks me every decision in one round, its recommendation first.

## One commit per concern

![A Claude Code session where /commit turns three mixed changes into three commits](assets/commit.gif)

`/commit` splits whatever sits in the working tree into commits that each do one thing. Here a fix, a feature and a README went in together and came out as three.

## A backlog in parallel

<img src="assets/dispatch.svg" alt="A dispatch run: three jotted tasks, one question, three sessions in parallel, their commits landed on main, then shipped and checked" width="560">

`/dispatch` takes a pile of tasks, interviews me once, runs one session per brief in its own worktree, lands the branches through one queue and ships. It needs [trash-cli](https://github.com/andreafrancia/trash-cli).

## What the agent knows

| Loaded | File | What it holds |
| --- | --- | --- |
| in every session | `CLAUDE.md` | what holds in every repo, in about ten lines |
| in every session | `rules/` | one subject per file: when to ask, what counts as done |
| inside that repo | `AGENTS.md` | what is true of one repo |
| when the task touches it | `context/*.md` | one card per subject, listed in a one-line index |
| when invoked | `skills/` | procedures |

Automatic memory is off. A fact worth keeping goes into the file that covers its subject, where I can read and correct it. [How I manage context and sessions](docs/context.md).

## All the skills

Installed as a plugin, each is called `/afterburner:<name>`. The dots say what a run costs in tokens: ●○○ little more than a normal exchange, ●●○ it reads a lot of code or runs the test suite, ●●● it starts several agents or whole sessions.

| Skill | What it does, and why I keep it | Tokens |
| --- | --- | --- |
| `/clarify` | Reads the code, then asks me every decision in one round, its recommendation first. The agent stops building on a guess, and I answer once instead of correcting three times. | ●●○ |
| `/dispatch` | Runs a pile of tasks as parallel sessions: one interview, one worktree per task, one landing queue, then shipped. A backlog moves while I do something else. | ●●● |
| `/refactor` | Maps a codebase, ranks the changes worth making, lets me pick, then lands them one by one with the suite run after each. It finds the layers and duplicates nobody thinks to ask about. | ●●● |
| `/testing` | Tests that drive the real screen, API and server, each seen failing before it counts, with a report I can open. I don't read the code, so this is how I trust it. | ●●○ |
| `/interface` | Designs and reviews a UI: subtraction first, variants rendered before any code, checked on the real screen. I choose from pictures, not from descriptions. | ●●○ |
| `/bump-deps` | Upgrades dependencies: the safe ones in bulk, the breaking ones one set at a time, then the real build checked, not only the tests. npm, Go, Cargo and Nix flakes. | ●●○ |
| `/commit` | Splits the working tree into commits that each do one thing, in the repo's own message convention. Every commit goes through it, so the history stays readable without me writing a message. | ●○○ |
| `/land` | Rebases a worktree's branch onto the base and fast-forwards the base to it. It ends every `claude --worktree` session without a merge commit. | ●○○ |
| `/release` | Changelog, version bump, tag, push, then the published release checked. One word instead of a checklist. | ●●○ |
| `/understand` | Explains a concept, an app or a system until I can explain it back, and notes what lands with me and what doesn't. It loads itself whenever I ask how something works. | ●●○ |
| `/writing` | Emails, site copy, documents and pull requests in your voice. The voice comes from samples you wrote alone, never from text an AI helped with, and every draft gets a pass that strips the AI tells. You bring your own samples: mine are not in this repo. | ●●○ |
| `/writing-blog` | A blog post built by interviewing you first, so every sentence traces to something you said, then its twin in a second language. | ●●○ |
| `/writing-for-socials` | The casual voice, from the same kind of samples: chat messages, X posts, Reddit comments. It reads the whole thread and checks what it asserts before replying. | ●○○ |
| `/writing-for-agents` | Writes and edits skills, `AGENTS.md` and `CLAUDE.md`: the purpose first, direction instead of procedure, well under what feels complete. It is why the skills here are short. | ●○○ |

Small tools:

| Skill | What it does | Tokens |
| --- | --- | --- |
| `/afk` | Tells the session I am away: it carries the task to the end, takes its own recommendation at each decision, logs it and ends on a recap. | ●○○ |
| `/next` | Where we stand in one line, the single next move in another. It advises and changes nothing. | ●○○ |
| `/spell` | Fixes the spelling and grammar of a typed or dictated text without rephrasing it. French or English. | ●○○ |
| `/imagegen` | Hands a brief to the [codex](https://github.com/openai/codex) CLI when the deliverable is a bitmap. The image is generated on the OpenAI side. | ●○○ |

## Extensions

Each installs on its own: `claude plugin install <name> --marketplace ilyasturki/afterburner`.

| Extension | What it does |
| --- | --- |
| [`souffleur`](plugins/souffleur) | a prompter for live calls: it listens to both sides and hands Claude the transcript when I ask what to say |
| [`whatsapp`](plugins/whatsapp) | read and send WhatsApp messages; the bridge to WhatsApp starts only when a session needs it. It wraps [whatsapp-mcp](https://github.com/verygoodplugins/whatsapp-mcp), which you build yourself |
| [`copy-session-id`](plugins/copy-session-id) | adds `/copy-session-id`, which copies the session's ID to the clipboard |

## Take my config

[`setup/`](setup) is what my `~/.claude` holds. Nothing in it installs itself: you copy what you want. The hooks and the status line need `jq`.

1. Install the skills with the command at the top of this page.
2. Copy the files. They replace any of the same name:

   ```
   git clone https://github.com/ilyasturki/afterburner && cd afterburner/setup
   cp CLAUDE.md statusline ~/.claude/
   cp -r rules hooks ~/.claude/
   ```

3. Open [`settings.json`](setup/settings.json) beside yours and take lines from it instead of replacing your file: it carries my model, my permissions and auto mode. The lines the copied files need are `statusLine` and `hooks`.

What you get:

| File | What it does |
| --- | --- |
| [`CLAUDE.md`](setup/CLAUDE.md) | the two rules I want in every repo |
| [`rules/`](setup/rules) | how to write to me, when to ask, what counts as done, how to commit |
| [`statusline`](setup/statusline) | context used, prompt cache still warm or not, usage windows spent |
| [`hooks/`](setup/hooks) | one refuses a `git commit` that did not go through `/commit`; the other refuses a `pkill -f` that would kill its own shell |
| [`keybindings.json`](setup/keybindings.json) | my shortcuts, to pick from: two of them call the extensions above |
| [`settings.json`](setup/settings.json) | automatic memory off, sessions never deleted, worktrees started from the current commit: [why](docs/context.md) |

Three skills that only make sense on my machines are there to read: [`maxing`](setup/skills/maxing), [`retro`](setup/skills/retro), [`scheduler`](setup/skills/scheduler).

## Credits

I also use [`grilling`](https://github.com/mattpocock/skills) by Matt Pocock, [`humanizer`](https://github.com/blader/humanizer) by blader and [`humaniseur-fr`](https://github.com/samber/cc-skills) by samber, unchanged: install them from their authors. `writing-for-agents` shares its name with one of Matt Pocock's skills; the text is mine.

MIT
