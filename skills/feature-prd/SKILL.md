---
name: feature-prd
description: Use when the user asks for a PRD written from the current conversation; plans and stories belong to feature-plan and feature-stories.
disable-model-invocation: true
---

# Feature PRD

Writes a **PRD** (product requirements document) for one feature at `<feature-slug>/PRD.md` in the Agent folder, or at the path the user names. `<feature-slug>` is the feature name in lowercase words joined by hyphens.

It is the first link of a chain: `feature-plan` turns the PRD into a plan, `feature-stories` turns the plan into stories, `story-plan` and `story-implementation` handle one story at a time.

The PRD comes from the conversation, the code and the design material. It does not start a fresh interview. It is **grounded**: each claim that something exists, or must be built, names a file path or design node you opened yourself.

## Hard rules

- Never overwrite an existing `PRD.md` without the user's answer: it may hold their edits, and later documents trace back to it.
- Never edit a PRD's Decisions, Risks and dependencies or Open questions once its header **Plan** row is filled: the plan's live record owns them from then on, and an edit here would quietly disagree with it.

## Steps

1. **Take stock of the conversation.** Sort what was said into three piles: settled decisions (with the reason given), open points, and sources (design links, tracker items, upstream docs). If `<feature-slug>/PRD.md` already exists, show its path and modified date and ask whether to update it, replace it or use another name; propose updating.
   - If an open point changes what would get built, load the `grill-me` skill to settle it, then come back.
   - Done when every point is in exactly one pile and any existing PRD has an answer.
2. **Survey the code.** Read the real target repos, not a scratch copy. For a wide surface, send read-only subagents to different areas and wait for their reports. Read `CONTEXT.md` and the ADRs for the area, in the repo or beside the PRD, and use their words.
   - Done when you can name the stack, the pieces the feature reuses and the extension points, each with a path.
3. **Read the design source.** Skip when the conversation names no design or upstream product doc. Otherwise render the design nodes to images and take labels, columns, states and flows from the renders.
   - Done when everything the feature shows on screen comes from a render, and each place two frames disagree is written down as an open question.
4. **Split the feature into reuse and build.** Make two lists: what already exists (path plus a few words) and what must be added. Group the additions into **areas**, short uppercase codes for the layers or repos that change (`BE`/`FE` for a service with a UI, `CLI`/`LIB` for a command-line tool), then number each addition `<AREA>-<n>`.
   - Done when each piece of the feature is in exactly one list, and every addition has an area code and a number.
5. **Choose the seams.** A seam is as the `code-design` skill defines it. Use the seams the code already has, take the highest one that works, and keep the count small, ideally one. Propose a new seam only where none exists.
   - Done when each seam is named and shows either the path of the existing one or "new".
6. **Confirm in one message.** Put these in a single message: the seams from step 5, the area codes, any decision that stayed ambiguous, and, unless the user gave one, a project acronym you propose from the project name (`Parent Lounge` becomes `PL`; stories carry it as a prefix).
   - Done when the user has agreed to the seams, the area codes and the acronym.
7. **Write the PRD** from [`PRD-TEMPLATE.md`](PRD-TEMPLATE.md). Settled decisions go to Decisions with their reason; unsettled points go to Open questions. The **Author** row is `git config user.name`; when that is empty, leave `<author>` for the user to fill in.
   - Done when the file exists and you have reported its path and the open items that need sign-off.

## Writing rules

- Put a path next to every "exists" claim. Without one, the item is an addition or an open question.
- IDs are permanent once written, because the plan, the stories and the tests quote them: changes `<AREA>-<n>`, acceptance criteria `AC-<n>`, decisions `D-<n>`, risks `R-<n>`, questions `Q-<n>`, measures `M-<n>`. Retire an item by marking it dropped, and give a new one the next free number.
- Keep Problem through To build short and steady. Detail that will move (edge cases, contracts, token dumps) goes in Design detail and the appendices.
- A PRD that cannot be read in one sitting is two features: propose a split.

## Gotchas

- A design render shows intended behaviour, not what the code does today. Only a code path proves "exists".
- Two frames that contradict each other are a question for the user. Pick neither.
- Stories quote the acronym from the header, so an empty Acronym row stalls `feature-stories`; fill it now.
