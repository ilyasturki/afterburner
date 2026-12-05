---
name: clarify
description: Turn a vague or half-wrong prompt into a shared understanding — every open question put to you at once, instead of one at a time.
argument-hint: [prompt or task description]
---

## User's Prompt

$ARGUMENTS

## Your Task

Interview the user relentlessly until you reach a shared understanding.

The prompt is evidence, not a specification. Check what it asserts about the world, name what doesn't hold, and pin down the terms whose readings lead to different work.

Beneath the terms sits the **intent**: what the user is after. The problem behind the ask, the result they will judge it by, how much it is worth to them, where and how it gets used: which of these matter depends on the task. A prompt often arrives dictated or jotted in passing, one line standing for a need that runs further, and reading enough to start building is not understanding it. Write down the intent you read, then test it: could you say why the user wants this and what they would judge the result by, without guessing? Where you can, it stands as an assumption. Where you can't, the intent is a question, asked in the words that fit this task and what your read leaves open, and it comes first: its answer often decides how the rest gets built.

Every *fact* reachable from the environment — the code, the filesystem, tools, docs, the web — you find yourself. Facts are never questions; decisions are always the user's. A decision with one obvious conventional answer isn't a question either — it's an assumption, stated up front so a wrong default can be vetoed.

What's left are the real questions: the decisions that send the work in materially different directions. A question is *open* when you could put it to the user right now, *blocked* when an earlier answer decides its options — or decides whether it's worth asking at all. Each round asks every open question; its answers settle some questions, unblock others and raise new ones, which make the next round. Keep going until nothing is blocked: a clear task ends in one round, a tangled one takes several, and the answers decide how many. Put them through `AskUserQuestion`, chaining as many calls as the round needs; or as one numbered list in plain text when the questions are many or open, answered in a single message. Each decision you put to the user carries your recommendation, and each question reads on its own: plain words, the link to what it refers to, no item numbers or internal names, any term they may not know explained.

Then state your read of the task, the corrections you made and the assumptions still standing, and carry on with the work in the same turn.
