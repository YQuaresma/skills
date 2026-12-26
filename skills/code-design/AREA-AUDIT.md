# Audit an area

Find where a part of the codebase is shallow or tangled, show the evidence, and let the user pick what to fix. Words are defined in [SKILL.md](SKILL.md). For a diff, branch or PR, load the `code-review` skill instead.

This flow only reads and proposes. It changes no code, and writes no ADR or `CONTEXT.md` entry until the user agrees.

## 1. Choose the area

- Use the area the user named.
- Otherwise find where change piles up: `git log --since=3.months --name-only --pretty=format: | sort | uniq -c | sort -rn | head -20`, and pick the folder that shows up most.
- Read that area's `CONTEXT.md` and any ADRs in `docs/adr/` that touch it, so you don't propose something already decided.
- Done when you have one folder, its file list, and a note of the decisions that bind it.

## 2. Gather evidence

A subagent can do this while you wait. If you hand it off, tell it to load `code-design` for the vocabulary only, and to return the evidence below with file paths. Evidence comes from how the code behaves when it changes:

- **Recent changes:** open the last five commits that touched the area. For each, count how many modules it had to edit. A one-idea change that needed six edits means the idea is spread out.
- **One request, end to end:** follow a single real call from entry to exit. At each hop, write down what the caller had to know about the next module that its name didn't tell it.
- **Tests:** list tests that stub the module's own neighbours, or call a helper that exists only for tests. Those tests are pinned to the layout, not to the behaviour.
- **Callers:** for each module that looks thin, apply the inline check from SKILL.md.
- Done when each suspect module has at least one concrete item from these four sources, quoted with a path. Suspects with none are dropped.

## 3. Name the problems

A problem needs a cost that someone can point at: knowledge repeated in two places, a detail leaking across a seam, callers coordinating several modules for one job, tests that break on any refactor. A layout that is merely unlike the textbook is not a cost.

Write each problem in this shape:

```markdown
### [Short name]
- **Seen at**: paths, commits or calls from step 2
- **Costs**: what it makes slower, riskier or harder to test
- **Change**: the merge, move or new port, in plain words
- **Tests after**: where tests would sit and what they would stop pinning
- **Confidence**: firm (cost and fix both clear) | likely (cost clear, fix likely) | hunch (cost clear, fix uncertain)
```

- A problem that goes against an ADR is listed only if the cost is large enough to reopen the decision; say so on its line ("goes against ADR-0007; worth reopening because …").
- Done when every problem has all five lines, or you have a short list of what you checked and why the boundaries look sound.

## 4. Post and propose

Post the problems, firmest first, then one proposal: "I'd take [NAME] first. OK, or another?" Stop there until the user answers.

- Done when the list and the proposal are posted in one message.

## 5. Work the chosen one

1. Load the `grill-me` skill to settle the open points: what moves inside, what stays at the interface, which seam, and which tests survive. Load `domain-language` beside it. A new domain term goes to `CONTEXT.md`; a rejection that has lasting reasons becomes an ADR, proposed as "I'll record this so a later audit doesn't suggest it again. OK?".
2. If the interface itself is undecided, follow [OPTIONS.md](OPTIONS.md).
3. When the design is settled, propose building it: "I'll implement this test-first with the `tdd` skill, using the new interface as the seam. OK?"
4. Done when every open point is settled and the user has accepted or declined the build.
