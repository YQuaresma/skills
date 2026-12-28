# Contributing

Notes for working on this repository. They are not part of any skill: skills stay free of references to this repo so others can copy them.

## Changes

- Change skills, `AGENTS.md` and `RULES.md` through a pull request, never directly on `main`.
- `AGENTS.md` and `RULES.md` are linked into `~/.agents` by `bin/cli.js`, so they apply to every project. Keep rules for this repository only out of them; put them here.
- `RULES.md` mirrors the Rules section of `AGENTS.md` by hand. Change both together.
- Before editing a skill, read [`skills/write-agentic/SKILL.md`](skills/write-agentic/SKILL.md).

## Install and links

What gets linked where, and the environment variables, are in the [README](README.md#install) and `bin/cli.js`.

## Releases

The maintainer runs `scripts/release.sh patch|minor|major|vX.Y.Z` (see the header of the script for options). It tags `main` as `vMAJOR.MINOR.PATCH` and pushes the tag; `.github/workflows/release.yml` then creates the GitHub release. `package.json` carries no real version: the tag is the version.
