# To do

Tasks for coming sessions, most valuable first within each section. Each should fit
in one session. [product.md](product.md) has the goals, and
the app's wiki explains the words used here. Remove a task when it is done.

## Make it usable for a real workout

- **Keep the screen on while the clock runs.** Android's WebView may not
  support the web's wake lock, so this probably needs
  `FLAG_KEEP_SCREEN_ON` from Kotlin. Try it on a phone.
- **Try the beeps on a phone**: loud enough, over music, with the ringer off,
  and what happens when the app is in the background.
- **Remember your filters.** The equipment you own should be set once. Save them
  like the choices of the day, in `Library.Storage`.
- **Check that saved workouts survive a reinstall.** Android should back them
  up to the owner's Google Drive by itself; try it on a phone.
- **Ask before leaving a running clock.** Android's back button now ends the
  workout without a question.
- **Hide Android's status and navigation bars** behind the clock.
- **Let the status bar follow the settings.** Android colours its icons for the
  phone's own light or dark mode, so they are hard to see when Coach is set to the
  other one. Needs a native command that `Settings/wear.ts` calls.
- **Go back to where you were in a list.** Going back from an exercise or a
  workout now lands at the top. Save the scroll position when leaving a screen
  and restore it on the way back, with `Browser.Dom`; no router package needed.

## Coach more

- **Speak**: "ten seconds", "rest", "last round", and the next exercise.
- **Say that the sets shown during a rest are the next ones.** The clock already
  shows them.
- **Rest between the sets of a round.** The clock can only rest between rounds.
- **Let filters use substitutes** for equipment you lack, instead of leaving the
  workout out. The briefing should then start with those substitutes chosen.

## Library

- **Add something to the library with the skill.** Main has to be deployed first, and a key made (see
  [server.md](server.md)).
- **Say so when your own item cannot be read.** A block in the library that becomes another
  kind can make your own workout with it impossible. It is still saved, but no longer
  shown. The server cannot know, as your own workouts are only on your phone.
- **Show in the editor of a block which others name it as a pairing.** Its page shows
  them, but you can only remove those it names itself.
- **More blocks and pairings.** Composed workouts are only as good as these: there are
  three skill blocks, two warm-ups and four strength blocks. Most metcons have no
  skill block, and partner metcons are not paired with anything.
- **Choose what to compose around**: strength, a skill, or an exercise you want to do.
- **Make a block while you make a workout**, and come back with it added. It now takes a
  detour over the page of the new block.
- **More workouts.** With no equipment and little time, the same ones soon come
  back, partner workouts most of all.
- **Let the library decide which equipment exists.** It is a fixed list in
  `Exercises.Equipment` now; it should come with the library from the server.
- **More equipment and exercises**: rower and bike (which can count calories), rings, wall ball, bands.
- **A chosen video for each exercise**, instead of a YouTube search.

## Import

There is no screen for it yet.

- **Import in the app.** Claude Code can already publish a board that you paste, with
  the publish skill. In the app it needs a language model on the server.
- **Let a workout hold what real boards say.** Boards from a Swedish box
  showed what is missing. The model import needs this first:

  - accessory work and a cool-down, which are not kinds of blocks yet
  - numbered lines that cover some of the rounds (rounds 1-3, 4-6, 7-9). Lines that
    take turns (1:, 2:, 3: in an EMOM 15) already fit, as rounds that start over
  - rest between rounds for time ("3 set på tid, 2 min vila"), scored by time
  - an exercise the library does not know, under the name on the board
  - notes, equipment and Rx variants, kept beside the work and not read as more
    work

- **Read workouts with a language model**, for admins only at first, on the
  server in [server.md](server.md). Compare a few cheap models through OpenRouter,
  with its key on the Worker and a limit on what it may spend. Show the lines and
  exercises it did not recognise; never swap one for something similar. Test it on
  boards in Swedish and English, with misspellings, and pasted as one long line. Do
  not commit a box's own text: the repository is public.
- **Add the exercises those boards use**:
  V-ups, front squat, bent-over row, push press, power and squat snatch,
  rower and ski, ring row, burpee box jump, burpee to plate, Copenhagen hold,
  Cossack squat, farmer carry, drag rope, handstand hold.
- **Fix what was misread by hand** before starting or saving.
- **Offer to add an unknown exercise** instead of leaving it out.
- **Share text to Coach** from another Android app.
- **Import from a photo or a link.**

## Release to everyone

- **Test updates on a phone.** Check that Coach:
  - updates by itself after a merge to main
  - opens a preview from the link in a pull request
  - goes back to the old web app when a new one does not start, also when Android
    recreates the screen without ending the app
  - asks you to install a new APK when the native code changed
- **Publish on Google Play**: store page, privacy policy, and a check of the
  rules on downloaded code.
- **Accounts and payment** for importing with the language model. Everything
  else stays free and needs no account. Google Play requires its own billing for
  digital features, with exceptions that depend on the country.
- **Export and import your own workouts, blocks and exercises** as a file.

## iOS

- **Give iOS its own look**, as [design.md](design.md) describes: set
  `data-platform` on the page, and give the roles their iOS values.
- **Let screens scroll behind the tabs.** The tabs now sit below the screen, so a
  see-through bar would have nothing behind it.

## Look back

- **Show your changes in the result.** It now says "Scaled", but not what you
  changed. `Wiki.Drawing` already draws it.
- **Do not ask for a load that is gone.** After a substitute, the clock still asks for
  the heaviest load if the prescription had one, though the substitute has none.
- **Save your result**: the score of every block, and the changes you made. It is
  shown when the clock stops, and then lost. Leaving in the last block also loses
  the scores of the blocks before it.
- **History**, and your best result on a workout you have done before.
