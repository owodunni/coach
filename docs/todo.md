# To do

Tasks for coming sessions, most valuable first within each section. Each should fit
in one session. [product.md](product.md) has the goals, and
the app's wiki explains the words used here. Remove a task when it is done.

## Make it usable for a real workout

- **Try the clock with the phone locked for ten minutes**, and with YouTube Music: it works
  with Spotify.
- **Keep your equipment when you clear the filter.** "Show all" now forgets it, though
  your favourites stay.
- **Check that saved workouts survive a reinstall.** Android should back them
  up to the owner's Google Drive by itself; try it on a phone.
- **Ask before starting a clock while another runs.** The new one now replaces it without
  a question. Android 11 and older also close the app, and the clock with it, when you go
  back from its first screen.
- **Hide Android's status and navigation bars** behind the clock.
- **Let the status bar follow the settings.** Android colours its icons for the
  phone's own light or dark mode, so they are hard to see when Coach is set to the
  other one. Needs a native command that `Settings/wear.ts` calls.

## Work towards your goals

Each needs a [product decision](product.md#open-questions) first.

- **Take a [remix](features.md#remixes) further in the editor.** An edit icon on Today and on a
  workout, in place of "Make my own version". Change any exercise, the repetitions, the time and
  the blocks right there, without a copy of the block first. It edits the remix, or makes one
  when you change something. A block that you changed is scaled, and one you left alone is Rx. Then see which of the other
  editors are still needed: composing is on the screen that starts from nothing, and an import that was
  misread needs one too.
- **Fill in the missing substitutes.** Many exercises have none, such as push-ups, pull-ups and
  thrusters, so there is nothing to choose in the briefing.
- **Pick today's workout from your goals**, and more of what you like. It already steers away from
  what you trained in the last days.
- **A profile** that shows what you have trained, and what is due for your goals.

## Coach more

- **Speak**: "ten seconds", "rest", "last round", and the next exercise.
- **Rest between the sets of a round.** The clock can only rest between rounds.
- **Let filters use substitutes** for equipment you lack, instead of leaving the
  workout out. The briefing should then start with those substitutes chosen.

## Library

- **Say so when your own item cannot be read.** A block in the library that becomes another
  kind can make your own workout with it impossible. It is still saved, but no longer
  shown. The server cannot know, as your own workouts are only on your phone.
- **Show in the editor of a block which others name it as a pairing.** Its page shows
  them, but you can only remove those it names itself.
- **More blocks and pairings.** Composed workouts are only as good as these. Most metcons have no skill block, and most partner
  metcons are not paired with anything.
- **More substitutes.** The more of them, the more a composed metcon can vary. Strength
  blocks stay as they are, as a substitute has no load.
- **Choose what to compose around**: strength, a skill, or an exercise you want to do.
- **Make a block while you make a workout**, and come back with it added. It now takes a
  detour over the page of the new block.
- **More workouts.** With no equipment and little time, the same ones soon come
  back, partner workouts most of all.
- **Exercises for the equipment that has none**: rower and bike (which can count calories),
  rings, wall ball, sandbag, sled and more. Only six pieces of equipment are used now. Running
  should perhaps need "Space to run", but then it is gone until you say that you have it.
- **A video for the exercises that have none.**
- **Fields for a smaller target, and for a rest that differs between rounds**, in the editor of a block. It
  can change the rests of a block that has several, but not start with them.
- **Fields for a video and for sources** in the editors of your own: for exercises, blocks
  and workouts. A copy from the library keeps those it had.
- **Keep a video playing when you turn a small tablet** while it fills the screen. The page moves to the
  other pane, which loads the video again.

## Import

There is no screen for it yet.

- **Import in the app.** Claude Code can already publish a board that you paste, with
  the publish skill. In the app it needs a language model on the server.
- **Let a workout hold what real boards say.** Boards from a Swedish box
  showed what is missing. The model import needs this first:

  - accessory work, which is not a kind of block yet
  - numbered lines that cover some of the rounds (rounds 1-3, 4-6, 7-9). Lines that
    take turns (1:, 2:, 3: in an EMOM 15) already fit, as rounds that start over
  - an exercise the library does not know, under the name on the board
  - notes, equipment and Rx variants, kept beside the work and not read as more
    work

- **Read workouts with a language model**, for admins only at first, on the
  server in [server.md](server.md). Compare a few cheap models through OpenRouter,
  with its key on the Worker and a limit on what it may spend. Show the lines and
  exercises it did not recognise; never swap one for something similar. Test it on
  boards in Swedish and English, with misspellings, and pasted as one long line. Do
  not commit a box's own text: the repository is public.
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

- **Try the web app on an iPhone**, from the home screen: the beeps, also after a call and
  with music on, the screen that stays on, and a start without a network.
- **Beep with the iPhone on silent.** `navigator.audioSession.type = "playback"` should do
  it, but probably stops the music. Try both before choosing.
- **Look at the iOS look on an iPhone and an iPad.** It was made in Chromium: check the glass, the large
  titles, the sheet coming up, and the room around the home indicator.

## Look back

- **Save your repetitions in an EMOM.** When you do as many as you can in each round, the score is
  now only that you completed it.
- **Show your changes in the result.** It now says "Scaled", but not what you
  changed. `Wiki.Drawing` already draws it.
- **Do not ask for a load that is gone.** After a substitute, the clock still asks for
  the heaviest load if the prescription had one, though the substitute has none.
- **Show your results in the history**, and your best one on a workout you have done before.
  They are saved, but only steer the workout of the day: [results.md](results.md).
