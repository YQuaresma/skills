---
name: feature-stories
description: Use when a PRD and its plan exist and need breaking into technical stories in one STORIES.md; it runs without an interview.
disable-model-invocation: true
---

# Feature Stories

Turns a PRD and its plan into one file, `plan/STORIES.md`: technical stories with stable IDs, dependency diagrams and acceptance criteria. Requirements are taken as given. The user is asked once, to approve the breakdown (step 4), and in the same message to confirm the acronym if the PRD has none. Paths below start from the PRD's folder (`<feature-slug>/` in the Agent folder, see `feature-prd`).

## Hard rules

- Never overwrite an existing `plan/STORIES.md` unless the user says to replace it: stories already made in the tracker point at its IDs.
- Never renumber, reuse or retitle an ID that is already in the file: the tracker and later `story-plan` runs look stories up by it.

## Steps

1. **Read the sources** in full before cutting anything:
   - `PRD.md`: To build (change IDs and areas), Acceptance criteria, Decisions, Scope, and the header's Acronym.
   - `plan/PLAN.md` for the baseline, changes per repo, change map and, if present, Streams.
   - `plan/02-phases.md` for phase contents, order and exit checks. If missing, say so and take the order from `PLAN.md`.
   - `plan/01-live-record.md`: it wins over the PRD where they differ (`feature-plan` explains why). If missing, say so and go on.
   - `plan/04-coverage.md` for the change-to-phase map. If missing, check coverage by hand from the PRD.
   - The project's `CONTEXT.md`, in the repo or beside the PRD, for naming and domain terms.
   - Done when each source is read or noted missing.
2. **Account for every change and find the enabling work.** List every change ID from the PRD and match it to the coverage file. Then look in the code for work that must happen before the feature can land cleanly:
   - **Tidy-up first**: a small, contained cleanup that makes the feature change simple ("make the change easy, then make the easy change"). It gets its own story, blocked by nothing, numbered first.
   - **Sweeping change**: one mechanical edit (rename a column, retype a shared symbol) that touches so many call sites no ordinary story can land green while it is half done. Split it in three kinds of story: **add** the new form beside the old one; **move** callers over in batches sized by how much each batch touches, each blocked by the add; **remove** the old form once no caller is left, blocked by every move. If the batches cannot stay green alone, let them share an integration branch and add a last story that integrates and verifies; only that story promises a green build.
   - Done when the list matches the coverage file (or the gap is noted), and each tidy-up or sweeping change the code needs has its stories, or you have noted that none is needed.
3. **Cut the stories.** One story belongs to one **area**, the one holding its heaviest change, with the area codes taken from the PRD's To build. Size each so one agent can build it in a single fresh session. Number them `[<ACRONYM>-<NN>]` in dependency order, blockers first. Give each story its phase, its blockers, and (when the plan has Streams) its stream, with the handoffs taken from the plan.
   - A plan phase with no change ID (analytics, say) still gets a story, in the area of the code it changes, and the story says it carries no ID.
   - Done when every change ID is in at least one story, and every story has an area, a phase, its blockers and, where the plan has streams, a stream.
4. **Get the breakdown approved.** Send one numbered list. Per story: ID and title, **Blocked by** (story IDs or "None"), and **What it makes work**. Alongside it, propose the acronym if the PRD lacks one (from the project name; record it in the PRD once confirmed) and ask whether the stories are too big or too small, whether each blocker really gates its story, and whether any should merge or split.
   - Done when the user approves; revise until then. A re-run that adds and changes no story skips this step and says so in the report.
5. **Write the file** from [`STORIES-TEMPLATE.md`](STORIES-TEMPLATE.md).
   1. Derive the **shared rules** every story must obey from the PRD's decisions and the plan's constraints. Typical ones: authorization on every endpoint and query, bounded and ordered lists, behaviour with the flag off, no widening of existing shared responses, a dry run that never writes. Each rule traces to a decision or constraint.
   2. Draft each story with acceptance criteria from the PRD's changes and Acceptance criteria, and its "not in this story" list from the PRD's Scope and the neighbouring stories.
   3. Draw the **dependency graph** (`flowchart TD`: one subgraph per phase with the area in each node label, edges between stories, an exit check on the edge between phases). With Streams in the plan, also draw the **stream diagram** (`flowchart LR`: subgraphs by stream, handoff edges, the exit check into the next phase).
   4. If the file exists, update it in place: keep every story's ID, title and criteria as written, add sections it lacks, append new stories with the next free numbers. Replace it whole only when the user says so.
   - Done when every approved story is written and appears in every diagram.
6. **Check and hand off.** Verify, and tell the user about any gap:
   - Every change ID appears in at least one story's criteria.
   - Every Blocked by value is "None", a story ID defined in the file, or an exit check named as in `plan/02-phases.md`.
   - No story adds scope the PRD lacks.
   - If `CONTEXT.md` or `docs/adr/` sit beside the PRD and a target repo has none, offer to move them in (`CONTEXT.md` to its root, ADRs to `docs/adr/`). Move them only on a yes, on an unprotected branch (the `domain-language` skill has the rule), and leave them uncommitted.
   - Then give the path and tell the user that once the stories exist in the tracker, `story-plan [STORY-ID]` plans one and `story-implementation [STORY-ID]` builds it, with `[STORY-ID]` the tracker's key for the story.
   - Done when the checks pass and that message is sent.

## Story rules

- The story names a capability someone can observe, not the implementation.
- Acceptance criteria are checkable, can be proved false, and together cover everything the story promises.
- "Not in this story" names the neighbouring work a reader might expect here, with the story that owns it. A story with no neighbour that could be confused (a bare schema publish) leaves it out.
- Tests are not part of the story: `story-plan` derives them from the PRD's seams.

## Gotchas

- Write the area tag with brackets (`[CLI]`) in story headings and the index summary, and bare (`CLI`) in table cells and diagram labels: brackets break Mermaid labels.
- A re-run keeps the numbering of the first run even when new stories sort earlier in dependency order. Dependency order is then read from the Blocked by column, not from the numbers.
