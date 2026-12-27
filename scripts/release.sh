#!/bin/sh
# Cut a release: tag the tip of the branch as vMAJOR.MINOR.PATCH and push the
# tag. The GitHub release itself is created by .github/workflows/release.yml.
# Maintainer tool; installs never run it. package.json carries no real version:
# the git tag is the version.
#
#   scripts/release.sh patch|minor|major|vX.Y.Z [--dry-run] [--yes]
#
# Requires: on the release branch (default main), clean tree, in sync with
# origin.
# Env: SKILLS_BRANCH (default main)
set -eu

branch=${SKILLS_BRANCH:-main}
bump=${1:-}
dry=0; yes=0
[ $# -gt 0 ] && shift
for arg in "$@"; do
  case $arg in
    --dry-run) dry=1 ;;
    --yes|-y) yes=1 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done
[ -n "$bump" ] || { sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

cd "$(dirname "$0")/.."
git fetch --quiet --tags origin "$branch"

[ "$(git branch --show-current)" = "$branch" ] || { echo "release: switch to $branch first" >&2; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "release: working tree is not clean" >&2; exit 1; }
[ "$(git rev-parse HEAD)" = "$(git rev-parse FETCH_HEAD)" ] || { echo "release: $branch is not in sync with origin/$branch" >&2; exit 1; }

last=$(git tag --list 'v[0-9]*.[0-9]*.[0-9]*' --sort=-v:refname | head -n 1)
case $bump in
  v[0-9]*.[0-9]*.[0-9]*) next=$bump ;;
  major|minor|patch)
    base=${last:-v0.0.0}; base=${base#v}
    major=${base%%.*}; rest=${base#*.}; minor=${rest%%.*}; patch=${rest#*.}
    case $bump in
      major) next=v$((major + 1)).0.0 ;;
      minor) next=v$major.$((minor + 1)).0 ;;
      patch) next=v$major.$minor.$((patch + 1)) ;;
    esac
    ;;
  *) echo "release: expected patch, minor, major or vX.Y.Z" >&2; exit 2 ;;
esac

if git rev-parse --verify --quiet "refs/tags/$next" >/dev/null; then
  echo "release: $next already exists" >&2; exit 1
fi
if [ -n "$last" ] && [ "$(git rev-parse "$last^{commit}")" = "$(git rev-parse HEAD)" ]; then
  echo "release: nothing new since $last" >&2; exit 1
fi

echo "Release ${last:+$last -> }$next at $(git rev-parse --short HEAD):"
git log --oneline "${last:+$last..}HEAD"
[ "$dry" = 0 ] || { echo "(dry run, nothing changed)"; exit 0; }

if [ "$yes" = 0 ]; then
  printf 'Tag and push %s? [y/N] ' "$next"
  read -r answer
  case $answer in [Yy]*) ;; *) echo "aborted"; exit 1 ;; esac
fi

git tag -a "$next" -m "$next"
git push origin "$next"
echo "Pushed $next; the release workflow creates the GitHub release."
