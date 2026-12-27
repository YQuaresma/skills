---
name: merge-conflicts
description: Use when git stops with unmerged paths or conflict markers after a merge, rebase, cherry-pick or stash pop.
---

# Merge Conflicts

Sort the conflicted files by kind first, then treat each kind its own way. A file that is only formatting needs no thought; a migration needs the user.

## Hard rules

- Never run the operation's `--abort` (or `--skip`, or `git stash drop`) without the user's yes: abort throws away the resolutions so far, and Git keeps a stash after a conflict because it may be the only copy of those changes.
- Never commit or run `--continue` before the user has seen the per-file summary and said yes: after that the choices are in history.

## Procedure

1. **Take stock.** Run `git status`, `git diff --name-only --diff-filter=U` and `git status --short`. The short status gives each unmerged file a two-letter code: the first letter is our side, the second is theirs (`UU` both edited, `AA` both added, `DU` deleted on our side, `UD` deleted on theirs, `AU`/`UA` added on one side, `DD` deleted on both).
   - Done when you can name the operation, which branch or commit each side came from (see Which side is which), and list every unmerged path with its code.
2. **Sort the paths.** Put each into one kind:
   - **Guarded**: migrations, schema or data files, public API or user-visible contracts. A wrong pick breaks data or other consumers, so you leave these for the user.
   - **Generated**: lockfiles, build output, snapshots. You regenerate them, not merge them.
   - **One side gone**: `DU`, `UD`, `AU`, `UA`, `DD`, and binaries. You pick a whole version.
   - **Edited on both sides**: `UU` and `AA` text files. You merge them by reading.
   - Done when every path sits in exactly one kind.
3. **Resolve in this order:**
   1. *Edited on both sides.* Skip the reading for a purely mechanical file (formatting, import order, unrelated additions). For the rest, find why each side changed: `git log --merge -p -- <file>` lists the commits on both sides that touch it, and `git show :1:<file>` is the common ancestor (`:2:` ours, `:3:` theirs). Write one sentence per side. Keep both when they fit together. When they can't, keep the side that serves the goal of this merge and note the trade-off. When nothing decides, pick, mark it a judgement call and go on. Build the text only from lines that were on one of the two sides.
   2. *One side gone.* By the same rule keep one version with `git checkout --ours <file>` or `--theirs <file>`, or accept the deletion with `git rm <file>`.
   3. *Generated.* Resolve the manifest that drives the file (for instance `package.json`) first, then run the project's own command to rebuild it.
   4. *Guarded.* Leave unresolved and prepare the options for step 5.
   - Stage each resolved file, only the ones you resolved.
   - Done when the only unmerged paths left are guarded ones, `git diff --cached --check` is silent, and `git diff AUTO_MERGE` (in a merge) shows nothing you didn't mean to change.
4. **Run the project's checks.** Find them in its config (typically type check, tests, format) and fix what the merge broke. If a resolution changed a signature, type, constant or export, search for its other uses (`grep -rn <name> .`, or `rg <name>`): checks miss callers in untyped code such as shell scripts.
   - Done when every check passes, or you can show it already failed before the merge.
5. **Show and finish.** In one message give the per-file summary (which intent won, the trade-off, judgement calls first), plus each guarded file with its options and your pick, and ask to finish. Apply the answers, re-run step 4 for any file that changed, then finish the operation as the next section says.
   - Done when `git status` shows no operation in progress and nothing unmerged, and `git log -1 --pretty="%h %G? %GK"` shows `G` for a commit just made (report any other letter).

## Which side is which

- **Merge:** ours is your branch, theirs is the one merged in. Finish with `git commit --no-edit`.
- **Rebase:** swapped. Ours is what you rebase onto, theirs is your commit being replayed. Run steps 1 to 3 and 5 at every stop, finish each with `git rebase --continue`, and run step 4 once at the end, since middle commits may not build.
- **Cherry-pick:** the same swap as a rebase. Finish with `git cherry-pick --continue`.
- **Stash pop:** ours is the current branch, theirs is the stash. There is nothing to continue: Git leaves the stash in place, so offer `git stash drop` in step 5's message. Resolving with `git add` stages the files, which the stash had not; offer `git restore --staged <file>` to put them back as changes only.

## Gotchas

- `git checkout --ours` and `--theirs` fail with "does not have our/their version" when that side deleted the file. Use `git rm` or the other flag.
- `git checkout --conflict=diff3 <file>` shows the ancestor inside the markers but rebuilds the file and loses your edits. Use `git show :1:<file>`.
- Plain `git diff --check` goes quiet once files are staged. Use `git diff --cached --check`.
- In omp, eval's `commit` namespace refuses while a merge, rebase or cherry-pick is in progress. That is why each operation ends with Git's own command.
