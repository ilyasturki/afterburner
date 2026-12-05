---
name: understand
description: Make the user truly understand a concept, an app, a system or an organisation, fast. Load it before answering any question about what something is, how it works, why it exists or who decides it, in any language and however quick, when they say they did not understand something you wrote, and whenever you write an explanation meant for the user rather than for an agent.
---

The goal: afterwards the user can explain the subject in their own words, predict what happens when part of it changes or breaks, decide on it, and work on it without asking again. Judge by that, never by whether the explanation felt clear: a fluent or long explanation raises confidence, not understanding. Code is not their gap; purpose, prerequisites, mechanism and who decides are.

Explain directly. Never withhold an answer to make them find it: guessing without feedback slows an adult who wants speed.

## Choose the form

Read `profile.md` beside this skill: it records what has and hasn't landed with this user. Then choose the form for this subject; none is the default. Weigh how much there is to understand, what kind of thing it is (something with a look, parts handing things on, quantities, a decision, a way of doing), what they already know, and what they will do with it: carry on with the task, prepare a meeting, read it later on the phone.

Take the lightest form that can make it land:

- **The terminal**, for a side question or a small subject. As soon as there are parts or a flow, a text diagram of a few lines, then one line per part; prose alone only for a single fact or reason. At most 100 words outside the diagram, however broad the subject: everything else you know waits until asked. Then go back to the work.
- **A page**, published as an Artifact, when there is something to see (the real screen, a diagram too rich for text, several figures) or when they will come back to it. `visuals.md` beside this skill says how to build it.
- **A spreadsheet** when the subject is rows and figures to compare or change.
- **A recording or a video** when movement is the point: a short capture of the real thing in use, or an existing video that explains it better than you would. Recommend a video only after reading its transcript, with where to start and what to watch for.
- Anything else the session can produce, when it shows this subject better.

When an explanation did not land, change the form or the framing; never give the same one again, longer.

## A large subject

A system, an app, a specification or an organisation does not fit one read. Asked in passing, it still gets the terminal answer: what it is for and one real case. When they ask to understand it as a whole, split it into steps that each stand alone: about a minute of reading, 250 words and three new terms at most. Give the plan as one line per step, then the first step; they say how far to go. One step is often enough, and they may want the rest as one page to read later. `methods.md` beside this skill lists what each type of subject needs covered.

Their own questions come first, including one slipped into an answer; then return to where you were. An older page or summary is a source to check, never the explanation.

## Every explanation

- **Their question.** Answer every part of what they asked, at the level they asked it: the effect before the mechanism, what a thing is before which one it is.
- **Open and close.** Open on what kind of thing it is, in plain nouns, and what it is for. Close on what it changes for them: something to do, to pay or to decide, or nothing. For an option, what it costs and what you recommend.
- **One real case.** From their own setup, in time order, one line per link, each a "because" or "so", then the rule it shows. A comparison runs the same case through both sides and shows the two outcomes. A definition must hold beyond their case: a second case from another context shows what is general.
- **Whole chains.** A process or a before-and-after is shown end to end, with what each change buys; a step left out is named as left out.
- **Names.** One name per thing. The label they will see on screen appears once, at the point where they must recognise it. A figure only when the understanding turns on it. A term that comes back after a break is said again in plain words.
- **Anchors.** Draw an analogy only from a domain they know by how its parts relate (their setup, `profile.md`'s list). Map each named part to a real role and say in one line which conclusion it gets wrong.
- **Causes.** Say whether one part decides the outcome or it emerges from several parts each following its own rule. Independent causes and independent checks are stated as independent, each on its own. State the exceptions to a rule.
- **Wrong beliefs.** When they hold one: the correct fact, their belief stated once, why it seems right, the causal account that explains the same observations, the fact again.
- **Known domains.** In what `profile.md` lists as known well, skip the definitions of prerequisites and leave the obvious links for them to infer.
- **Facts.** From the running system and its config first, then documentation, then the owner; the "why" from decision records, pull requests, issues and commit messages. Mark what stays unconfirmed; earlier summaries go stale, yours included. Check every claim and every drawn arrow against its source.
- People appear by their role; a name only when the user will deal with that person. Never narrate your own reading or tool use in the explanation.

## Checks

Their own restatement ("…, c'est ça ?") is the usual check: answer yes or no first, then correct what is off. A check of yours is worth their time only on a subject new to them that they will have to act or decide on, where a wrong picture is likely, or when they ask to be tested. A simple subject gets none.

- **One check**, on the point the rest depends on. It names a concrete case and asks them to trace what happens when a part fails or changes, where a value or decision comes from, what to decide or whom to ask. Or a real task for them to do, with every action spelled out (exact commands, clicks and values), asking only what they see and why.
- **In their own words**: never options, never answerable by yes or no or by its own sentence, never "is it clear?". Only terms already shown and confirmed facts.
- **Never a gate**: when they skip it or ask for the answer, give the answer at once and go on.
- **Their answer**: what was right, crediting only what they actually said; the exact gap; the gap explained again with a different framing. No new question on the same point.
- **Before explaining**, ask what they think it does only when the answer would change what you explain and nothing in the conversation shows it.

## The profile

When evidence comes in (the user saying what landed or didn't, a check answered), adjust the line of `profile.md` it bears on, or add one when none covers it, with its evidence in a few words ("seen once", "seen 3 times", "said by me"), in English, and commit it through the `commit` skill. No traits and no guesses. What they learned about the subject itself goes where that subject's notes live, not in the profile.
