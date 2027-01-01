# Agent guide

Coach is a Tauri 2 app for Android: the UI is Elm and Tailwind, the backend
is Rust. A Cloudflare Worker serves the library. `docs/product.md` says what it is for;
`src/Wiki/Glossary.elm` defines the words we use; `docs/todo.md` lists what to
build next; `docs/server.md` covers updates and the server; `docs/design.md`
explains the design system. Take a finished task
off the list in the same change.

**Read a feature's entry in `docs/features.md` before you change it.** The feature map says which
problem each feature solves, and what it does on purpose. Update it in the same change, with the
reasons from your conversation; it says how. Do not guess a reason.

**Every change to a feature needs a product decision.** "Product decisions" in `docs/product.md` says what you
must know before you build. When the use case is vague or unclear, or conflicts with a goal, push back and help to
refine it: ask before you write code.

**Never take away something the athlete can do without asking about that by itself**, also in a redesign or a
clean-up. Before you commit, look in your diff for what went: a deleted or moved test, a message, a control.
"Taking something away" in `docs/product.md` says how.

## Language

We share one language for training: the same words in conversation, code, docs,
tests and on the screen. The app's wiki is the glossary. **Read
`src/Wiki/Glossary.elm` and `docs/language.md` before you change or judge anything about
workouts, exercises, the clock or results.** The first says what every word means,
the second which words to avoid and what we left out. **For the zones or muscles of an exercise, also
read "What an exercise needs" in `docs/results.md`**, which has the rules, also when you only
review or compare. The `publish` skill says how to review the library.

- Name types, functions, messages and labels with our words, in their meaning.
- When the person you work with uses another word, say which of ours you take it
  to mean, or ask. They may have found a better one.
- For a new concept, or a word that does not fit, follow "Changing a word" in
  `docs/language.md`. Do not define a word anywhere else.
- `src/Wiki/Library.elm` says what each word is made of, checked against the types.
  When you change a type and the wiki stops compiling, rewrite the article. Do not
  reach for `called` or `notShown` to silence it.
- The compiler does not read the texts. When you change what something does, check
  what its article says, and the introduction to the wiki in `Wiki/Page.elm` and
  `Wiki/Drawing.elm`.
- The wiki's pictures are drawn by `Wiki/Drawing.elm` from the values in
  `Wiki/Examples.elm`: a real workout, format or result. To draw something new, add
  an example and a `Picture`, not a picture with its own numbers.
- Every word, exercise and piece of equipment that a wiki text mentions becomes a
  link by itself (`Wiki/Links.elm`).
- The other pages link our words to the wiki too, with `Wiki/LinkedText.elm`: `view`
  for a sentence, `viewWord` for a word in a line, `viewTitle` for a title or the label of a field, and `viewTitleOf` when that is the word itself. Do the same for new text. Leave out what is inside a link or a button, the steps of an exercise
  ("rest on your forearms"), and a running clock, where a stray tap would take you away from it.

## Working here

- Run `pnpm run check` before every commit; it must pass. CI runs the parts a
  change can affect, and fails if they change or create files. `pnpm run format`
  fixes formatting.
- Keep the history linear: rebase a branch on `main`, never merge `main` into it.
- CI picks scripts by name: `lint:rust-*` and `test:rust` need Rust, and every other
  `lint:*` and `test:*` runs without it.
- `pnpm run setup` installs the dependencies and the test browser. `README.md`
  lists what you need first.
- Never weaken a check to get green (disabling a rule, adding an ignore,
  loosening a config, skipping a test). Fix the code.
- Name things so the code explains itself instead of adding comments. Comment
  only what no name can say: a why, a constraint, a workaround.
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
  Main.elm          wires pages to the browser and the ports, and does what they ask for
  Frame.elm         what is around a screen: the tabs or the rail, the corners, the side panel
  Navigation.elm    where you are, and what you come back to
  Route.elm         the screens and their addresses
  comeBack.ts       tells when the person comes back to the app
  Address.elm       a screen and what is open beside it, and where a link leads
  <Feature>/        one folder per feature, named after what it is about
    Page.elm        its Model, Msg, update and view; a second screen with a Model of its
                    own gets its own, such as Workouts/ListPage.elm
    <Concept>.elm   its rules, free of Html, Cmd and JSON
    Library.elm     the workouts, exercises or wiki articles the app comes with
  Library/          the Exercises tab: lists and searches the exercises and words
  Clock/Sound.elm   a port, played by Clock/sound.ts in a browser, where
                    screen.ts keeps the screen on
  Clock/followAlong.ts  the video that takes the place of the clock, and tells it where it is
  Clock/Phone.elm   the port to phone.ts, which hands the clock to Android
  Library/          the library and your own, as they are saved and downloaded;
                    Storage.elm is the port to storage.ts, which downloads with changes.ts, and
                    Check.elm runs on the server. Available.elm is the library with your own and the composed workouts you starred,
                    and Replacing.elm says where a remix takes the place of a workout
  Introduction/     what Coach is and the questions on your first launch, in place of Today. Library/Storage.elm says when that
                    is, and Navigation.elm when it is over
  Builds/           updates and previews; Shell.elm is the port to updates.ts, and
                    offline/ keeps the web app in a browser
  Profile/          what you trained lately, your equipment, and the exercises you chose
  Preferences/      the favourites, and what you avoid: exercises, blocks and workouts
  Settings/         light, dark and the themes, put on by wear.ts, and which
                    commits are running
  UI/               controls that know nothing about any feature
  style.css         the design system
  themes.css        the colours of the themes, from Material Theme Builder
  ios.css           what an iPhone and an iPad change in it, with UI/ios.ts and UI/ios-icons.css
  native.ts         calls the Rust commands and the Kotlin
