# To do

Tasks for coming sessions, most valuable first within each part. Each should fit
in one session. [product.md](product.md) has the goals and the words used here.
Remove a task when it is done.

## Make it usable for a real workout

- [ ] **Keep the screen on while the clock runs.** Android's WebView may not
      support the web's wake lock, so this probably needs
      `FLAG_KEEP_SCREEN_ON` from Kotlin. Try it on a phone.
- [ ] **Try the beeps on a phone**: loud enough, over music, with the ringer off,
      and what happens when the app is in the background.
- [ ] **Remember your filters.** The equipment you own should be set once. Needs
      storage in Rust, which the next tasks also use.
- [ ] **Save imported workouts** to the library, with a name. For now an import
      can only be started.
- [ ] **Ask before leaving a running clock.** Android's back button now ends the
      workout without a question.
- [ ] **Hide Android's status and navigation bars** behind the clock.

## Coach more

- [ ] **Speak**: "ten seconds", "rest", "last round", and the next movement.
- [ ] **Show what is next.** Let a workout say which movement belongs to which
      minute or interval, so that the clock shows only the current one and
      announces the next during rest.
- [ ] **Warm-up and cool-down** around the workout, chosen from its movements, and
      counted in the time you have.
- [ ] **Scaling**: a lighter version or a replacement for each movement, chosen in
      the briefing. Then filters can swap a movement you lack equipment for
      instead of leaving the workout out.
- [ ] **Several parts in one workout**, such as strength before conditioning.

## Library

- [ ] **Decide where the library lives** (see the open questions in product.md),
      then move it from `src-tauri/library.json` to a database.
- [ ] **More workouts.** There are 21. With no equipment and little time, the same
      ones soon come back, partner workouts most of all.
- [ ] **More equipment and exercises**: rower, bike, rings, wall ball, bands.
- [ ] **A chosen video for each exercise**, instead of a YouTube search.
- [ ] **Search and filter** the workouts and exercises. Reuse `Today.Filter`.
- [ ] **Link an exercise to the workouts that use it.**

## Import

- [ ] **Try real workouts from your box** and add what the reader misses to
      `tests/Import/BoardTest.elm`. Known gaps: E2MOM, own work and rest times,
      timing and exercise on one line, strength sets such as 5x5.
- [ ] **Fix what was misread by hand** before starting or saving.
- [ ] **Offer to add an unknown exercise** instead of leaving it out.
- [ ] **Share text to Coach** from another Android app.
- [ ] **Import from a photo or a link.**

## Look back

- [ ] **Save your result** when the clock stops: time or rounds, extra reps, and a
      note.
- [ ] **History**, and your best result on a workout you have done before.
- [ ] **Another workout, please**: skip today's and get the next that fits.
