---
name: write-agentic
description: Use when creating or editing a skill, AGENTS.md, CLAUDE.md, or a doc they link to.
---

# Write Agentic Docs

Applies to anything an agent reads as instructions: a skill, an `AGENTS.md`, a doc one of them links to. Format differs; the craft is the same. Skill-only details (frontmatter, folders, harnesses) are in [`SKILL-MECHANICS.md`](SKILL-MECHANICS.md).

## Hard rules

- Never put a rule only in prose when breaking it is costly and a hook or script could enforce it: an agent can skip a line, not a hook.
- Never ship a new skill, or a fix for a behaviour the agent gets wrong, without running [`TESTING.md`](TESTING.md): an untested rule is a guess.
- Never edit a skill in `synced/` or `.system/`: the vendor tool overwrites them.

## Plain words

Write for a reader who has never met your vocabulary.

- Use everyday words. Swap a jargon sentence for the plain one it stands for.
  - Before: "Bulk tests verify imagined behavior and commit you to structure early."
  - After: "You are guessing at behavior you haven't seen, and you lock in a test shape before you know what the code needs."
- A coined or niche word is allowed when it saves many words. Define it in a few words at first use, then use that one word every time.

## Steps

1. **Pick the home.**
   - Needed in every session: one line in `AGENTS.md`.
   - A procedure used now and then: a skill.
   - Facts only some cases need: a separate file the main file links to.
   - Done when each case the material handles is listed and each part has a home.
2. **Write the signpost.** A signpost is the short always-visible line that names material kept elsewhere: a skill's `description`, or an `AGENTS.md` line linking a doc. See Signposts.
   - Done when it has one trigger per case, strongest word first, and says nothing about how the material goes.
3. **Check what goes wrong without it.** Run the baseline in [`TESTING.md`](TESTING.md).
   - Done when you hold a list of failures you saw, or you have said why none is needed (a typo fix).
4. **Write the body.** See Layout, Strictness, and Finishing lines.
   - Done when `## Hard rules` (if any) leads, every step ends on a `Done when`, and every known surprise is under `## Gotchas`.
5. **Trim.** Go through the review list below.
   - Done when every item holds and you can say what you cut.
6. **Test in a fresh session.** Follow the rest of [`TESTING.md`](TESTING.md).
   - Done when its closing condition holds.

## Review list

1. Each idea appears once.
2. Each sentence changes what the agent does compared with leaving it out; the rest is deleted whole.
3. Nothing is copied that a command, config file or folder listing would show.
4. Each step ends on something the agent can see.
5. Each "don't" is rewritten as what you want, unless it is a hard rule.
6. "Never" and "Always" appear only in hard rules.
7. Each question to the user is a proposal, and questions from the same moment share one message.
8. Each niche word is defined where first used.

## Gotchas

- A skill already read in a conversation stays as the old copy; edits show up only in a fresh session.
- When a rule is copied into more than one file (an `AGENTS.md` and a rules mirror), change every copy together.
- A repo's `CLAUDE.md` only imports `@AGENTS.md`. Write the content in `AGENTS.md`.
- A weak signpost hides good material. When the agent misses something important, reword the signpost before copying material into the main file.

## Signposts

Every always-visible line costs the agent attention each turn, and every doc you add costs you memory of it. Material behind a signpost costs one line of the first and none of the second.

- Name **cases**: distinct situations that should send the agent to the material. Three phrasings of one situation are one case.
- Never summarise the steps in a description: the agent may follow the summary and skip the skill.
- Put the strongest trigger word first; long lists may be shortened to their opening words.
- If it fires on near-misses (requests sharing its words but needing something else), add a clause saying what it does not cover.
- Skip anything the material states itself.

## Layout

A document holds **procedure** (what to do, in order) and **facts** (rules and lookups). Place by how soon the agent needs it:

1. Procedure first, in the main file.
2. Short facts next, in the main file, as a flat list.
3. Facts only some cases need: another file, linked with the case that calls for it.

- Keep procedure and facts apart; facts buried in steps get applied by luck.
- Standing rules go at the top and are worded as standing ("run the tests after each edit"): a skill is read once, and in some harnesses only its opening survives context compaction.
- Keep one idea under one heading.
- Shorten by moving facts out or splitting by case, not by squeezing prose.
- Add a **Gotchas** list: facts that go against a sensible guess ("`/health` returns 200 while the database is down; use `/ready`"). Each time you correct the agent about something it could not have known, add a line.
- When the output has a fixed shape, give a template or short example. Agents copy a shape far more reliably than they follow a description of one.

## Strictness

Match tightness to how easily the step breaks:

- **Fragile or order-bound** (migration, release): exact command, run as written.
- **Many routes work** (review, design): say what to look for; leave the route.
- **Several tools fit:** one default, plus the one case for another ("use `rg`; use `ast-grep` when matching syntax, not text").
- **Mechanical and repeated** (parsing, validating output): a script, with a line saying run it or read it. A script runs without filling context and gives the same answer each time.

**Hard rules** are for actions that cannot be undone or that leak (push, delete, overwrite, expose a secret):

- A `## Hard rules` list before the steps, about five lines; if everything is hard, nothing is.
- Next heading directly after it, so nothing else reads as one.
- Each line starts with Never or Always and gives its reason: "Never force-push: it rewrites history others may have pulled."
- State each once, there. Steps that touch it simply do the safe thing.

**Questions to the user** stop the agent until answered.

- Propose: give your pick so "yes" suffices ("I'll name the branch `feat/x`. OK?").
- Put every decision from the same moment in one message.
- Ask only what tools, the repo and the docs cannot answer.

## Finishing lines

End each step with `Done when …`: what the agent will see when the step is finished.

- Make it decidable. "Once you understand it" lets the agent hurry on to the next step; "each failing test names the line it fails on" does not.
- Make it demanding. "Every changed module accounted for" makes the agent dig; "list the changes" does not.
- If agents still rush a fuzzy step, hide the later steps: put them in a separate file or subagent task. Loading another skill in the same session does not hide them.

## Wording that works

- Prefer one well-known short word, used identically each time, over a paragraph. Define it once. Example: write "fast, repeatable, no network" once as _tight_, then "a tight loop".
- A negative instruction plants what it forbids. Write the behaviour you want ("keep comments to one line").
- Prefer a strong verb to a weak one: "dig into" over "be thorough".

## Keeping it lean

- Link to what can be looked up (`package.json` scripts, config, `--help`, folder layout) rather than restating it; a restated copy goes stale and then misleads. Write only what looking cannot show: unwritten habits, reasons, traps.
- Adding feels safe and removing feels risky, so docs only grow. At each edit, ask of the old lines near yours whether they still change behaviour, and delete those that do not.
