# Methods by subject

What a large subject of each type needs covered, in this order; each numbered move is about one step. A subject of several types takes its other sections as later steps. The checks listed are candidates for when a check is worth it.

## A system or infrastructure

1. What it does and for whom, through one real use; where its edge is, what sits inside and outside; who owns and runs it.
2. One real request or job traced in time order. At each hop: which part acts, what it needs to do its part, what it hands on.
3. The same case failing: for each dependency on the path, what the part does when that dependency errors or is unreachable, and what the user sees.
4. One change: a setting or a part changes, which other part notices it, and when.
5. Why it is built this way, by the design-choice section.

- Draw: a context map of people and systems with arrows labelled by what flows and no technology names; a sequence diagram of the traced case.
- Leave out: parts off the traced path, inventories, technology names on the map.
- Facts: the config and infrastructure code, the running system, decision records, the owner.
- Checks: a part is down, what does the user see and what still works; a setting changes, which part notices and when; a request fails with a given symptom, which hop to inspect first and why.

## A codebase

1. What the app does for its user, seen running; its entry points; the domain words that appear as names in the code; who owns which part.
2. In a domain they know, top-down: the purpose, the structure it implies, then that structure confirmed in the code. In a domain new to them, one feature's control flow first.
3. One feature traced from its entry point to the stored data and back. Then, for that feature: what calls it, where its values come from, what else reads or writes its data.
4. The reason for anything surprising, from pull requests, issues and commits, otherwise marked unconfirmed.

- Draw: the module map limited to the traced path; the feature's call sequence.
- Leave out: line-by-line reading, modules off the path, web-framework internals.
- Facts: the code, its tests as the executable spec, git history and review threads, the owners file, running or debugging it.
- Checks: where they would add a given feature; what else behaves differently when a given function changes; where a given value comes from; who would review a change in a given place.

## A security, access or network flow

1. What it protects against, and for whom.
2. The roles, before any step, each mapped onto the real part in their case.
3. One real login or request as numbered steps. At each step: who sends what to whom, the credential or token carried, who issued it, who checks it, and whether it proves identity or permission.
4. Every independent gate, meaning each place that can refuse, as a column of a grid whose rows are real cases. Each cell says allowed or refused, by which gate, and what the user sees. This grid is a step of its own.
5. For a network path: outward from the user's own machine, hop by hop through name resolution, connection, any proxy, NAT or tunnel, to the server. At each hop, what it changes and the command that shows it.

- Draw: the sequence with trust boundaries dashed and each credential in its issuer's colour; the gates in series on one path.
- Leave out: grant types and variants not in use, cryptography internals, inventories of token fields.
- Facts: the identity provider's admin pages, the app's own access settings or code, a real decoded token, the browser's network tab, `dig` and `curl -v`.
- Checks: a person passes one gate but not another, what happens, which gate refuses, what they see; a token is stolen, what the thief can do and until when; to let a given person in, which setting changes and who owns it; without a given step, which attack works.

## An organisation or process

1. The decisions that matter to the user. For each: who decides, who must agree, who only gives input, who carries it out.
2. The units and what each owns, the split between systems read against the split between teams.
3. One real piece of work traced through the units: who receives it, who approves, who executes, where it waits.
4. Every boundary between units: what crosses it, by which mechanism, and what does not cross.
5. Why it is this way: the forces behind it, the decision, whether it still holds; from people and documents, otherwise unconfirmed.

- Draw: the units side by side with what each holds, arrows labelled by their crossing mechanism and a crossed-out arrow where nothing crosses; a swimlane of the traced work; a table of decisions against roles.
- Leave out: the full org chart, people the user will not deal with.
- Facts: whom the tools actually let approve, merge or grant; past decisions in tickets and mail; the owner.
- Checks: to get a given thing done, whom they ask and who can say no; a fix lands in one unit, whether the other gets it, how, and who does it; a unit disappears, what stops working.

## An abstract concept or category

1. One sentence defining it by what it does.
2. Two cases from different contexts, one from their setup, stripped of details that do not matter to the concept and told in the same structure.
3. What the two share, stated as the rule.
4. A near miss: a case that looks like it but lacks the deciding attribute, and why it is not one.

- Draw: the two cases in the same layout side by side, the shared structure highlighted.
- Checks: a new case or a near miss, whether it is one and why.

## Two close concepts

1. The single dimension on which they differ.
2. What they share, aligned element by element.
3. One situation run through both, differing only on that dimension, with the two outcomes.
4. The rule as a decision: which conditions make it the one, which make it the other.

When the rest of the subject depends on the distinction, it is a step of its own.

- Draw: the same layout twice, the differing element highlighted, each outcome under its side.
- Checks: a new situation, which of the two applies and why.

## A tool, an app or a procedure

1. What it is for and what it looks like: a real screenshot with the parts they will touch labelled.
2. The minimal model of what happens behind the screen, only what is needed to work out the steps.
3. One real task, its steps grouped under what each group achieves.
4. The most likely error: how it shows, how to recover.

- Draw: the annotated screenshot; the model behind it as a small diagram.
- Facts: the live app through the browser, the vendor's documentation.
- Checks: a different real task for them to do, every action spelled out, asking what they see and why.

## A relation between quantities

1. The relation in words, with its direction and shape.
2. Two or three numeric cases that vary one input with the others fixed.
3. One prediction from them before the next case, answered at once.
4. A widget to vary the input and watch the output, labelled in the same words.
5. The formula last, each symbol mapped to its word.

- Checks: an extreme or boundary value, what happens there.

## A design choice or a history

1. The problem or constraint, as a concrete failure they would recognise.
2. The obvious alternative and how it fails on that same case.
3. The choice and how it avoids the failure.
4. What it costs.

For "why is it like this today", a short causal story: the state before, the problem that forced a change, the decision and who made it under which constraint, the consequence that lasts, why it has not changed since. Only events on the chain to the present.

- Draw: the alternative and the choice side by side on the failing case.
- Facts: decision records, pull requests, issues, commit messages, the people who decided; otherwise unconfirmed.
- Checks: if the constraint changed, whether the choice would still hold; without a given event, what would differ today.
