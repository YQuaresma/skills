# Stories template

Copy this shape into `plan/STORIES.md`: the same sections in the same order, and the same table columns. Drop the Streams section, the Stream column and the stream diagram when the plan has no Streams. Drop an area's group when it has no stories.

````markdown
# [<ACRONYM>] <Project name>: Technical Stories

Status: draft, not yet in the tracker
Repos: `<repo-1>`, `<repo-2>`
Plan: [`PLAN.md`](./PLAN.md) · PRD: [`PRD.md`](../PRD.md)

## Areas

<The PRD's area table: Area | Owns.>

## Shared rules

- <Rule that holds for every story, with the decision it comes from (D-n).>

## Dependency graph

```mermaid
flowchart TD
    subgraph P1[Phase 1]
        DRY-01[DRY-01 LIB split planner from executor]
    end
    subgraph P2[Phase 2]
        DRY-02[DRY-02 CLI add dry-run flag]
    end
    DRY-01 -->|P1 exit| DRY-02
```

## Streams

<One sentence: how many streams and where they meet.>

| Stream | Stories | Owns |
|---|---|---|
| A: <name> | <IDs> | <what it owns> |

Handoffs:
- **<ID>** (stream A) frees <IDs> (stream B). <What stream B does until then.>

```mermaid
flowchart LR
    subgraph A[Stream A: name]
        DRY-01
    end
    subgraph B[Stream B: name]
        DRY-02
    end
    DRY-01 -->|handoff| DRY-02
```

## Index

Status is one of: todo, doing, review, done.

| Status | Story | Stream | Area | Phase | Blocked by | Summary |
|---|---|---|---|---|---|---|
| todo | DRY-01 | A | LIB | 1 | None | [DRY-01] [LIB] - Split planner from executor |

## Stories: <AREA CODE>

### [DRY-01] [LIB] - Split planner from executor

Phase: 1
Blocked by: None (can start immediately)
Flag: `<flag key>` (only when the story introduces or gates on a flag)

**Capability.** As a maintainer, I can ask the sync planner what it would do and get the list of actions back without anything being written.

**Acceptance criteria**
- Given a config, `plan()` returns the same actions the old `apply()` performed, in the same order.
- Calling `plan()` creates, changes and deletes nothing on disk.

**Not in this story**
- The `--dry-run` command-line flag and its printed output (DRY-02).
````
