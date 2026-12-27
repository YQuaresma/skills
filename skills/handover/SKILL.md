---
name: handover
description: Use when the user wants to pass work to a fresh session, or end this one with notes for the next.
argument-hint: "What will the next session be used for?"
disable-model-invocation: true
---

# Handover

Write one document that lets a new session carry on without this conversation. This session is left as it is. The user's arguments say what the next session is for; with none, it is for the next steps.

## Hard rules

- Never write a secret into the document, because it is kept and pasted into other sessions. Write a placeholder that says where to get it, such as `[REDACTED: $GITHUB_TOKEN]` or `[REDACTED: keychain item "x"]`.

## Steps

1. **Check the facts now; do not trust memory.**
   - In a repo, run `git rev-parse --show-toplevel`, `git status`, `git log --oneline -10`, and `git log --oneline @{u}..` for unpushed commits (with no upstream, compare against the base branch named in the conversation or the PR).
   - Run what you need to know what passes and what still runs.
   - Done when you have the repo state (or know there is no repo) and a result, or "not run", for each check.
2. **Pick the file.**
   - Path: `<slug>/handover-<slug>.md` in the Agent folder, the slug being the topic in lowercase words joined by hyphens. When the work belongs to a feature or a story, use that feature's folder name or the `[STORY-ID]`, so the handover sits next to its PRD or plan.
   - When that file exists and is not an earlier handover of this work, use `<slug>/handover-<slug>-<repo>.md`, then `-2`, `-3`.
   - Done when the path is free or is this work's own earlier handover.
3. **Write it** with the template below, most useful for the next session's purpose first inside each section.
   - Refer to lasting things (repo files, Agent folder documents, URLs, commit SHAs) by path or link. Copy in the content of anything a fresh session may not be able to open (the Agent temp folder, and in omp `local://`, `agent://` and `history://` links).
   - Leave out personal data the work does not need.
   - For a skill the next agent should use, write ``load the `<name>` skill``. For a skill missing from your own list, read its `SKILL.md` (`skill://<name>` in omp, otherwise the file in your skills folder) to confirm it exists and sets `disable-model-invocation: true`, then write `` ask the user to run `<name>` ``.
   - Done when every heading is filled or says "none".
4. **Read it as a stranger.**
   - Check that "Start here" alone tells a newcomer what to do first, and scan the file for tokens, keys, passwords and URLs with credentials.
   - Done when both checks pass.
5. **Reply** with a short summary, ending on one line the user can paste: `Read <absolute path> and continue the work.`
   - Done when that line is the last of your reply.

## Template

```markdown
# Handover: <topic>

## Start here
<The next session's purpose, then the first action to take.>

## Why this work exists
<The goal, in two or three sentences.>

## Where things stand
<Finished, under way, blocked. Name each file as absolute path with done, partial or not started.>

## Repo
<Absolute path of the repo or worktree, branch, base branch, last commit SHA, unpushed commits, uncommitted files and whether each belongs to this work. "Not in a repo" if so.>

## Checks
<Each check: command, result. Then what is unchecked, failing or still running.>

## Choices made
<Each choice and its reason.>

## Tried and dropped
<What failed and why, so nobody repeats it.>

## Limits and waiting approvals
<What the user said not to do or to prefer; approvals still pending.>

## Open questions

## Then
<Next steps after the first action, in order.>

## Skills to use
```

## Gotchas

- A path under the Agent temp folder may be gone by the time the next session starts; copy needed content into the handover.
- A branch with no upstream makes `git log @{u}..` fail; fall back to the base branch rather than reporting "no unpushed commits".