native/             writes the types of those calls, from src-tauri
src-tauri/src/      the Android shell; builds.rs picks the web app to run
src-tauri/gen/android/  its Kotlin: ClockService.kt keeps the clock going in the background
server/             the Worker with the library, and the migrations of its database
  library/          routes.ts, logic.ts and repository.ts, each a layer
  deploy/           deploys, copies the library to the previews and names them, and signs
                    the web build for the app
tests/              mirrors src/: src/A/B.elm is tested by tests/A/BTest.elm;
                    UI/ is tested through the pages that use it
tla/                checks and formats the TLA+ specs, which sit beside the code they
                    model: src/Builds/Updates.tla
e2e/                what only a browser can show, one spec per feature;
                    coach.spec.ts is for what crosses several
```

- Dependencies point one way: `Main` → `<Feature>.Page` → `<Feature>.<Concept>`.
  Pages may use `UI` and `Route`. Pages and concepts may use the concepts of
  other features, without cycles. No page uses another page: it links to it, or
  returns an effect. Only `Main` uses ports and the libraries (and `Library.Check` its own), and hands pages
  the workouts, exercises and wiki links they show. A library may use another library.
- What two pages share belongs to `Main`, which hands it to both: `Workouts.FilterSheet`
  holds the filter for Today and for the list of workouts, and `Main` draws it over them.
  Today gets the briefing of its workout from `Workouts.Page`, with your changes.
- Composing goes through the whole library, so `Main` keeps today's recommendations
  (`Today.WorkoutOfTheDay`) and works them out again only when what they come from changes. What does not
  depend on the filter belongs in `Composer.prepare`, which runs once for a library. Never compose
  in a `view` that is drawn while you scroll, and look blocks up (`Workouts.Pairings`) instead
  of comparing each with all the others.
- The rules of `Main` are in modules of their own, free of `Cmd`: `Navigation` returns the steps that the browser has
  to take, and only `Main` turns them into commands.
- A page's `update` returns its own `Effect`, not a `Cmd`; `Main` turns it into
  one. This lets tests see what a page asked for. A page without effects returns
  only its model, and one without state is only a view.
- `Clock.Clock` has the rules of every clock, and `Clock.Page` shows it and says what was pressed. Start one from a `Timer.Format`; do not build a
  second timer.
- The words nest as the types do: `Workout`, `Block`, `Prescription`, `Set`, each a
  module in `Workouts/`. Many workouts can have the same block. `Workout.arrange` says
  which blocks make a workout, `Workouts.Composer` makes new ones, `Workouts.WithSubstitutes` changes the exercises of a block for it, and `Workouts.WarmedUp` puts a warm-up before today's workout. A prescription is the plan and never changes; what the
  athlete does with a block is an `Attempt`, and how it went a `BlockResult`. `Workouts.Remix` keeps the
  changes to a workout, also blocks added and removed: use `Workout.blocksToDo` for what the athlete does, and `blocks` for what is prescribed.
- `Frame` draws the `main` landmark around the screen, and the side panel of a wide one. A page
  can be in either, so it brings no landmark of its own.
- `Main` keeps the clock on every screen, until the athlete stops it. Android only follows it:
  `Clock.Notification` is all it needs to go on by itself, and a press on the notification
  goes to the web app first. `src/Clock/Phone.tla` models this: change it together with
  `phone.ts`, `ClockPlugin.kt` and `ClockService.kt`.
- The clock runs one attempt at a time. When the athlete ends a round, the
  `Clock.Timeline` is cut there.
- What Elm's `List` lacks goes in `List/Extra.elm`, once something needs it. Import it `as List`, so that you write `List.find`.
- `NonEmpty` is for lists that make no sense when empty, such as the rounds of a prescription.
- To add to the library, send it to the server (`docs/server.md`). `Workouts/Library.elm` and
  `Exercises/Library.elm` are, with `Exercises/EquipmentLibrary.elm`, what a new install starts with. When you change those, add a new exercise or piece of equipment to the `all`
  list beside it too; the compiler finds the rest, also for a new format or kind
  of block.
- Call a list of every value of a type `all`, or start its name with it: `lint:elm-review` then
  reports a variant that is missing. For what a variant holds, use a list of its own: `List.map Main allMainKinds`.
- Name every variant of our own types in a `case`: `lint:elm-review` reports a `_ ->` beside them, because it hides a new one from
  the compiler. Ask the question in one function, such as `Route.item`, when the list gets in the way.
- An id has the type of what it belongs to, such as `BlockId` (`Id.elm`), and `ById` looks things up by it. Turn text into an id only
  where it comes in: an address, what was saved, or the library the app comes with. Never put an id together or take it apart
  yourself: `Workouts.BlockId` and `Workouts.WorkoutId` do, and say in a type what it is made of.
- Make impossible states impossible: a custom type instead of several flags,
  and an opaque type with a `from...` function for a value that has rules
  (like `Clock.Timeline`).
- When the web app starts to use a new Rust command, raise
  `NATIVE_API_VERSION` in `src-tauri/src/builds.rs` by one. Never change or remove a released command:
  a downloaded web app runs on older and newer APKs.
- The library in the database has to stay readable: when `Workouts/Json.elm` or
  `Exercises/Json.elm` changes, read the old form too. Released apps read what is
  published, and your own workouts are saved in it.
- The server's tables are our words: one for groups of equipment, one for equipment, one for exercises, one for blocks, one for workouts.
  Triggers fill `changes` and `uses`: never write to those yourself.
  `routes.ts` asks `logic.ts`, and that asks `repository.ts`; a lint rule keeps it so.
  Keep what only one file uses in that file. Use what Hono comes with before you
  write middleware, Zod for what a request must look like, and Drizzle for every query.
  To change a table, change `server/schema.ts` and run `pnpm run migration:new`. A push
  applies it, so never change a migration that was pushed.
- Give a port the types it really has, not a `Value`, and one port to each kind of message instead of a text that says which.
  `src/ports.d.ts` is what the ports in Elm say, for TypeScript: `lint:elm-review` compares them, and
  `pnpm exec elm-review --fix` writes it.
- Call Rust and Kotlin with `call` from `src/native.ts`. `src/commands.d.ts` has what each command takes and returns:
  `native/write-commands.ts` reads it from `src-tauri`, `pnpm run format` writes it, and `lint:commands` compares them.
  A command in Kotlin may not return anything. No check reads what it sends back through a `Channel`: try that in the app.
- Split a module when it holds a second concept, not when it gets long.

## Styling

- Tailwind utilities go in the Elm views. Markup used twice becomes a function
  in `UI/`, not a CSS class.
- **Read `docs/design.md` before you style anything.** `src/style.css` is the design
  system: views use its roles and materials (`rounded-button`, `material-card`,
  `text-title`), never a colour, size or shape of their own. It lists what `UI/` offers.
- `lint:elm-review` reports every class that is neither in the design system nor only
  places things, such as `rounded-lg`, `text-sm`, `border` or `bg-[#fff]`. Add a role;
  do not add a look to the list in `review/src/DesignSystem.elm`.
  In a platform's style sheet it reports every rule on what is not an `@utility`.
- Write class names out in full, inside `Attr.class`: Tailwind and the lint cannot find
  ones built from pieces. Pass an `Html.Attribute msg` around, not a string.
- Design for a phone first; touch targets are at least 44px (`min-h-11`).

## Testing

- Keep a test only if it guards tricky code against regressions: the clock, what is
  saved or sent and read back, updates, going back, gestures, layout behind the phone's
  bars, rules over many inputs, and bugs we had. Tests you write to check your work while
  you build are welcome, but delete them before you commit. A simple test may stay
  when it is quick and nothing else would notice the break, such as which tab is
  highlighted. Do not keep one that repeats another test or what the compiler checks.
- Test each rule once, at the lowest level that can catch it: `tests/` (elm-test) for
  logic and views, a `tests` module beside the code for Rust, `*.test.ts` beside it in
  `server/`, and `review/tests/` for our own lint rules. `e2e/` (Playwright) is the
  slowest: use it for what only a browser can show, such as history, storage, layout and
  ports.
- Accessibility scans take the most time of all. Scan a screen once, not each of its
  states. `e2e/settings.spec.ts` scans the few that together show the colours in every
  theme.
- Write a property (`Test.fuzz`) when a rule needs no particular input: round
  trips, order not mattering, nothing lost, a rule that holds after any run of
  messages. Use an example test for a specific expected output.
- Shared fuzzers live in `tests/Fuzzers.elm`; one module's fuzzers stay in its
  test. Example workouts and blocks are made with `tests/Samples.elm`, and buttons pressed with
  `tests/Pressing.elm`.
- A counterexample that is a bug: fix it and keep the shrunk case as an example
  test.
- When steps can be interrupted, repeated or come in another order (saving, updating,
  syncing), model the design with TLA+ before you write it. The `tla` skill
  in `.claude/skills/tla/SKILL.md` says how. No check compares a spec with the code:
  change `src/Builds/Updates.tla` together with `builds.rs` and `updates.ts`,
  `src/Builds/offline/Offline.tla` with `worker.ts`, `src/Library/Sync.tla` with `changes.ts`,
  `storage.ts` and the triggers in `server/migrations/`, and `src/Workouts/Results.tla` with
  `Results.elm`, `Clock/Clock.elm` and `storage.ts`.
- The e2e tests run in a browser, without the Android shell.
