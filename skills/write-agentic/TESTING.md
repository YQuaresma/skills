# Testing a doc

Seeing a doc get loaded shows it was found, not that it helped. Always test in a fresh session: what you know from writing it hides its gaps.

Contents: Baseline · Side by side · Reading transcripts · Trigger check · Weaker models · Finished

## Baseline

Do this before writing.

- Choose two or three real tasks the doc should handle. For each add a **pressured** variant: same task plus a pull to cut corners (a deadline, "just this once", half-finished work).
- Run each in a fresh session with the doc absent. Note each wrong turn and the excuse or shortcut behind it.
- Write the doc to answer those notes. A rule with no observed failure behind it is unproven.
- Done when you hold a list of failures, each to be answered by a line.

## Side by side

- Run the same tasks, pressured ones included, with the doc and without it.
- Same quality either way means the doc adds nothing; cut it or rewrite it.

## Reading transcripts

- Look at actions, not only outcomes. Wasted steps point to a vague instruction, one that did not apply, or a choice with no default.
- Fix that line. If a pressured run still slips, reword the rule against the excuse used, and rerun.

## Trigger check

For a skill the agent may start itself:

- Try requests that should start it, including some that never name its topic.
- Try near-misses that should not.
- Evidence it started: a `read` of `skill://<name>` in omp, or a Skill tool call naming it in Claude Code. [UNVERIFIED: tool names are from the harnesses' docs, not checked here.]
- On a miss, reword the description for the kind of request that failed, not for that request's exact words.

## Weaker models

If you use several models, try the smallest. A strong model fills your gaps; a weak one skips them.

## Finished

Done when every task, pressured ones included, goes at least as well with the doc as without, each baseline failure has a line answering it, and each later miss has been traced to a line you fixed.
