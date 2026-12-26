# Glossary and context map layout

## `CONTEXT.md`

A title, one sentence on what the context is for, then one table per cluster of related words.

```md
# Dotfiles installer

Links a set of config modules into `$HOME` for one machine.

## Modules and machines

| Term | Meaning | Say instead of | In code |
|---|---|---|---|
| Module | A folder of config files that install together, such as `zsh` or `git`. | package, plugin | `modules/<name>/` |
| Profile | The list of modules one machine installs. | role, preset | `profiles/<host>.txt` |
| Link | A symlink from `$HOME` to a file inside a module. | shortcut | `link_file()` |

## Installing

| Term | Meaning | Say instead of | In code |
|---|---|---|---|
| Overlay | A module file that replaces the same file from an earlier module in the profile. | override | `--overlay` flag |
```

Columns:

- **Term**: the one word the project uses. Capitalise it in the table only.
- **Meaning**: one sentence saying what the thing is, not what it does.
- **Say instead of**: words people reach for that the project does not use. Leave it blank when there are none.
- **In code**: the name the term has in the code (a type, folder, flag or function), so a search finds it. Leave it blank when nothing in the code is named after it.

Rules:

- Choose one word per idea. A second word for the same idea belongs in "Say instead of".
- Add only words with a project-specific meaning; plain programming words (retry, timeout, exception) stay out.
- Split into several tables when there are about eight or more terms, one table per cluster.
- When a meaning changes, edit the row; do not keep the old one.

## `CONTEXT-MAP.md`

Used only in a repo with several contexts. Put it at the repo root (or beside the other files in the Agent folder when there is no repo). It says where each context lives and what passes between them.

```md
# Context map

| Context | Lives in | Owns |
|---|---|---|
| Ingest | `services/ingest/` | pulling raw feeds and storing them as items |
| Scheduler | `services/scheduler/` | deciding which jobs run when |
| Notifier | `services/notifier/` | sending alerts to people |

## Hand-offs

- Ingest → Scheduler: a stored item triggers a job, passed as an `ItemStored` message.
- Scheduler → Notifier: a failed job sends a `JobFailed` message.
- Ingest and Notifier both use the `FeedId` type from `shared/ids.py`.
```

Each hand-off line names the direction, what crosses, and in what form. A context that never talks to another needs no line.
