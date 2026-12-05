# Context and sessions

[Français](context.fr.md)

## What the agent knows

| Loaded | File | What it holds |
| --- | --- | --- |
| in every session | `CLAUDE.md` | what holds in every repo, in about ten lines |
| in every session | `rules/` | one subject per file: when to ask, what counts as done |
| inside that repo | `AGENTS.md` | what is true of one repo |
| when the task touches it | `context/*.md` | one card per subject, listed in a one-line index |
| when invoked | `skills/` | procedures |

The first two rows are in every session, so they stay tiny. Everything else waits in a file until a task needs it.

- **`CLAUDE.md`** holds only what is true in every repo. Mine is [under ten lines](../setup/CLAUDE.md).
- **[`rules/`](../setup/rules)** has one file per subject, a few lines each: how to write to me, when to ask, what counts as done.
- **`AGENTS.md`**, one per repo, says what is true of that repo: its machines, its commands, its conventions.
- **Context cards** are one file per subject of my work or life, listed in an index with one line each. The agent sees the index and opens a card only when the task touches it:

  ```
  - [company](context/company.md): legal identity, invoicing, where the company's documents live
  - [mail](context/mail.md): accounts and calendars, the traps of each tool
  - [contacts](context/contacts.md): who is who, the tone for each circle
  ```

- **Skills** are procedures, loaded when invoked.

Three rules keep it from rotting:

1. **A card holds only what stays true when the state changes**: identities, locations, conventions, the traps of a tool. A status, a version or a figure of the moment lives with its owner (the project's note, the repo's docs, the config) and the card keeps only the link.
2. **Nothing is remembered behind my back.** Automatic memory is off (`autoMemoryEnabled: false`). A lasting fact learned in a session goes into the card that covers it, and the agent proposes the addition instead of keeping it to itself.
3. **No dates in the files.** No "updated on", no "new": a file is edited as if it had always said that.

## Sessions

- **The status line** shows how full the context is, whether the prompt cache is still warm and how much of the usage windows is spent: [`setup/statusline`](../setup/statusline).
- **A worktree per task** when several things move at once: `claude --worktree`, starting from the current commit (`worktree.baseRef: "head"`), then `/land` brings the branch back onto the base.
- **Many tasks at once** go through `/dispatch`: one interview, one session per brief, one landing queue.
- **Away from the keyboard**, `/afk` carries the task to its end and logs every decision it took.
- **Sessions are never deleted** (`cleanupPeriodDays: 36500`). [`/retro`](../setup/skills/retro) reads them back and turns what kept going wrong into changes to the setup.
- **Resuming and forking**: `claude --resume`, and `claude --fork-session --resume` to branch off an old session without touching it.

The shell abbreviations I launch everything with:

| Abbreviation | Runs |
| --- | --- |
| `cc` | `claude` |
| `ccc` | `claude --continue` |
| `ccr` | `claude --resume` |
| `ccrf` | `claude --fork-session --resume` |
| `ccw` | `claude --worktree` |
| `cch`, `ccx`, `ccm` | `claude --effort high`, `xhigh`, `max` |
| `ccs`, `ccf` | `claude --model sonnet`, `fable` |
