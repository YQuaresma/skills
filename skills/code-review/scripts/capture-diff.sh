#!/usr/bin/env bash
# Capture everything a review must read into one file, without touching the index.
# Usage: capture-diff.sh <base-ref> <out-file>
# Covers: commits since the merge-base, uncommitted edits to tracked files,
# and untracked files (shown as new files). Lock files, vendor/ and node_modules/ are left out.
# Exit codes: 0 ok, 2 bad ref, 3 nothing to review.
set -eu

base=${1:?usage: capture-diff.sh <base-ref> <out-file>}
out=${2:?usage: capture-diff.sh <base-ref> <out-file>}

top=$(git rev-parse --show-toplevel)
cd "$top"

if ! git cat-file -e "$base^{commit}" 2>/dev/null; then
  printf 'bad ref: %s\n' "$base" >&2
  exit 2
fi

mb=$(git merge-base "$base" HEAD)

git diff "$mb" -- . \
  ':(exclude)*.lock' ':(exclude)*lock.json' \
  ':(exclude,glob)**/vendor/**' ':(exclude,glob)**/node_modules/**' > "$out"

untracked=""
while IFS= read -r -d '' f; do
  case "$f" in
    *.lock|*lock.json|vendor/*|*/vendor/*|node_modules/*|*/node_modules/*) continue ;;
  esac
  untracked="$untracked$f"$'\n'
  git diff --no-index -- /dev/null "$f" >> "$out" || true   # exit 1 just means "differs"
done < <(git ls-files -o --exclude-standard -z)

if [ ! -s "$out" ]; then
  rm -f "$out"
  printf "nothing to review between %s and the working tree\n" "$base" >&2
  exit 3
fi

short() { git log -1 --format=%h "$1"; }
printf 'base:        %s\n' "$base"
printf 'merge-base:  %s\n' "$(short "$mb")"
printf 'head:        %s\n' "$(short HEAD)"
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  printf 'uncommitted: yes (tracked edits are in the diff)\n'
else
  printf 'uncommitted: no\n'
fi
printf 'files:       %s\n' "$(grep -c '^diff --git' "$out")"
printf 'diff lines:  %s\n' "$(awk 'END { print NR }' "$out")"
printf 'excluded:    *.lock, *lock.json, vendor/, node_modules/\n'
printf 'commits:\n'
git log --oneline "$mb..HEAD" | awk '{ print "  " $0 }'
printf 'untracked (shown as new files):\n'
printf '%s' "$untracked" | awk '{ print "  " $0 }'
