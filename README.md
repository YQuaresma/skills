# skills

Skills for coding agents (Claude Code, Codex, Copilot, Gemini, omp, pi): each folder under `skills/` is one skill, a `SKILL.md` plus the files it links.

This repository owns the skills, `AGENTS.md` and `RULES.md`; the installer below links them into `~/.agents`. Change them here with a pull request.

## Install

Needs Node 18 or later and `git`.

### Variables

Set them in front of the command; all are optional.

- `SKILLS_HOME`: the home folder. The defaults below and the tool folders (`~/.claude`, `~/.codex`, `~/.copilot`, `~/.gemini`, `~/.config/opencode`, `~/.omp`, `~/.pi`) are resolved under it. Default your home folder.
- `SKILLS_REPO_DIR`: the repo checkout, default `~/Developer/Repos/skills`.
- `SKILLS_AGENT_DIR`: where skills are linked; `AGENTS.md` and `RULES.md` go in its parent folder. Default `~/.agents/skills`.
- `SKILLS_BIN_DIR`: where scripts from `bin/` are linked, for the skills that run them. Default `~/bin`.
- `SKILLS_REPO`: the URL `install` clones; no other command reads it. Default `https://github.com/YQuaresma/skills.git`.
- `SKILLS_BRANCH`: the branch `install` clones; no other command reads it. Default `main`.

Nothing stores the values, so give every later command the same `SKILLS_REPO_DIR`, `SKILLS_AGENT_DIR`, `SKILLS_BIN_DIR` and `SKILLS_HOME` as `install`, or `export` them once in your shell startup file.

```bash
SKILLS_REPO_DIR=~/src/skills SKILLS_AGENT_DIR=~/.codex/skills npx 'github:YQuaresma/skills#semver:*' install
SKILLS_REPO_DIR=~/src/skills SKILLS_AGENT_DIR=~/.codex/skills npx 'github:YQuaresma/skills#semver:*' upgrade
```

### Commands

```bash
npx 'github:YQuaresma/skills#semver:*'                  # install
npx 'github:YQuaresma/skills#semver:*' upgrade          # fast-forward to the latest release and relink
npx 'github:YQuaresma/skills#semver:*' upgrade v1.2.0   # fast-forward to that release
npx 'github:YQuaresma/skills#semver:*' check            # exit 0 up to date, 1 newer release, 2 check failed
npx 'github:YQuaresma/skills#semver:*' uninstall        # remove the links; checkout and backups stay
```

`#semver:*` makes npm run the CLI from the newest release tag, not from `main`; keep the quotes, or zsh expands the `*`.

`install`:

- Clones the repository into `SKILLS_REPO_DIR`; a folder that is already a git checkout is reused, any other existing folder stops the install.
- Puts the checkout on the newest release tag (`vMAJOR.MINOR.PATCH`), or the tip of `main` while there is none.
- Links every skill into `~/.agents/skills`, and `AGENTS.md` and `RULES.md` into `~/.agents`; anything else there stays.
- Links the files other tools read, for each tool whose folder already exists (no tool folder is created; the `agent` subfolder of `~/.omp` and `~/.pi` is). The table shows the default `SKILLS_AGENT_DIR`; with another one, `skills` links to it and the files link to its parent folder:

  | Link | Target |
  |---|---|
  | `~/.claude/skills` | `~/.agents/skills` |
  | `~/.claude/CLAUDE.md` | `~/.agents/AGENTS.md` |
  | `~/.codex/AGENTS.md` | `~/.agents/AGENTS.md` |
  | `~/.copilot/copilot-instructions.md` | `~/.agents/AGENTS.md` |
  | `~/.gemini/GEMINI.md` | `~/.agents/AGENTS.md` |
  | `~/.config/opencode/AGENTS.md` | `~/.agents/AGENTS.md` |
  | `~/.omp/agent/AGENTS.md` | `~/.agents/AGENTS.md` |
  | `~/.omp/agent/RULES.md` | `~/.agents/RULES.md` |
  | `~/.pi/agent/AGENTS.md` | `~/.agents/AGENTS.md` |
  | `~/.pi/agent/RULES.md` | `~/.agents/RULES.md` |

- Links `sys-branch.sh`, which `branch-cleanup` runs, into `~/bin`, and tells you when that folder is not on your `PATH`.
- Moves an existing skill or file in the way to `~/.agents/skills.backup/<timestamp>/` first, the tool links included (named like `claude_CLAUDE.md`, or `omp_agent_AGENTS.md` for a nested one). A real `~/.claude/skills` folder moves as a whole, so look in the backup for skills you kept there.
- Takes effect in new agent sessions only.

`upgrade`:

- Fast-forwards the checkout to the latest release, or the one you name, and relinks, so added skills get a link and deleted ones lose theirs.
  - It relinks even when the checkout is already at that release, so it also repairs missing links.
- Refuses to run over local changes, never goes backwards and never merges.

### Manual install

To pick skills yourself, or to skip npm, link them from a clone of this repository.

- Link the skills you want into your agent's skills folder.
  - Run from the clone:

    ```bash
    mkdir -p ~/.agents/skills
    ln -s "$PWD"/skills/tdd ~/.agents/skills/tdd     # one skill
    ln -s "$PWD"/skills/* ~/.agents/skills/          # all of them
    ```

  - Other agents use their own folder, for example `~/.claude/skills` or `~/.codex/skills`.
- Tell your agent which path each label means, in your own `AGENTS.md`, worded like the [one in this repository](AGENTS.md). Some skills name three folders by label, never by path; `install` covers them through the `AGENTS.md` it links.
  - The Agent folder: documents you keep for a feature or an investigation (`~/Developer/AI/` in this repository's `AGENTS.md`).
  - The Agent temp folder: throwaway files (`~/Developer/AI/_tmp/`).
  - The Worktrees folder: git worktrees that agents create (`~/Developer/Worktrees/`).
- Link `bin/sys-branch.sh` into a folder on your `PATH`; `branch-cleanup` runs it.
- Start a new agent session after adding or changing a skill.
- Updating is a `git pull` in the clone: the links point into it.
