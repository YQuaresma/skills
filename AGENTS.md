# Agent Instructions

Agent rules for every project. A project's own `AGENTS.md`/`CLAUDE.md` wins
on conventions; the Rules and Details below always apply.

## Rules

Source of truth for this list; `RULES.md` in this repo mirrors it by hand, and
omp re-sends that file every turn. Details holds what is not mirrored.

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

## Details

Not mirrored into `RULES.md`: they apply rarely, or a skill or omp already
enforces them.

- Before creating a PR, agree on its title, description and base branch.
  Merge only as a squash merge (`pull-request` skill).
- Project docs (CONTEXT.md, ADRs): where the repo already has them, follow its
  structure (location, naming, numbering, format) and add new ones there; if
  it has none, create them in the repo. Only with no repo yet, create them in
  `<feature-slug>/` in the Agent folder and move them into the repo once it
  exists (`domain-language` skill).
- Subagents you spawn follow these rules; put the ones their task needs in
  the task (omp passes `RULES.md` to its subagents itself).
- A repo's agent rules live only in its `AGENTS.md`. Give every repo you own a
  `CLAUDE.md` that holds just `@AGENTS.md`, so Claude Code loads it in every
  version; never put rules in `CLAUDE.md`, `GEMINI.md` or similar.
- Before writing code, find how the repo already solves the same problem
  (naming, structure, error handling, tests, libraries) and follow it.
  Introduce a new pattern, library or layer only when asked, or when the
  existing one cannot do the job; then say so before writing it. Fix a bug or
  add a feature in the style of the surrounding code, even where you would
  write it differently, and leave unrelated code as it is (omp already
  enforces this).
- When you ask the user a multiple-choice question, ask from the session the
  user is talking to, not from a subagent. Use the harness's question tool if
  it has one, within the questions and options it takes per call; with no
  tool, or one that fails or takes fewer questions than you have, send a
  numbered list in chat. Give each option a short label and one sentence on
  what it means, your pick first with "(Recommended)" after its label. Where
  the tool adds an "Other" option, that is the free-text answer; in chat,
  accept the user's own words.
- When a skill and these rules differ, follow the stricter. A skill may add
  steps to these rules but not loosen them.

## Writing documents for agents

Before editing a skill or an agent instructions file, read
`~/.agents/skills/write-agentic/SKILL.md`.
