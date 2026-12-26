---
name: bugfix
description: Use when something is broken, throws, fails or got slow: a bug or a performance regression.
---

# Bugfix

Work from the evidence you hold. Each stage below starts from what you have in hand and ends when you hold the next, stronger piece. Don't skip ahead: a fix written without a trigger, or a theory written without a small trigger, is a guess.

## Hard rules

- Never show a secret in a command, output or saved file: write `<REDACTED>` instead. A credential pasted into a transcript can't be pulled back. Read credentials from environment variables, and quote only the lines of an artifact that carry the signal. If the redacted text is not enough to diagnose, say so and ask the user.

## Before you start

- A bug that came from a story or issue: read it first. Its acceptance criteria are what "fixed" means.
- Read `CONTEXT.md` and the ADRs for the area you touch, when the repo has them.
- The cause is already on screen (a one-line stack trace, a wrong constant): write the failing test at a real seam straight away. That test is both your trigger and your regression test. Fix, then go to stage 5. Every other bug goes through every stage.
- A **seam** is the place where a module's interface lives, so a test can reach the code behind it. The `code-design` skill covers the term.
- Called by another skill, or running as a subagent, so no user to ask: put the suspect list from stage 3 in your result instead of posting it, and carry on. In stage 4 a seam named in a plan the user approved counts as confirmed. Without one, return the proposed seam and stop before writing the test.

## Stage 1: You hold only a report

Get a **trigger**: one command that you have run, and that fails because of this bug.

Read [REPRO.md](REPRO.md) for the ways to make one, and for raising the hit rate of a flaky bug. Start by writing the command, not by reading code for a theory.

Done when you can paste the command and its (redacted) output, and it:

- Fails with the symptom the user reported. "Runs without error" proves nothing; the check must be able to catch this bug and pass once it is gone.
- Gives the same answer every run: pin the clock, seed random values, use a scratch directory, keep the network out. For a flaky bug, a high and measured hit rate.
- Finishes in seconds. Cache setup and cut unrelated start-up; a 30-second trigger is hardly better than none.
- Runs without you, or through the guided script described in `REPRO.md`.

If no trigger can be built, stop and tell the user. List what you tried and ask for one of: access to an environment where it happens, a redacted artifact (HAR file, log dump, core dump, screen recording with timestamps), or permission to add temporary instrumentation in production. Form theories only once a trigger exists.

## Stage 2: You hold a trigger

Shrink it. Remove one input, caller, setting, row of data or step at a time, and run the trigger after each cut.

Done when every part left is needed (removing any one makes it pass), and the exact symptom is written down: the error text, the wrong output, or the slow timing. Check that it is the user's failure and not a neighbouring one; the wrong bug gets the wrong fix.

## Stage 3: You hold a small trigger

Find the cause. List 3 to 5 suspects before testing any, because testing the first plausible idea alone anchors you on it. Write each as a prediction you can check:

> If <X> is the cause, then <changing Y> makes the bug go away, and <changing Z> makes it worse.

Drop or sharpen any suspect you can't write that way. Post the ranked list to the user, then begin with your top pick without waiting; if they re-rank it ("we just shipped a change to #3"), switch.

Then probe, with one probe per prediction and one change at a time:

1. A debugger or REPL first, when the language has one: a single breakpoint outranks ten log lines.
2. Targeted logs at the boundary that tells two suspects apart. Give each a unique tag such as `[DEBUG-a4f2]`, so cleanup is a single search.
3. For slowness, take a baseline measurement (timer, profiler, query plan) before changing anything, then narrow down with it. Logs rarely show timing.

Done when one suspect survived its probe and the rest are ruled out. If all are out, return to the list with what the probes showed.

## Stage 4: You hold a confirmed cause

A seam is **right for this bug** when a test through it re-creates the bug as callers hit it. A seam that is too narrow (one caller when the bug needs two, a unit test that can't build the triggering chain) gives false comfort. Name the seam and confirm it with the user before writing the test.

- **Right seam found**: load the `tdd` skill. Turn the small trigger into a failing test there, watch it fail, apply the fix, watch it pass, then finish the `tdd` checks.
- **No right seam**: that is itself a finding, because the code's shape stops you from pinning this bug. Fix it, check it with the stage 1 trigger, and report the missing seam in your summary. If the user wants the shape changed, load `code-design`.
- Trigger still fails after the fix: the cause was wrong. Revert that fix and go back to stage 3. After three failed fixes in a row, stop patching: the fault likely sits in the design. Give the user the three attempts and what each showed, and propose looking at the seam with `code-design`.

Done when the new test passes, the stage 1 trigger passes, and the `tdd` checks are finished.

## Stage 5: You hold a working fix

Done when each holds:

- The original, un-shrunk reproduction no longer fails (run the stage 1 trigger).
- The regression test passes, or the missing seam is written up.
- A search for `[DEBUG-` finds nothing.
- Scratch scripts and harnesses in the Agent temp folder are deleted.
- Your summary names the cause that proved right, worded so it can go straight into a commit or PR message.

## Gotchas

- A test that passes the first time you run it has shown nothing. Watch it fail on the bug before you trust it.
- Test runners replay cached results (pytest's cache, Jest watch mode). When a result surprises you, run once without the cache.
- In omp the `debug` tool drives a real debugger with breakpoints and stepping; use it in stage 3 whenever the language has an adapter.
