# skills

Skills for coding agents (Claude Code, Codex, omp): each folder under `skills/` is one skill, a `SKILL.md` plus the files it links.

This repository is a mirror. It is generated from a private repository and each change arrives as one snapshot pull request, so edits made here directly are overwritten by the next one. Open an issue instead.

## Use

Copy or link the skills you want into your agent's skills folder:

```bash
ln -s "$PWD"/skills/tdd ~/.claude/skills/tdd        # one skill
ln -s "$PWD"/skills/* ~/.claude/skills/              # all of them
```

`~/.codex/skills` and `~/.agents/skills` work the same way. A skill is read at the start of a session, so start a new one after changing it.

## Folders the skills refer to

Some skills name three folders by label, never by path: the Agent folder, the Agent temp folder and the Worktrees folder. Define them in your own `AGENTS.md`; the [`AGENTS.md`](AGENTS.md) in this repository shows the wording its owner uses.
