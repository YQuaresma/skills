---
name: tdd
description: Use for test-first work or integration tests; not for adding tests to existing code.
---

# Test-first development

Write the test, watch it fail for the right reason, then write the code that makes it pass. Each test is proof only if you saw it fail first. For a reported bug, start with the `bugfix` skill; it calls this one for the regression test.

## Hard rules

- Never edit a test to get it to pass: a weaker assertion, a looser matcher, a deleted case, or the actual output pasted in as the expected value. A green test that hides a bug is worse than a red one. Change a test only when you can show its expectation was wrong, and say that in your report.

## Stage 1: Agree what to test

Send one message with:

- The public interface you plan to build or change.
- The **seams** you will test through, each with a one-line reason. A seam is the place where a module's interface lives, so a test can reach the code behind it without looking inside (the `code-design` skill covers it). Test at seams, not against internals, and put your effort on critical paths and tricky logic.
- The **test list**: every behaviour to cover, edge cases included, one line each.

Settle the whole list now. A behaviour missing from the list rarely gets built, so the design has to be thought through here instead of emerging test by test.

Skip whatever is already confirmed elsewhere:

- Seams named in a PRD (its Seams section), in a plan the user approved, or by `bugfix` stage 4.
- The test list can be the acceptance criteria of that plan or PRD (only the current phase's, if you are called once per phase). For a `bugfix` call it is the single regression test.

If the shape of the interface is the open question (how large the module is, where the seam belongs, what to expose), load `code-design` and settle that first.

If something still needs confirming and nobody can answer (you are a subagent), return it to the caller and stop before writing tests.

Done when every seam and every behaviour on the list is confirmed, or the unconfirmed part has gone back to the caller.

## Stage 2: One behaviour at a time

Take the list top to bottom. Complete a full cycle for one behaviour, then start the next, so each test learns from the code the last one produced. Writing every test up front means guessing at behaviour you haven't seen and fixing a test layout before you know what the code needs.

For each behaviour:

1. **Name the break.** Before writing the test, say what change to the code would make it fail (the **break**): an off-by-one, a skipped branch, a missing write. If you can't name one, the test checks nothing. If only a deliberate choice could break it (a constant's value, exact wording), you are pinning a decision; test the behaviour that depends on it instead.
2. **Write the test.** Use the project's own words for names (its `CONTEXT.md`, if it has one). Read [TEST-QUALITY.md](TEST-QUALITY.md) before your first test, and [FAKES.md](FAKES.md) before adding any fake.
3. **See it fail for the right reason.** Run it. The failure must be your assertion, not a compile error or broken setup. If it passes instead:
   - In a `bugfix` call, the reproduction doesn't reproduce the bug; go back to `bugfix` stage 2.
   - Otherwise apply the named break for a moment and run again. If it now fails, the code was already there: an earlier cycle built more than its test needed, so note it and take smaller steps. If it still passes, the test is wrong; fix it and run it red again. Undo the break afterwards.
4. **Make it pass.** Write only the code this test demands, then run it along with the other tests at that seam.
5. **Tidy** with the tests green, as a separate step after the pass.

Done when every item on the list has a test you saw fail and then pass.

## Stage 3: Try to break your own work

Done when each of these holds (also when `bugfix` called you):

- You listed the careless changes someone could make to the new code (a wrong argument, the wrong branch, a missing side effect, an empty return, empty or malformed input going unchecked), and next to each the test that would catch it. A deliberate decision (a chosen constant, exact wording) is covered by a test of the behaviour that depends on it. For a break nothing catches, add the test and prove it with the break, as in stage 2.
- The tests for the changed code and its callers ran. Run the whole suite only if it takes seconds or nothing narrower covers the change. Every failure is reported by name, including ones you didn't cause.

## Gotchas

- Snapshot update flags (`jest -u`, `vitest -u`, `pytest --snapshot-update`) copy the actual output into the expected value: the hard rule's last case in one keystroke.
- A cached run can hide a change. `go test` prints `(cached)` and replays an old pass (use `-count=1`); Jest can run stale transformed files (use `--no-cache`). When a red or a green surprises you, rerun without the cache.
