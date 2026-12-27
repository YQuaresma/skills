---
name: pull-request
description: Use when the user asks to open, update or merge a pull request. Not for a plain commit or push.
---

# Pull Request

Two jobs, picked from the request. Both use `gh`, the GitHub CLI, installed and signed in (`gh auth status`).

- **Publish:** open a PR, or push more commits to an open one.
- **Merge:** squash-merge a PR.

## Hard rules

- Never commit or push before the user has agreed: a push can't be quietly taken back.
  - Agreement is the plan from [Publish step 2](#publish), or a request to update an open PR.
- Never rebase or force-push unless the user asks for that: it rewrites history others may have pulled. Bring the base in with a merge.
- Always merge with `--squash`, without asking which kind: one commit per PR keeps the history readable.
- Never pass `--delete-branch`: it deletes the local and the remote branch, which may still hold work. Use it only when the user asks.

## Publish

1. **Survey.** Run these together, read-only apart from the fetch:

   ```bash
   git fetch origin
   git branch --show-current
   git status --short
   gh pr list --head "$(git branch --show-current)" --state all --json number,state,baseRefName,title
   git log --oneline "$(git symbolic-ref --short refs/remotes/origin/HEAD)..HEAD"
   ```

   - On `main`, `master`, `develop` or the default branch: propose a branch name and wait for approval before moving any changes.
   - Base:
     - the open PR's base
     - else the one the user names
     - else the default branch
     - for any base but the default, rerun the `git log` against it
   - A merged or closed PR for this branch: stop and propose a new branch name. A new PR from this branch would repeat commits the base already has.
   - `gh` doesn't work: say so and ask whether a PR exists.
   - Done when you know the branch, its PR state (none, open, merged or closed), the base, and what is uncommitted or unpushed.
2. **Show the plan.** One message, with only what applies:
   - The commits you will make for uncommitted files, each with its message.
     - Offer to leave out a file that looks unrelated.
   - For a new PR, the title and body (see [Title and body](#title-and-body)), taken from the commit log.
     - If the log doesn't say why, ask for the reason in the same message.
   - For an open PR, a new title or body only if the old one is now wrong (`gh pr edit <n> --title '<title>' --body-file -`).
   - The base, when it isn't obvious (stacked PRs, release branches).
   - That the branch will be pushed, after merging the base in if it is behind.
   - No plan is needed for an open PR with a clean tree and commits that are already local: the request to update it is the go-ahead.
   - Done when the user has agreed.
     - If they refuse the commits, stop.
     - Files they chose to leave out don't block the PR.
3. **Land it and open the PR.** Commit the agreed files with the [`code-commit`](../code-commit/SKILL.md) skill. Then run one command:

   ```bash
   git fetch origin && git merge origin/<base> && git push -u origin <branch> \
     && gh pr create --base <base> --title '<title>' --body-file - <<'EOF'
   <body>
   EOF
   ```

   - Leave out the `gh pr create` part for a PR that is already open.
   - `git merge` does nothing when the branch is already up to date, so run it every time.
   - The chain stops at the first failure, so nothing after it runs:
     - merge conflicts: load the [`merge-conflicts`](../merge-conflicts/SKILL.md) skill, and if one can't be resolved, stop and leave the PR as it was
     - a rejected push: stop and report it
   - Report:
     - the URL, and whether the PR is new or was already open
     - the title and the base
     - what you committed and pushed
   - Done when nothing agreed is left uncommitted, the push worked, `gh` printed the URL (or the PR was already open), and the report is shown.

## Merge

Takes a PR number or branch, from any branch.

1. **Check the PR.** Read its state in one call, then its checks:

   ```bash
   gh pr view <pr> --json state,isDraft,mergeable,reviewDecision,headRefOid,title,body,url
   gh pr checks <pr>
   ```

   - Stop and report with the URL when the PR:
     - is a draft
     - has failing or pending checks (`gh pr checks` exits 8 while pending)
     - has `reviewDecision` `CHANGES_REQUESTED`
   - `mergeable` is `CONFLICTING`:
     - check out the PR's branch and run [Publish step 3](#publish), which is a push, so show it and get a yes first
     - then start again
   - Done when the PR is open, not a draft, mergeable, its checks pass and the review doesn't block it.
2. **Preview.** Show the squash commit: the PR title as the subject, and its body.
   - If the title breaks the [Title rules](#title-and-body), propose a fixed one and wait.
   - Done when the subject and body are shown, and any fix is agreed.
3. **Merge** with the head you previewed, so a later push can't slip in:

   ```bash
   gh pr merge <pr> --squash --match-head-commit <headRefOid> \
     --subject '<title>' --body-file - <<'EOF'
   <body>
   EOF
   gh pr view <pr> --json state
   ```

   - Done when the state says `MERGED`, and you have told the user:
     - the PR was squash-merged
     - both branches still exist

## Title and body

- **Title:** a commit subject in the [`code-commit`](../code-commit/SKILL.md) format.
  - One type per PR. A PR that mixes unrelated types is two PRs.
  - A single-commit PR can reuse that commit's subject.
- **Body:** up to three parts, each left out when empty, separated by blank lines:
  1. the reason: one or two sentences on the problem, not on what the diff touched
  2. `Checked:` what you ran and saw, or `Checked: nothing run.`
  3. trailers: `Closes #123` or `Refs #123`, and `BREAKING CHANGE: <what now fails>`
- Write plain sentences, with no headings, lists, file names or pasted output.
  - A body that needs more means the PR is too big.

```
Re-running the installer replaced real dotfiles with links to a clone path
that no longer existed.

Checked: ran install.sh twice in a sandbox $HOME; no dangling links.

Closes #42
```

## Gotchas

- `gh pr checks` exits 1 and prints "no checks reported" when the repo has none. Treat that as passing.
- A repo with a merge queue, or required checks still running:
  - `gh pr merge` queues the PR or turns on auto-merge instead of merging at once
  - report that state, not "merged"
- `gh pr list --head` takes a branch name only, not `owner:branch`.
- Pass bodies through a quoted heredoc (`<<'EOF'`) and titles in single quotes, so the shell leaves backticks and `$` alone.
