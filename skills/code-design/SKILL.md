---
name: code-design
description: Use when designing a module's interface or seam, auditing an area for shallow modules, comparing interface options, or making code easier to test.
---

# Code Design

The aim: each module does a lot of work behind a small interface, and a test can reach it through that same interface.

## Words used here

Use these in proposals. Name the modules themselves in the project's own words.

- **Module**: anything with an interface and a body, at any size: a shell function, a TypeScript class, a Python package.
- **Interface**: everything a caller must know to use the module correctly: signatures, but also ordering rules, error behaviour, required config and cost.
- **Deep and shallow**: a deep module has a small interface in front of a lot of behaviour; a shallow one has an interface about as big as its body, so callers learn nearly as much as the author wrote (Ousterhout, _A Philosophy of Software Design_).
- **Seam**: a spot where behaviour can be swapped or observed without editing the code at that spot (Feathers, _Working Effectively with Legacy Code_). Here it means the place a module's interface lives: callers and tests meet the module there, and what sits behind it can change freely.
- **Port and adapter**: a port is the interface at a seam that more than one implementation may fill. An adapter is one implementation of it, named for the role it plays ("S3 storage", "in-memory storage"), not for its insides.

## Pick the job

- One interface to design, a seam to place, or code that is hard to test: do "Shape an interface" below.
- A whole area that feels tangled: read [AREA-AUDIT.md](AREA-AUDIT.md) and follow it.
- Two or more candidate interfaces to choose between: read [OPTIONS.md](OPTIONS.md) and follow it.
- Done when you can say which job it is. For the last two, its file is open.

## Shape an interface

1. **Write the calls first.** Put the three most common calls a caller will make as real code lines, before any signature exists.
   - Done when three sample calls exist and each reads like something you would be glad to write.
2. **Draft the smallest interface that serves them.** Every method and parameter must trace to a sample call. Move decisions inside the module: defaults, ordering, retries, and errors the caller could do nothing about (Ousterhout calls this defining errors out of existence).
   - Done when each method maps to a sample call, and you can list what you moved inside.
3. **Place the seam and any ports.**
   - Take collaborators in as arguments and return results, rather than building collaborators inside or only causing side effects. That is what lets a test reach the code.
   - Add a port only when something really varies behind it: a production adapter plus a test stand-in, or two real backends. A port with one adapter and no stand-in is clutter.
   - Run the inline check on the module: paste its body into its callers in your head. If the callers get no more complicated, the module is a pass-through; propose merging it away. Delete or merge only when the user asked for a change, not during a review.
   - Done when every port has two adapters you can name, and the inline check is answered.
4. **Show how a test reaches it.** Write one test sketch that uses only the public interface and your sample calls.
   - Done when the sketch needs nothing private. If it can't, the seam is in the wrong place; go back to step 3.

If the trouble looks wider than this one module, propose an area audit ("I'd audit the [AREA] next. OK?").

## Testing across a seam

What sits on the other side of the seam decides how a test treats it:

- **Your own code and pure logic:** run the real thing.
- **Something with a cheap local stand-in** (SQLite in memory, a temp directory, a fake clock): run the stand-in in the test. No port needed.
- **A network service, yours or someone else's:** a port with a production adapter and an in-memory adapter. Keep the adapter thin and check it separately against a sandbox or a recorded response.
- **Merging shallow modules into one:** write tests at the new interface, and once they pass, delete the tests that pinned the removed internals.

For legacy code with no seam at all, Feathers' catalogue of ways to make one (extract a parameter, subclass in a test, wrap a global) is the place to look.

## Gotchas

- Small is not shallow. A 400-line module with three entry points is deep; a 10-line wrapper that renames another function is shallow.
- Helpers extracted only so a test can call them often leave the real bugs in how the helpers are wired. Test at the caller.
- A subagent told to "use `code-design`" may start one of the flows. Say in its task that it only needs the vocabulary.
