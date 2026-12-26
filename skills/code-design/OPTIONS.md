# Compare interface options

Use when one module needs an interface and the first idea may not be the best. Ousterhout's advice (_A Philosophy of Software Design_, the chapter on trying a second design) is to sketch at least two very different designs before choosing; this flow gets several in parallel. Words are defined in [SKILL.md](SKILL.md).

## Hard rules

- Always make design subagents read-only: parallel agents writing to one tree overwrite each other, and a design needs no code on disk.

## Steps

## 1. Write the brief

One shared brief, posted to the user as well:

- What the module must do, and what must stay out of it.
- The three sample calls from "Shape an interface" in SKILL.md (write them now if they don't exist yet).
- What it depends on, and for each dependency whether a test can run the real thing or needs a stand-in (see "Testing across a seam" in SKILL.md).
- The one change you think is most likely next (a new backend, a new input format), so each design can be judged against it.
- Done when the brief is posted. Go on to step 2 without waiting; the user reads while the designs are made.

## 2. Get the designs

Start at least three read-only subagents together (the `task` tool in omp, a general subagent in Claude Code). Without subagents, write the designs one after another yourself. Each gets the brief, the file paths, and the path of `CONTEXT.md` if one exists so names agree. Tell each to load `code-design` only for the vocabulary. Each takes a different **shape**, because shapes differ more than goals do:

1. **One function:** a single entry point whose arguments describe the whole job.
2. **A handle with a lifecycle:** create it, call methods on it, close it. State lives inside.
3. **Data in, data out:** a pure core that takes plain values and returns a plan or result; the effects run at the edge.
4. **Declarative:** the caller supplies a description (a config, a rule table) and the module acts on it. Use this one when the job varies mostly by data.

Each returns, in this order: the interface as code, the three sample calls written against it, what stays hidden, how a test reaches it, and the place where the shape strains.

Done when every design has all five parts. A design that dodges the sample calls is sent back once.

## 3. Compare and recommend

Put all designs in one message, then a grid so the user can scan it:

| | Lines in the 3 sample calls | Things a caller must learn | What a test needs | Cost of the likely next change |
|---|---|---|---|---|

Fill each cell with a number or a few words. Then give a pick as a proposal: "I'd go with design 2, taking the `close()` rule from design 3. OK?" Borrow at most one named detail; keep the rest of the chosen design as drawn.

Done when the grid is complete and one design is recommended with a reason.
