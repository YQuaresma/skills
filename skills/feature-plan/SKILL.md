---
name: feature-plan
description: Use when a PRD exists and needs a phased plan directory (PLAN.md plus companion files); it runs without an interview.
disable-model-invocation: true
---

# Feature Plan

Turns a **PRD** (product requirements document, from `feature-prd`) into a plan directory, `plan/`, beside it. The plan is built from the PRD and the code it points to. The only times it stops to ask are step 1 (a plan directory already exists) and step 3 (an open question blocks the work).

The plan sorts the PRD's change IDs (`BE-1`, `CLI-2`, ...) into **phases**, each closed by an exit check, and stops there. Next in the chain is `feature-stories`; suggest running it on this plan.

## Hard rules

- Never replace or rewrite an existing `plan/` without the user's answer: its live record (`01-live-record.md`) holds decisions made after the PRD was frozen, and it wins over the PRD wherever they differ.

## Steps

1. **Look for an existing `plan/`.** If it exists, show its path and modified date and ask whether to update it or replace it; propose updating. Updating keeps `01-live-record.md` as written and rewrites the other files from the PRD and that record. Replacing needs the user's explicit say-so.
   - Done when no `plan/` exists, or the user has chosen.
2. **Read the PRD and the live record.** Resolve the PRD path from the argument or the PRD just written. Read To build, Decisions, Seams, Acceptance criteria, Risks and dependencies, Open questions, Delivery order, and the header's sources and repos. If a live record exists, read it first: an item it marks decided is decided, whatever the PRD's Open questions still say.
   - Done when you can state, for each change ID, what it needs and which acceptance criteria prove it.
3. **Sort the open questions.** Tag each as a **decision** (someone must choose) or as a risk or dependency. A decision **blocks** when its answer changes which change IDs exist or the order they ship in.
   - If any decision blocks, stop and give the user those questions together; resume once they are answered.
   - Done when every question is tagged and none blocks.
4. **Pin the baseline.** For every repo the plan touches, record its default branch and the commit you inspected, and check that each extension point the PRD names is still there. Note any that moved.
   - Done when every repo has a branch and commit, and each named extension point is confirmed or marked as moved.
5. **Cut the phases.** A **phase** is a set of changes that land together and can be verified together. Honour the dependencies between changes and the PRD's Delivery order, use as few phases as keep each one checkable on its own, and end a phase wherever a contract crosses repos (backend schema, then published package, then client generation). Close each phase with an **exit check**: the acceptance criteria it satisfies plus the repo's own validation commands (read them from the project's scripts). Later phases wait for it.
   - Done when every change ID sits in exactly one phase, every acceptance criterion sits in some phase's exit check, and each phase has an exit check.
6. **Split into streams.** Skip when one developer does it all. Otherwise assign each change to a **stream**, a lane that a developer or agent can work without waiting on the others, and name each handoff where one stream's output frees another.
   - Done when every change ID is in exactly one stream and each handoff names the change that frees it.
7. **Plan the release.** Decide the deploy order across repos, how a flag (if the PRD has one) is turned up, what to watch, and how to roll back.
   - Done when each phase says how it reaches users, or that it ships with the next one.
8. **Write the directory** using [`PLAN-LAYOUT.md`](PLAN-LAYOUT.md), in `plan/` beside the PRD or at the path the user names. The live record takes every row of the PRD's Decisions, Risks and dependencies and Open questions under its ID. The `PLAN.md` title uses the acronym from the PRD header; if that row is empty, propose one from the project name, confirm it, and write it to the PRD.
   - Done when every file in the layout exists, every `D-`, `R-` and `Q-` ID from the PRD appears in the live record, and you have reported the directory, the phase count, the numbers of decided and open decisions, and any drift found.
9. **Freeze the PRD copies.** Write the `plan/` path into the PRD header's **Plan** row (add the row if an older PRD lacks it). From now on the PRD's Decisions, Risks and dependencies and Open questions are a snapshot. New facts go in the live record.
   - Done when the Plan row holds the path.

## Planning rules

- Each phase lists the change IDs it delivers and the acceptance criteria it satisfies, so anyone can walk from plan to PRD to proof. `04-coverage.md` shows the whole map.
- Plan only what the PRD contains. When the order needs a step the PRD lacks, put it in the live record as an open decision.
- Phase steps name components, IDs and contracts rather than file paths or code, which go stale. Quote a schema, type or state machine only when it states a decision more exactly than words, and only the part that carries the decision.

## Gotchas

- New items recorded after the freeze continue the PRD's numbering (`D-8` if the PRD stopped at `D-7`), so an ID never means two things.
- A question the PRD lists as open may already be decided in the live record. Read the record first, so the plan does not stop on a settled point.
