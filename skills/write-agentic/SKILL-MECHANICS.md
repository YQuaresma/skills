# Skill mechanics

Extra facts that apply only when the document is a skill. Skills may run in omp, Claude Code or Codex. General craft is in [`SKILL.md`](SKILL.md).

Contents: Layout on disk · Template · Frontmatter · Extra files · Who starts a skill · Output locations · Cross-references · Harness notes

## Layout on disk

- Skills sit one level deep: `skills/<name>/SKILL.md`. Deeper nesting is not scanned.
- Other harnesses can read the same files if their skills folder is a symlink to this one (for example `~/.claude/skills`).
- `synced/` and `.system/` here are vendor packs written by other tools. Leave them alone.
- Optional inside a skill: more `.md` files, `scripts/`, `agents/openai.yaml`.

## Template

```markdown
---
name: renaming-dotfiles
description: Use when the user asks to rename or move a tracked dotfile, or a symlink points at a missing target.
---

# Renaming Dotfiles

## Hard rules

- Never delete the old path before the new link resolves: the shell may be using it.

## Steps

1. **Find every reference.**
   - Done when `rg` for the old path returns only the lines you intend to change.
2. **Move and relink.**
   - Done when `ls -l` shows the link resolving.

## Gotchas

- A fact that goes against a sensible guess.
```

And `agents/openai.yaml`:

```yaml
interface:
  display_name: "Renaming Dotfiles"
  short_description: "Rename or move a tracked dotfile"
```

## Frontmatter

| Field | Rule |
|---|---|
| `name` | Required; equals the folder name; lowercase letters, digits, hyphens. |
| `description` | Required; starts "Use when …"; cases only, no steps; third person; short. Wording: Signposts in `SKILL.md`. |
| `disable-model-invocation` | `true` hides the skill from the agent; only the user starts it. |
| `argument-hint` | Optional text shown when the user starts it. |
| `author` | Optional; a skill may copy it into documents it writes. |

- Write placeholders in a description as `[STORY-ID]`, not `<id>`: angle brackets may be escaped.
- Invalid YAML can leave the body loaded with no description, so the agent never starts the skill itself while typing its name still works.
- Every skill also has `agents/openai.yaml` for Codex: `interface.display_name`, `interface.short_description`, optional `interface.default_prompt` (one line, `Use $<name> to …`), and `policy.allow_implicit_invocation`. Set that to `false` exactly when `disable-model-invocation` is `true`; they are not synced, so change both together.

## Extra files

- Keep them inside the skill's folder. One exception: a file shared by two skills lives in one of them, and the other links it twice, by relative path (`../<owner>/<FILE>.md`) and as `skill://<owner>/<FILE>.md`.
- Link each from `SKILL.md` with the case that calls for it ("if the upload fails, read `ERRORS.md`"). A file reachable only through another extra file may be skimmed.
- A reference file over about 100 lines gets a contents line at the top.
- Keep `SKILL.md` itself short, well under 500 lines.

## Who starts a skill

- **Agent-startable** (default): the description is always in view, so the agent and other skills can load it. Cost: attention every turn.
- **User-only** (`disable-model-invocation: true`): no attention cost; the user must remember the name.
- Choose agent-startable only when the agent or another skill must reach it unprompted. Splitting a skill in two for that adds one more always-visible description; do it for a trigger you really use.
- Two user-only skills share facts through a plain file both link, not through a third skill.
- Write every skill as if no agent will be able to start a user-only one.

## Output locations

- Documents a skill makes for the user go in the Agent folder, or in the repo if they belong to it (a glossary, ADRs).
- Scratch goes in the Agent temp folder; worktrees in the Worktrees folder.
- Use these names, never paths; their locations are set in `~/.agents/AGENTS.md`.

## Cross-references

- Agent-startable skill: ``load the `<name>` skill``, worded the same everywhere.
- User-only skill: tell the agent to ask the user to run it.
- Another skill's terms: say so in one line and name the skill; do not link into its files or section numbers.
- A subagent gets none of its parent's reads: name the skill in its task so it loads it.
- Many user-only skills? One user-only router skill can list them and when to use each.

## Harness notes

- Descriptions: some harnesses may shorten long skill lists, so keep them short with the key word first. [UNVERIFIED which ones, and how.]
