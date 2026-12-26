# What to notice in a diff

Signals for the "Fit" pass, grouped by what you see on the screen. A signal is a prompt to look closer, not a verdict. Each entry says what you see, why it hurts, and what to suggest. Rate a signal `nit` unless a repo rule covers it or it already causes a bug.

## Text that repeats

- **The same block with one word changed**, pasted into a second place (two handlers that differ only in the table name). The next fix will land in one copy only. Suggest one function with the varying part as an argument.
- **The same list of fields or flags in three places** (a TypeScript `type`, its validator, its SQL columns). Adding a field means three edits and one gets forgotten. Suggest one definition the others derive from.
- **The same `if kind == ...` ladder in several files.** Every new kind needs every ladder found. Suggest one table, or one method each kind fills in.

## One change, many files

- **A small behaviour change that edits six unrelated files.** The idea lives in too many places. Suggest pulling the pieces that change together into one module.
- **One file edited in the same diff for unrelated reasons** (a `utils.py` that gained a date parser and a retry helper). It will keep attracting edits. Suggest splitting by reason to change.

## Names and arguments that hide meaning

- **Names like `data`, `handle`, `process`, `tmp2`, `helpers.ts`.** The reader must open the body to learn what it is. Suggest a name saying the job; if none comes, the job is unclear.
- **Boolean arguments** at the call site: `sync(path, true, false)`. Suggest named options or two functions.
- **The same bare string or number compared in many places** (`"pending"`, `3`). A typo compiles. Suggest an enum or constant.
- **Three parameters that always travel together** (`host, port, user`). Suggest one value that holds them.

## Reaching through and passing along

- **Long chains:** `order.customer.account.settings.locale`. The caller now depends on every link. Suggest one method on `order`.
- **A function that uses another object's fields more than its own.** Suggest moving it next to that data.
- **A wrapper that only forwards** to one other function, adding nothing. Suggest calling the target.
- **A whole options object passed down to read one field.** Suggest passing the field.

## Built for a future that isn't in the diff

- **A parameter, flag or config key no caller sets.** Suggest removing it until needed.
- **An interface with one implementation and no test fake.** Suggest the concrete type.
- **Commented-out code or branches nothing reaches.** Suggest deleting; git remembers.

## Shape and size

- **One function that fetches, parses, decides and writes.** A change to any step risks the others, and none can be tested alone. Suggest splitting along those steps.
- **Nesting four levels deep, or a comment above a block saying what it does.** Suggest pulling the block into a function named by that comment.
- **A growing positional argument list** (six and up). Suggest grouping the related ones.

## Failure handling

- **Errors swallowed:** `except Exception: pass`, `catch {}`, `cmd || true` in a script. The failure shows up much later and elsewhere. Suggest handling it or letting it surface.
- **Shell:** unquoted `$var` that can hold spaces, a script with no `set -eu`, `cd` without a check that it worked, `rm -rf "$DIR/"` with `DIR` possibly empty.
- **A retry loop with no limit or no delay.** Suggest a cap and backoff.

## Tests in the diff

- **An assertion weakened or deleted in the same diff as the code it covers.** Ask what behaviour changed.
- **Assertions on how many times a test fake was called** rather than on the outcome. The test breaks on refactors and misses real bugs. Suggest asserting the result.
- **A fixed `sleep` waiting for something.** Flaky by design. Suggest waiting on the condition.
- **No test file at all** for a new branch of logic. Raise it under Behaviour as a missing test.
