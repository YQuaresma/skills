# PRD template

Copy this shape into `PRD.md`. Later skills find sections by their **names**, so keep the names: `feature-plan` reads To build, Decisions, Seams, Acceptance criteria, Risks and dependencies, Open questions and Delivery order; `tdd` reads Seams. Leave an empty section in place with "None."

````markdown
# PRD: <feature>

| Field | Value |
|---|---|
| Author | <author> |
| Acronym | <project acronym; stories take their prefix from here> |
| Scope | <one line: the narrowed surface> |
| Status | Draft (one of: Draft, In review, Approved, Blocked) |
| Sources | <product doc, tracker items, design links> |
| Repos | <repo names and stack> |
| Plan | none yet (`feature-plan` writes the plan directory's path here, which freezes Decisions, Risks and dependencies, and Open questions) |

## Problem
What goes wrong for the user today and what it costs them (friction, errors, time). Describe the pain without naming your solution.

## Goal and measures
Why this is worth doing, then how you will know it worked.

| ID | Measure | Target | By when | Event that reports it |
|---|---|---|---|---|
| M-1 | <measure> | <number> | <date or window> | <event name> |

## Users and use cases
Who it is for and the concrete situations they hit. Mark each use case as primary or niche; the primary ones set the first release.

## Scope
**In:** a short list of observable capabilities.

**Out:**

| Item | Why left out, or who owns it |
|---|---|

## Starting point
What exists and gets reused. Split by repo or layer when that helps.

| Piece | Path | Note |
|---|---|---|

## To build
Areas first, then the changes.

| Area | Owns | Repo |
|---|---|---|
| <CODE> | <layer or responsibility> | <repo> |

| ID | Change | Note |
|---|---|---|
| <CODE>-1 | <what is added or changed> | <constraint, link to a decision> |

## Decisions
One row per decision settled in the conversation.

| ID | Decision | Chosen | Why |
|---|---|---|---|
| D-1 | | | |

## Seams
Where tests will reach this feature: for each seam, what a test can drive and observe there, whether it exists already (path) or is new, and why it beats the alternatives.

## Test approach
What a good test looks like here (observable behaviour only), which changes get tested, and existing tests to copy the style of.

## Design detail
Contracts and data flow: schema or API changes, per-file edits, derivations. Prefer interface shapes and named extension points to full code. Record known behaviour that stays out of scope (lag, eventual consistency) rather than engineering it away.

## Acceptance criteria
Numbered, checkable, and between them covering every ID under To build.

| ID | Criterion | Proves |
|---|---|---|
| AC-1 | <observable outcome> | <change IDs> |

## Risks and dependencies
| ID | What could go wrong or block | Kind (risk or dependency) | Severity (high, medium, low) | Handling |
|---|---|---|---|---|

## Open questions
Points the conversation did not settle. Write "None." when there are none.

| ID | Question | State (open, answered, deferred) | Handling |
|---|---|---|---|

## Delivery order
Steps in dependency order, for example contract, then schema publish, then client wiring, then analytics and rollout.

## Appendix A: Source references
Design node ids, doc links, key file paths.

## Appendix B: Reference detail (optional)
Large specs that change on their own schedule (colours, type scale, spacing, component list) so they stay out of Design detail.
````

## Worked excerpt

A feature that adds a `--dry-run` flag to a dotfiles sync command:

````markdown
| Acronym | DRY |

## To build
| Area | Owns | Repo |
|---|---|---|
| CLI | argument parsing and printed output | dotfiles-sync |
| LIB | the planner that decides which links to create | dotfiles-sync |

| ID | Change | Note |
|---|---|---|
| LIB-1 | Planner returns a list of actions without touching the disk | D-1 |
| CLI-1 | `sync --dry-run` prints the actions and exits 0 | needs LIB-1 |

## Seams
- `plan(config) -> Action[]` in `src/planner.ts` (exists): a test feeds a config and reads back actions, with no filesystem.

## Acceptance criteria
| ID | Criterion | Proves |
|---|---|---|
| AC-1 | With `--dry-run`, no file or link under `$HOME` changes | CLI-1, LIB-1 |
````
