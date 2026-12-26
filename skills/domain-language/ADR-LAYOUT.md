# ADR layout

An ADR is a short note saying what was chosen, what else was possible, and why this won. One file per decision.

## Where and how it is named

- File name: `NNNN-slug.md`, four digits, for example `0007-symlinks-not-copies.md`.
- Number: look at the highest number in the directory the file goes in and add one. Each `docs/adr/` has its own count.
- Directory: the repo's existing ADR folder if it has one, otherwise `docs/adr/`. In a repo with several contexts, a decision that touches one context goes in that context's `docs/adr/`; one that touches several goes in the root `docs/adr/`. With no repo yet, use `docs/adr/` under `<feature-slug>/` in the Agent folder.

## Layout

```md
# We link config files instead of copying them

Status: accepted, 2026-12-14

## Why

Edits made on the machine land in the repo straight away, so nothing drifts. Copies would need a sync step that people forget.

## Instead of

- Copying files at install time: simpler to reason about, but drifts silently.
- A templating tool such as chezmoi: handles per-machine differences, but adds a dependency and a second language for config.

## Revisit if

We need one file to differ per machine in a way symlinks cannot express.
```

- The title states the decision as a sentence.
- Status is one of `proposed`, `accepted`, `superseded by NNNN` (name the newer one) or `dropped`. Add the date.
- **Why** is two to four sentences.
- **Instead of** lists only alternatives someone might really suggest later. Leave the section out if there are none.
- **Revisit if** names the condition that would reopen the decision. Leave it out if nothing would.
- A decision that replaces an older ADR: set the old one's status to `superseded by NNNN` and say so in the new one's Why.

## When to write one

Ask three questions about the decision. Write an ADR only when the answer to all three is yes:

1. **Would a sensible newcomer try to reverse it?** The code looks odd, or the obvious route is the opposite one.
2. **Would reversing it cost real work?** A migration, a rewrite, a broken integration.
3. **Was it a pick between real options?** Someone weighed alternatives and chose, as opposed to a default nobody questioned.

Typical fits: the shape of the system (one repo or many, who owns which data), how contexts talk to each other, a technology that is costly to swap (database, queue, auth provider), a deliberate step away from the usual tool (raw SQL where an ORM is normal), and a limit imposed from outside (a compliance rule, a partner's latency contract). A rejected option that people will keep proposing also fits.

Do not write one for a choice that is easy to change, a library that is cheap to swap, or a convention a linter already enforces.
