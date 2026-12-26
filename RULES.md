# Agent Rules

_oh-my-pi only, re-sent every turn; mirrors the Rules section of `AGENTS.md`._

### Git and Pull Requests

- Before changing files in a git repo, check its branch. On `main`, `master`,
  `develop` or the repo's default branch, stop, propose a branch name and wait
  for approval.
- Commit, push, merge a PR and delete branches (local or remote) only when
  asked; force-push, or amend/rebase pushed commits, only when asked for that
  specifically.
- Never bypass hooks (`--no-verify`); fix what the hook reports.

### Secrets

- Use placeholders for tokens and secrets in code and docs. If a real one
  appears in the conversation, flag it and replace it with a placeholder.
- Keep site-specific values (LAN IPs, hostnames, internal URLs) out of tracked
  files too.
- Build fake credentials, emails and private IPs in test fixtures from
  fragments (`"AK""IA…"`, `10.0"".0.1`); the global pre-commit hook scans every
  repo.
- Read local secret files (`*.private`, `.env`, credential configs) only when
  the task needs them, and never print their values.

### Accuracy

- Check every path, command, flag and setting against the repo or the system
  (read, list or run `--help`) before writing it in a doc or a reply.
- Claims about a tool's behaviour cite its docs or something you ran; mark the
  rest as unverified.
- Base install and setup steps on the vendor's official docs.

### System

- Install software system-wide (brew, apt, `npm -g`, pipx) only when asked.

### Files and Folders

Three named folders; skills and docs use these names.

- **Agent folder** (`~/Developer/AI/`): where agents create the documents
  you keep for a feature, a story or an investigation (research, handovers,
  PRDs, plans).
- **Agent temp folder** (`~/Developer/AI/_tmp/`): temporary files for agents
  and skills. Everything in it is ephemeral and may be discarded at any
  time, so keep nothing there you still need; delete what you put there when
  the task ends.
  - Use `/tmp` only when a file must live there (a Unix socket, a path macOS
    blocks).
- **Worktrees folder** (`~/Developer/Worktrees/`): git worktrees agents
  create for a PR, an investigation or similar, as `<repo>/<slug>/`, where
  `<slug>` is `pr-<NUMBER>` for a PR, else a short topic.
  Remove each with `git worktree remove` when the task ends.
- Create any of them with `mkdir -p` if missing. Add, change and delete files
  and folders anywhere under the Agent folder without asking.
