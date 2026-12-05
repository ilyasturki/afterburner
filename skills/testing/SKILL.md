---
name: testing
description: Prove a change to an app's behaviour works and keeps working, front-end or back-end, with tests that drive the real screen, API and server rather than mocked units, and show the user that proof. Use before implementing a feature or fix the repo's suite should keep checked, and whenever setting up, writing, changing or auditing tests.
argument-hint: "[feature, path, or 'audit'; defaults to the current work]"
---

# Testing

Target: $ARGUMENTS (empty means the behaviour the current work changes).

The user reads neither the code nor the tests: a test is how they trust agent work, on the screen as on the server, which has no screen to look at. A test is judged by two things: it fails when its behaviour breaks, and it leaves the user something to look at.

**Scope.** Called on its own, the skill covers the behaviour being changed, nothing more. Setting up a whole suite or auditing a repo happens when the user asks; otherwise offer it in one line.

**Where a test goes.** One test per behaviour, at the highest seam that reaches it: the browser for what only the screen shows; HTTP against the running server for everything the server decides (sign-in, permissions, one user never reaching another's data, validation, conflicts, errors). The server runs as shipped, on a fresh database in a temp dir and a free port, never one already running. Data is planted per test, and goes through the sign-in form only in the test about signing in. Fake only what lies outside the app. Extend the repo's own suite and harness, its way of finding browsers included; a repo with none gets Playwright (screen and API in one tool) for a web app, the language's own runner against the started binary otherwise. On NixOS the browsers Playwright downloads don't run: a new browser suite passes a nixpkgs `chromium` as `launchOptions.executablePath` (API-only specs need no browser).

**Unit tests** only for isolated logic with more input cases than the API can reach: parsers, money and date math, algorithms, state machines. Existing ones stay.

**What a test asserts.** An outcome someone could observe: a status, a field, a stored row, what the screen says. Write the refusals as well as the success: another user's record, bad input answered 4xx and never 5xx, the boundary value, the second write in a conflict, the record gone after deletion. On the screen, find things the way a person does (role and visible name, never a CSS class), drive a whole journey rather than one widget, cover the states a person meets (empty, error, offline, a long list) on the phone and desktop viewports the app targets, and check after an action that the server holds what the screen claims. Copy and layout stay free; a screenshot comparison only where the look itself is the behaviour, and its reference image is updated only once the user has seen the new one.

**Proof a test bites.** See every new or changed test red: break the code it covers (flip the comparison, drop the filter, revert the fix), watch it fail for the right reason, restore. Where a hole is costly (auth, permissions, money, sync, deletion), also break that code in the other ways a mistake would, against the outer suite. A mutation tool (cargo-mutants, mutmut, Stryker in a scratch clone, gremlins) runs only where it drives that outer suite or on the pure logic above, and is never added to the repo. A surviving break is a hole only if the outer suite misses it too; its test goes at the highest seam, not into a new unit test.

**Integrity.** A feature's scenarios are written from the user's words before the code, and the implementation doesn't edit them. Never delete, skip or weaken a test, or update a snapshot, to get green: a test that looks wrong is reported and the work stops there. No sleeps (wait on what is observable), a controlled clock, unique data per test; a new test passes three runs in a row.

**Audit**, when asked. Map what exists and what CI runs, then list in the user's words: behaviours the server decides with no test through it, tests that cannot fail (the unit under test mocked, no real assertion), flaky patterns, suites CI never runs. Add the missing tests and wire CI; rewrite or delete an existing test only on the user's yes.

**What the user gets.** The suite's report from a run with traces on, passing tests included, served over HTTP on a free port where the user's browser reaches it, and opened there. For the back-end, each scenario's trace shows every request and response under Network; for the front-end, a screenshot of each step. Add a few lines per scenario in the user's words: what it proves, and what broke when the code was broken on purpose.
