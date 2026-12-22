# Agent guide

Coach is a Tauri 2 app for Android: the UI is Elm and Tailwind, the backend
is Rust. `docs/product.md` says what it is for; `docs/todo.md` lists what to
build next; `docs/server.md` proposes the server. Take a finished task off the
list in the same change.

## Working here

- Run `pnpm run check` before every commit; it must pass. CI runs it too, and
  fails if it changes or creates files. `pnpm run format` fixes formatting.
- `pnpm run setup` installs the dependencies and the test browser. `README.md`
  lists what you need first.
- Never weaken a check to get green (disabling a rule, adding an ignore,
  loosening a config, skipping a test). Fix the code.
- Name things so the code explains itself instead of adding comments. Comment
  only what the code cannot say: a why, a constraint, a workaround.
- Add Elm packages with `pnpm exec elm install <package>`; never edit `elm.json` by
  hand.
- Clippy runs at its pedantic level against the Android target. The Rust tests
  run on your computer, so on Linux they need Tauri's desktop libraries.
- If Elm fails with "PROBLEM DOWNLOADING PACKAGE" (sandboxes that block
  GitHub zipballs), delete `~/.elm/0.19.3/packages/<author>/<name>/<version>`,
  `git clone --depth 1 --branch <version>` the package's repo there, and retry.

## Architecture

Code is grouped by feature, not by layer: what changes together lives together.

```
src/
  Main.elm          wires pages to the browser and the backend, nothing else
  Route.elm         the screens and their addresses
  Backend.elm       every port, the only port module
  Backend/          decoders for what the ports receive
  backend.ts        the ports to Rust, the only caller of Rust
  sound.ts          the port that plays the clock's beeps
  <Feature>/        one folder per feature, named after what it is about
    Page.elm        its Model, Msg, update and view
    <Concept>.elm   its rules, free of Html, Cmd and JSON
  UI/               controls that know nothing about any feature
  style.css         the theme
src-tauri/src/      Rust commands
src-tauri/library.json  the workouts and exercises the app comes with
tests/              mirrors src/: src/A/B.elm is tested by tests/A/BTest.elm;
                    UI/ is tested through the pages that use it
e2e/                what someone using the app sees
```

- Dependencies point one way: `Main` → `<Feature>.Page` → `<Feature>.<Concept>`.
  Pages may use `UI`, `Route` and the concepts of other features, but never
  another page: they link to it, or return an effect. Only `Main` imports
  `Backend`; it may also import a concept, to turn it into what a port takes.
- A page's `update` returns its own `Effect`, not a `Cmd`; `Main` turns it into
  one. This lets tests see what a page asked for. A page without effects returns
  only its model, and one without state is only a view.
- `Clock.Page` runs every clock. Start one from a `Timer.Format`; do not build a
  second timer.
- Make impossible states impossible: a custom type instead of several flags,
  and an opaque type with a `from...` function for a value that has rules
  (like `Today.Day`).
- No check compares the two sides of a Rust call. Change the command,
  `Backend/`, `backend.ts`, `elm.d.ts`, `Backend.elm` and `e2e/fakeBackend.ts` together, and
  try it in the app. Every request to Rust gets an answer, failure included.
- Split a module when it holds a second concept, not when it gets long.

## Styling

- Tailwind utilities go in the Elm views. Markup used twice becomes a function
  in `UI/`, not a CSS class.
- Colours come from the theme in `src/style.css`, each with a dark value.
- Write class names out in full: Tailwind cannot find ones built from pieces.
- Design for a phone first; touch targets are at least 44px (`min-h-11`).

## Testing

- Every new behaviour gets a test: `tests/` (elm-test) for logic and views,
  `e2e/` (Playwright) for what someone using the app sees, and a `tests` module
  beside the code for Rust.
- Write a property (`Test.fuzz`) when a rule needs no particular input: round
  trips, order not mattering, nothing lost, a rule that holds after any run of
  messages. Use an example test for a specific expected output.
- Shared fuzzers live in `tests/Fuzzers.elm`; one module's fuzzers stay in its
  test.
- A counterexample that is a bug: fix it and keep the shrunk case as an example
  test.
- The e2e tests run in a browser without Rust; `e2e/fakeBackend.ts` answers in
  its place.
