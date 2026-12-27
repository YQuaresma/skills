# skills

Skills for coding agents (Claude Code, Codex, omp): each folder under `skills/` is one skill, a `SKILL.md` plus the files it links.

This repository is a mirror. It is generated from a private repository and each change arrives as one snapshot pull request, so edits made here directly are overwritten by the next one. Open an issue instead.

## Install

Needs Node 18 or later and `git`.

```bash
npx github:YQuaresma/skills             # install
npx github:YQuaresma/skills upgrade     # fast-forward to the latest release and relink
npx github:YQuaresma/skills upgrade v1.2.0   # fast-forward to that release
npx github:YQuaresma/skills check       # exit 0 up to date, 1 newer release, 2 check failed
npx github:YQuaresma/skills uninstall   # remove the links; checkout and backups stay
```

`install` clones the repository, puts it on the latest release (the newest git tag `vMAJOR.MINOR.PATCH`; the tip of `main` if there is none), and places it in `~/Developer/Repos/_skills` and links every skill into `~/.agents/skills`, plus `AGENTS.md` and `RULES.md` into `~/.agents`. A skill or file that already exists there is moved to `~/.agents/skills.backup/<timestamp>/` first. Start a new agent session afterwards. `upgrade` fast-forwards the checkout to the latest release (or the one you name) and relinks, so added and removed skills follow. It refuses on local changes, never goes backwards and never merges. Commits after the last release stay invisible until a new release is cut. There is no automatic new-version prompt; run `check` when you want to know.

Cut a release (maintainers): from a clean, up-to-date `main`, run `scripts/release.sh patch|minor|major|vX.Y.Z` (add `--dry-run` to preview, `--yes` to skip the prompt). It tags and pushes the tag; `.github/workflows/release.yml` then creates the GitHub release with generated notes. `package.json` carries no real version; the git tag is the version.

Variables: `SKILLS_DIR` (checkout, default `~/Developer/Repos/_skills`), `AGENT_SKILLS_DIR` (link target, default `~/.agents/skills`), `SKILLS_REPO` and `SKILLS_BRANCH`.

## Manual use

Copy or link the skills you want into your agent's skills folder:

```bash
ln -s "$PWD"/skills/tdd ~/.claude/skills/tdd        # one skill
ln -s "$PWD"/skills/* ~/.claude/skills/              # all of them
```

`~/.codex/skills` and `~/.agents/skills` work the same way. A skill is read at the start of a session, so start a new one after changing it.

## Folders the skills refer to

Some skills name three folders by label, never by path: the Agent folder, the Agent temp folder and the Worktrees folder. Define them in your own `AGENTS.md`; the [`AGENTS.md`](AGENTS.md) in this repository shows the wording its owner uses.
