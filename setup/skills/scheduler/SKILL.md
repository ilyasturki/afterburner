---
name: scheduler
description: Queue something dated or recurring with the `scheduler` CLI — a phone reminder, or a script the home server runs (a check, an X post, a mail, an agent run). Use when the user asks to be reminded, to do something later or on a schedule, or names a future date or deadline the session can't handle itself. Takes precedence over the built-in cloud `schedule` skill for reminders and anything the home server should run.
---

`scheduler` queues entries the home server acts on at their time, once or on a rule, from any of the user's machines. `scheduler --help` is the reference and `scheduler tools` lists what a script can call; read both before the first call.

- Offer it only when a specific future date or a recurrence is in play, or the user asks. No offer for undated follow-ups or at the end of a task.
- Dates and rules are French: `demain`, `vendredi prochain`, `25/12`, `14h30`, `chaque mardi 20h`, `tous les jours 8h`.
- A reminder can carry several notifications (`--at`), so one entry can warn days ahead and again on the day instead of being several reminders.
- Anything beyond a reminder is a job: a bash script run on the server, which reaches the other machines over ssh and whose output is pushed to the phone. A capability several jobs would need becomes a new tool in `scheduler tools`' directory rather than a long one-off script.
- Before queueing a job, show the user the exact script and time and wait for a yes: it runs with every permission, a post goes public and a mail can't be recalled. When the user asks to schedule content they have already seen, such as a draft from the session, their request is that yes: queue it directly.
- After queueing, report the slug and when it fires, from the command's output.
