---
name: domain-language
description: Use when naming things in a codebase, settling what a term means, or writing or editing a CONTEXT.md, CONTEXT-MAP.md or ADR.
---

# Domain Language

Keep two documents true while a design is being discussed: a glossary of the project's own words (`CONTEXT.md`) and a short record of hard-to-undo decisions (ADRs, one file each). Only reading `CONTEXT.md` to learn the vocabulary needs no skill.

- Glossary entry layout: [CONTEXT-LAYOUT.md](./CONTEXT-LAYOUT.md) (also the layout of `CONTEXT-MAP.md`).
- ADR layout and when to write one: [ADR-LAYOUT.md](./ADR-LAYOUT.md).

## Hard rules

- Always check the branch before writing into a repo (`git branch --show-current`). On `main`, `master`, `develop` or the repo's default branch, stop, propose a branch name and wait: the user reviews these files before they land anywhere shared.
- Always leave the files uncommitted: the user commits them after reading.

## Where the files go

Pick the first case that fits:

1. **The repo already has any of `CONTEXT.md`, `CONTEXT-MAP.md` or ADRs** (in `docs/adr/` or elsewhere): add to them and copy their naming, numbering and layout.
2. **A repo with none of them:** create them in the repo. One `CONTEXT.md` at the root, and `docs/adr/` for decisions.
3. **No repo yet:** create them under `<feature-slug>/` in the Agent folder, next to the feature's PRD if there is one (propose a slug if there is none). Move them into the repo once it exists.
4. **A repo with several contexts** (it has a `CONTEXT-MAP.md`, or the code splits into parts that each use words differently): one `CONTEXT.md` per context, next to its code, plus `docs/adr/` per context for local decisions and a root `docs/adr/` for decisions that span contexts. Put a term in the context it belongs to; when it is unclear, propose one and say why.

Example of the several-contexts layout, for a set of Python services:

```
CONTEXT-MAP.md
docs/adr/                  system-wide decisions
services/
├── ingest/    CONTEXT.md  docs/adr/
├── scheduler/ CONTEXT.md  docs/adr/
└── notifier/  CONTEXT.md  docs/adr/
```

Done when each file sits in the place its case names, and the branch was safe when you wrote it.

## Method

Work through the topic one cluster of related words at a time. For each cluster:

1. **Read what is written.** Open the glossary (and the map, if any) and note the words the cluster uses. Done when you know which words are already defined.
2. **Collect the trouble spots** while the user talks, and keep a private list. A trouble spot is one of:
   - a word the user uses for two different things;
   - two words for one thing;
   - a word the glossary defines differently from how the user just used it;
   - a name in the code that disagrees with what the user says (search the code for it);
   - a word the project clearly relies on that no entry covers.
   - Done when the cluster has been discussed and every trouble spot is on the list.
3. **Put the whole list in one message**, each item with your proposed fix, so one "yes" settles it. Example: "`profile` means a machine's config set in `install.sh` but a shell profile in `zsh/`. I'd keep `profile` for the machine set and call the shell one `rcfile`. OK?" Done when the user has replied on every item.
4. **Probe the boundaries.** For each pair of neighbouring terms, make up a concrete case that could sit on either side (a dotfile that is both a template and a symlink target, a job that is retried mid-run) and ask which term it is. Done when every pair you probed has a stated answer.
5. **Write down what was settled** before moving to the next cluster: update the glossary, and offer an ADR if one qualifies. Done when the entries match what the user agreed.

The glossary holds project words and their meanings, nothing else: no designs, task notes or choices of implementation. Choices that are hard to undo go in an ADR.

## Gotchas

- A word that only exists inside one function or one script is not project vocabulary; leave it out.
- When the code and the user disagree, one of them is wrong and neither is automatically right. Report the mismatch and let the user decide whether the code or the word changes.
- Create each file when its first entry exists, not as an empty shell at the start.
