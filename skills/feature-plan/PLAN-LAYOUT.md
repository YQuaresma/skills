# Plan layout

`plan/` holds an index, `PLAN.md`, which a reviewer reads first, and four companion files that each own one concern. Other skills find the files by these names.

```text
<feature-slug>/plan/
  PLAN.md
  01-live-record.md
  02-phases.md
  03-release.md
  04-coverage.md
```

## `PLAN.md`

Title: `# [<ACRONYM>] <Project name>: Plan`. It holds no decisions; it links to the live record. Sections:

- **Status**: draft, in review or approved, plus the date.
- **Baseline**: repo | default branch | commit inspected | role.
- **Scope**: copied from the PRD.
- **Changes per repo**: repo | what changes there.
- **Reading order**: one line per companion file, linked.
- **Change map**: a Mermaid graph with every change ID from the PRD's To build, edges for "needs".
- **Streams**: only when work is split. Table of stream | change IDs | owns, then the handoffs. `feature-stories` draws its stream diagram from this.
- **Phase order**: the phases in sequence, each stopping at its exit check.

## `01-live-record.md`

The one place that tracks where each decision, risk and question stands. The PRD's copies are a frozen snapshot, so when the two differ this file wins; every other file links here instead of restating. Rows keep their PRD IDs; new rows continue the numbering.

- **Decided**: `D-n`, the choice, why, and the PRD row it came from.
- **Open decisions**: `Q-n`, who owns it (a person's call, or a peer investigation), what unblocks it, and the phase that must not start before it is settled.
- **Risks and unknowns**: `R-n`, impact, handling.

## `02-phases.md`

One block per phase, `P1`, `P2`, ... Other documents cite a phase's exit check as `P1 exit`, `P2 exit`:

```markdown
## P1: <name>
Delivers: LIB-1, CLI-1
Needs: none
Steps: <behaviour to build, naming components and IDs>
Exit check: AC-1, AC-2; `<validation command>`; tests at the PRD's seams
```

## `03-release.md`

Deploy order across repos, flag rollout, what to watch after each step, rollback, and the checks that make the feature releasable.

## `04-coverage.md`

Three tables that prove nothing was dropped: acceptance criterion to phase, change ID to phase (and stream), repo to phases.

## Example

For a `--dry-run` flag on a sync command with areas `LIB` and `CLI`:

```markdown
## P1: Planner without side effects
Delivers: LIB-1
Needs: none
Steps: split the planner from the executor; planner returns actions only.
Exit check: AC-3; `npm test -- planner`; planner tests at the `plan()` seam

## P2: Flag and output
Delivers: CLI-1
Needs: P1
Steps: parse `--dry-run`, print actions, skip the executor.
Exit check: AC-1, AC-2; `npm run check`
```
