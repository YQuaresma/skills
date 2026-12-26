# AGENTS.example.md

Wording to copy into your own `AGENTS.md` (for example `~/.agents/AGENTS.md`). Some skills in this repository refer to the folders below by name, and `story-plan` and `story-implementation` refer to the two bullets under Details. Set the paths to what you use.

## Rules

### Files and Folders

- **Agent folder** (`~/agent/`): where agents create the documents you keep for a feature, a story or an investigation (research, handovers, PRDs, plans).
- **Agent temp folder** (`~/agent/_tmp/`): temporary files for agents and skills. Everything in it is ephemeral and may be discarded at any time, so keep nothing there you still need; delete what you put there when the task ends.
- **Worktrees folder** (`~/worktrees/`): git worktrees agents create for a PR, an investigation or similar, as `<repo>/<slug>/`, where `<slug>` is `pr-<NUMBER>` for a PR, else a short topic. Remove each with `git worktree remove` when the task ends.
- Create any of them with `mkdir -p` if missing.

## Details

- Before writing code, find how the repo already solves the same problem (naming, structure, error handling, tests, libraries) and follow it. Introduce a new pattern, library or layer only when asked, or when the existing one cannot do the job; then say so before writing it. Fix a bug or add a feature in the style of the surrounding code, even where you would write it differently, and leave unrelated code as it is.
- When you ask the user a multiple-choice question, ask from the session the user is talking to, not from a subagent. Use the harness's question tool if it has one; with no tool, send a numbered list in chat. Give each option a short label and one sentence on what it means, your pick first with "(Recommended)" after its label. Where the tool adds an "Other" option, that is the free-text answer; in chat, accept the user's own words.
