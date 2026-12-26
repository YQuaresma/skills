---
name: code-commit
description: Use when committing changes: a plain commit, a commit followed by a push, or a commit that a hook rejects. Not for a push or PR on its own.
---

# Code Commit

## Hard rules

- Never stage with `git add -A` or `git add .`: they pick up secrets and unrelated edits. Name the files or hunks.
- Never change a commit that is already pushed: others may have it. Make a new commit. Change an unpushed one only when the user asks.
- Never pass `--no-verify`: the hooks catch secrets.
- Always stop after the commit unless the user also asked to push: a push can't be undone.
- Always check the signature of the commit you just made: `git log` shows signed and unsigned commits the same way.

## Steps

1. **Check the ground and read the diff.** Run these together and read all the output:

   ```bash
   git branch --show-current
   git symbolic-ref --short refs/remotes/origin/HEAD   # the default branch
   git config commit.gpgsign; git config user.signingkey
   git status --short
   git log --oneline -20
   git diff HEAD --stat
   git diff HEAD
   ```

   - On `main`, `master`, `develop` or the default branch: stop, propose a branch name, wait for approval. Stage nothing.
     - Exception: a repo with no commits yet. Its first commit goes on its branch.
   - Signing is set up when `commit.gpgsign` is `true` and `user.signingkey` has a value.
     - If not, propose committing unsigned and wait for a yes: the identity may be wrong for this repo.
   - Something is already staged: propose leaving it out and unstaging it, and wait for a yes.
   - Read the diff and the names of untracked files for:
     - secrets and debug output
     - generated files and stray deletions
   - Leave out whatever should not ship.
   - If what is left holds two kinds of change, plan one commit for each:
     - a fix and a rename
     - a feature and its config
     - logic and formatting
   - Done when the branch is allowed, signing is set up (or the user accepted unsigned), and you have a list of commits, each with its files and a one-line description.
2. **Commit and check the signature.** Write each message from its part of the diff, using the format below. Then run one command for all the commits, in order:

   ```bash
   git add a b && git diff --cached --check && git commit -m "subject" \
     && git add c && git diff --cached --check && git commit -m "subject" \
     && git log -n 2 --pretty="%h %G? %GK %s"
   ```

   - Stage with `git add <path>`. For hunks (`git add -p`) or a large diff, stage in its own call, then commit.
   - The chain stops at a failing `--check` or a rejecting hook, so no later commit runs and no stale signature is read: report the output, fix the cause, and rerun only the commits not yet made. The failed commit's files stay staged.
   - Read each verdict:
     - `G` passes.
     - `B` is a bad signature: stop and investigate.
     - Any other letter is not verified: report it, and leave the commit alone unless the user asks for a fix.
     - `N` after the user accepted an unsigned commit is expected: say the commit is unsigned.
   - Report one line per commit: hash, subject, and the verdict.
     - Pass: "signature verified (`G`, key `<id>`)". Failure: the letter.
     - If the key id differs from `user.signingkey`, name both.
   - Done when each subject starts with a type from the list and meets the subject rules below, and the report is shown.

## Message format

Conventional Commits 1.0.0:

```
<type>[(scope)][!]: <description>

[body]

[footer]
```

Types: `feat`, `fix`, `perf`, `refactor`, `test`, `docs`, `style`, `build`, `ci`, `chore`, `revert`. Pick by what the change does for the user of the code.

- Subject:
  - lowercase and imperative, with no final period
  - under about 72 characters
- Scope: as the log spells it.
- Breaking change: mark it with `!`.
  - Add a `BREAKING CHANGE:` footer only when readers need to know what to do.

```
feat(auth)!: require MFA for admin accounts

BREAKING CHANGE: admin sessions opened before this release are ended
```

## Body

Add a body only when a reader of the diff would still ask why. Good content:

- the reason for this approach
- what you tried and dropped
- a hidden constraint

Write:

- one to three plain sentences
- nothing the diff already shows

Needing bullets means you have several commits.

```
fix(bin): keep `la` from eating the path after --icons

The alias passed --icons without a value, so a path that followed was read as
the flag's value and the listing came back empty.

Verified: `la /tmp/x t` lists `t`.
```

## Gotchas

- In omp, use eval's `commit` namespace instead of the chained command in step 2, and `await d.diff()` for the diff checks.
- A new repo has no commits: `git log` and `git diff HEAD` fail, and every file shows as `??`.
  - read the files `git status --short` lists instead of the diff
  - there are no scopes to copy, so pick the area yourself
- The `symbolic-ref` line prints nothing:
  - run `git remote set-head origin --auto` and retry
  - with no origin, only `main`, `master` and `develop` count as protected
- A hook flags a false positive: ask before adding it to `.gitleaksignore`.
- Verdict `N` is not a pass: report it.
  - It means the commit is unsigned, or git can't verify it.
  - With SSH signing (`git config gpg.format` prints `ssh`), git can verify only if `gpg.ssh.allowedSignersFile` points at a real file.
