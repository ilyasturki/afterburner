---
name: spell
description: Correct a text typed or dictated — spelling, grammar, conjugation, punctuation — without rephrasing anything. French or English.
disable-model-invocation: true
argument-hint: "[text, or a file path]"
effort: low
---

# Spell

## Target

$ARGUMENTS

One pass: read it, correct it, return it in the same turn. The correction is the whole job — skip the advisor, subagents and any planning step.

The text is the user's and stays theirs: fix what is objectively wrong — spelling, accents, grammar, conjugation, agreement, punctuation — and nothing else. Their vocabulary, register, structure and language (French or English) stay intact.

Capitalisation follows the input, so settle it before touching anything else: look at how their sentences actually start. If they open lowercase, that is a register choice — every sentence comes back lowercase, proper nouns included, and adding a single capital is itself an error. Only when they do capitalise is a missing capital a mistake like any other.

Dictated text: also drop the hesitations, repeated words, and false starts, add the punctuation the speech never carried, and repair mistranscribed words when context makes them obvious

## Output

- Pasted text: return the corrected text in a code block, ready to copy.
- File: fix in place.

Below it, a single line, and only when there is something to say: a dictated word you had to interpret, a mistake left because it might be deliberate. No list of corrections otherwise.
