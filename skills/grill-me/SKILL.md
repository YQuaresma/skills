---
name: grill-me
description: Use when the user says "grill me" or "stress-test this", or wants a plan, design or idea questioned before they act on it.
---

# Grill Me

Question the user's plan until both of you could explain it the same way and nothing in it rests on a guess. You ask; the user decides. Change nothing until the read-back at the end is confirmed.

## Steps

1. **Take stock before asking anything.**
   - Read the plan and whatever it touches (files, docs, config). Write a private list of every decision the plan needs that is not yet made, and mark which ones other decisions depend on.
   - Look facts up yourself in the repo, the docs or the machine instead of asking. For a slow lookup, start a background agent and carry on.
   - Done when each open decision is on your list and no item on it is a fact you could have looked up.
2. **Ask a batch.**
   - A batch is every open decision whose options do not change depending on another open decision. A decision that does depend on another waits for the next batch.
   - Keep a batch to about five questions. A longer batch goes in parts, most blocking first.
   - Put each question in the shape below. When the harness has a question tool, use it within its limits; otherwise write the questions in chat.
   - Done when the batch is sent and you are waiting for answers.
3. **Take the answers.**
   - An answer is a pick, or the user's own option. Record it.
   - `?` means "let's talk about this one". Treat it as no answer: respond to what they asked (compare two options, apply the deciding fact to their case, report what a lookup found), then offer the same or a sharper choice. Keep every other question in the batch on hold until that one is answered.
   - Done when every question in the batch has an answer, or the user has parked it knowingly.
4. **Repeat from step 2** with the decisions the answers unlocked, and any new ones they raised. Add to your list as the answers surface them.
   - Done when your list is empty.
5. **Read it back.**
   - Write the settled decisions in a short list, then the assumptions you made on the user's behalf, then anything parked.
   - Done when the user says the read-back matches their intent. Correct it and read it back again until they do.

## Question shape

```
**Q2. Where the cache lives**
The script runs once per shell start, so a cold lookup costs about 200 ms.

  a. ★ A file in `~/.cache/` — survives reboots, one more thing to invalidate.
  b. A shell variable exported by the parent — no cleanup, lost on every new terminal.
  c. No cache — simplest, and you pay the 200 ms each time.

Reply `2a`, your own idea, or `2?` to talk it over first.
```

- Give two to four options that exclude each other, each with its trade-off and when it fits this user's case.
- Mark your pick with ★ and list it first, with the reason in its line. When the honest answer is "it depends", name the deciding factor in every option.
- Number questions through the whole session so the user can answer by number.

## Gotchas

- Silence on a question is not an answer; ask again in the next batch.
- A fact you find can change the options of a pending question. Say what you found, and rewrite the question if it no longer fits.
- When the user wants glossary entries or ADRs as you go, load the `domain-language` skill and write them once a decision is settled.
