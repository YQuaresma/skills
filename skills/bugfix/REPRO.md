# Making a trigger

A trigger is one command whose failure is this bug. Pick the first row that fits; the cheaper the command, the faster every later stage runs.

| Situation | Trigger to build |
| --- | --- |
| Code reachable from a test | A failing test at the seam closest to the symptom |
| A service, running locally | A `curl` or HTTP script with the request that fails |
| A command-line tool or script | Run it on a small fixture and diff the output against a known-good copy |
| Bug shows in a web page | A headless-browser script (Playwright) that asserts on the DOM, console or network |
| Bug came from real traffic | Save the payload or event log into the Agent temp folder and replay it through the one code path |
| Entangled with the rest of the system | A throwaway harness: one function call with its dependencies stubbed |

## Match the bug's shape

- **Wrong only some of the time**: run the code on a thousand generated inputs and print the first failure. Keep that input as the fixture.
- **Worked before, broken now** (a commit, a data set, a dependency version): either a script for `git bisect run` that builds at a given state and exits non-zero on the bug, or a side-by-side run of the same input through old and new that diffs the results.
- **Only a person can reproduce it** (a click path, a device): use `scripts/guided-repro.sh`. Copy it into the Agent temp folder, replace the example steps with yours, and run it with `bash`. The script walks the person through each step and prints their answers as `KEY=VALUE` lines you can read. Ask them to type observations only; secrets stay out of every answer.

## Flaky bugs

The aim is a higher hit rate, not a clean run. Repeat the trigger a hundred times, run copies in parallel, add CPU or I/O load, narrow the timing window, put a sleep at the suspected race. A bug that fires half the time can be debugged; one that fires 1 in 100 cannot until you raise it. Report the rate you reached next to the command.
