---
name: tla
description: Design and check stateful behaviour with TLA+ and its model checker TLC. Use before writing or changing code where the order of events matters - several steps that can be interrupted, files or data that must survive a crash, retries, syncing between phone and server, messages between Elm, TypeScript and Rust, or a bug that depends on timing. Also use when changing what a .tla file describes (such as builds.rs or updates.ts), or when asked for TLA+, TLC, a spec or a formal model.
---

# Check a design with TLA+

A spec is a small model of a design. TLC tries every order in which its steps can
happen, and shows the shortest way to break a promise. Use it to test your reasoning,
not to decorate it.

## When it is worth it

- **Yes:** crashes halfway, two things at once, retries, undoing, syncing, a protocol
  between two sides of a port.
- **No:** a pure function, a layout, parsing, one state machine with one actor. Elm's
  types and a `Test.fuzz` property are cheaper and test the real code.

## How

1. **Write down the promises first**, in plain words, with the user if they are not
   clear: "a build that does not start is never shown twice".
2. **Read the code**, if there is any. Model what it does, not what it should do.
3. **Write `<Name>.tla`** and `<Name>.cfg` in the feature's folder in `src/`, beside the
   code it models. Start from `src/Builds/Updates.tla`. A second configuration is
   `<Name>.<variant>.cfg`. Point to the spec from every file it models, also in Rust:
   nobody who edits those will look for it.
4. **Run it:**

   ```sh
   pnpm run format:tla                              # lay out every spec
   pnpm run test:tla                                # every spec, in short
   tla/check.sh src/Builds/Updates.cfg              # one, with TLC's own output
   tla/check.sh src/Builds/Updates.cfg -coverage 1  # how often each step happened
   tla/check.sh src/Builds/Updates.cfg -workers 1   # surely the shortest trace
   tla/check.sh src/Builds/Updates.cfg -deadlock    # a design that may just end
   ```

   `pnpm run lint:tla-unchecked` finds what no configuration checks: a promise you
   forgot to list, which TLC skips without a word, or a step missing from `Next`.

5. **Read the trace as a story** when a promise breaks: who did what, in which order.
   Then decide which one is wrong: the design, the promise, or the model. Never loosen
   a promise only to make TLC pass.
6. **Doubt a pass.** A model that can do nothing keeps every promise. Few states are a
   sign of that.
   - Use `-coverage 1`: every step must have happened.
   - Break the spec on purpose, one rule at a time, and see TLC object. If it does not,
     a promise is missing or too weak.
7. **Take it back to the code.** Reproduce a trace as a test of the real code before
   you call it a bug. Turn the important ones into permanent tests.
8. **Tell the user** what was checked, with which limits, what was left out, and any
   trace that broke a promise.

## Writing the model

- Model one concept, and say at the top which files it describes and what it leaves out.
- One action is one step that nothing can come between: a command that holds a lock,
  or one file rename. Split what can be interrupted, such as a request and its answer.
- Give crashes, lost messages and impatient people actions of their own.
- Keep it small: 2 or 3 builds, phones or messages find nearly every mistake. If TLC
  takes more than some seconds, make the model smaller before you make it cleverer.
- Say when a promise needs an assumption, and make it a constant, as `EarlyCloses` is. Then
  one configuration shows what holds with it, and another what holds without.
- Safety ("never") goes in `INVARIANTS`, or as `[][...]_vars` in `PROPERTIES`. Liveness
  ("in the end", `~>` or `<>`) goes in `PROPERTIES` and needs fairness: `WF_vars` for a
  step that stays possible, `SF_vars` for one that comes and goes.
- Give each `CONSTANT` and `VARIABLE` with a comment its own declaration. The formatter
  moves comments inside a list to the wrong line.
- Name actions and promises with our words and the names in the code.

## What a pass does not mean

TLC checks the model, for the sizes in the `.cfg`. Nothing compares the model with the
code, so change both together, and keep testing the code itself.
