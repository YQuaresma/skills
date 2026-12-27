---
name: branch-cleanup
description: Use when the user wants local branches pruned or deleted. Not for listing branches or deleting a named one.
---

# Branch Cleanup

`sys-branch.sh --delete-all` deletes the local branches whose work is already in the main branch. The script ships with this repository; `npx 'github:YQuaresma/skills#semver:*' install` links it into `~/bin`.

## Hard rules

- Always run it only when the user asked to prune or delete branches: a deleted branch can't be brought back, and `--delete-all` shows no list first.
- Never delete with `git branch -d` or `-D` yourself: the script checks that the work is safe before it deletes.
- Never delete a remote branch: the script only touches local ones.

## Procedure

1. **Delete.** Run `sys-branch.sh --delete-all`.
   - Done when you have reported how many branches were deleted and how many failed, plus the line about the default branch under the results (or "Nothing to delete").

## Gotchas

- `sys-branch.sh: command not found`: the skills were not installed with the installer, or `~/bin` is not on `PATH`. Say so and stop; the script is the only safe way to delete.
- Exit status 1 means a delete failed. Report it with the counts.
- If the default branch can't be brought up to date with `origin`, the script stops and deletes nothing: pass its message on.
- Branches that are not safe to delete get no line in the results. That is normal, not an error.
