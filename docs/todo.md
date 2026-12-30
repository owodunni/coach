# To do

Tasks for coming sessions, most valuable first within each section. Each should fit
in one session. [product.md](product.md) has the goals, and
the app's wiki explains the words used here. Remove a task when it is done.

## Make it yours

What we focus on now, in the order to build it: each uses what comes before. The [feature map](features.md#planned) has
what we decided and what is still open. Answer that before you build one.

- **Say which exercises are in a follow-along**, and the rounds of a flow. Now it trains every zone as far as steering
  knows, and you cannot look up its exercises in the briefing. What you avoid, zones and injuries all need it. Find out how
  we get them from a video.
- **[Favourite exercises, and exercises to avoid](features.md#favourite-exercises-and-exercises-to-avoid).**
- **[Filter on zones](features.md#filter-on-zones).** Make a prototype first, which also shows that it is only for today.
- **[Injuries](features.md#injuries).** They choose exercises to avoid, so they come after those. First we need the list of injuries, from how other apps do it.
- **[Your own goal](features.md#your-own-goal)**, such as getting stronger. Work out the goals first. Then try the weights in a simulation, as we did for favourites.
- **[Profile](features.md#profile).** `Exercises/Body.elm` can draw the body.
- **[Help to set it up on first launch](features.md#first-launch).**

## Make it usable for a real workout

- **Try the clock with the phone locked for ten minutes**, with "Round done" on the lock screen, and with YouTube Music: it works
  with Spotify.
- **Try a follow-along on a phone.** Check that it goes on where it was when you leave it and come back, that the
  screen stays on, and what a turned phone shows. YouTube refused to start partway in our automated browser.
- **Check that saved workouts survive a reinstall.** Android should back them
  up to the owner's Google Drive by itself; try it on a phone.
- **Ask before starting a clock while another runs.** The new one now replaces it without
  a question. Android 11 and older also close the app, and the clock with it, when you go
  back from its first screen.
- **Hide Android's status and navigation bars** behind the clock.
- **Let the status bar follow the settings.** Android colours its icons for the
  phone's own light or dark mode, so they are hard to see when Coach is set to the
  other one. Needs a native command that `Settings/wear.ts` calls.

## Coach more

- **Speak**: "ten seconds", "rest", "last round", and the next exercise.
- **Rest between the sets of a round.** The clock can only rest between rounds.
- **Let filters use substitutes** for equipment you lack, instead of leaving the
  workout out. The briefing should then start with those substitutes chosen. Exercises to avoid need the same.

## Library

- **Keep a library many times as large on the phone.** A browser's local storage holds about 5 MB, and
  the library already takes about 1 MB: IndexedDB holds far more. And `Library/Download.elm` looks for each item in a
  list, which gets slow: use a `Dict`.
- **Take away `GET /v1/library`** when nobody has an app from before `/v1/changes`. It
  sends everything, and is over the 10 ms of the free plan.
- **Say so when your own item cannot be read.** A block in the library that becomes another
  kind can make your own workout with it impossible. It is still saved, but no longer
  shown. The server cannot know, as your own workouts are only on your phone.
- **More blocks and pairings.** Composed workouts are only as good as these. Most metcons have no skill block, and most partner
  metcons are not paired with anything.
- **More substitutes.** The more of them, the more a composed metcon can vary. Strength
  blocks stay as they are, as a substitute has no load.
- **More flows, HIIT and Hyrox.** Look through the YouTube channels for flows: there is only one, with a macebell, and none
  with a kettlebell or a clubbell. The Hyrox workouts train running, the sandbag and burpee broad jumps, but none has
  a sled, a SkiErg, a rower or wall balls.
- **Say what object jump-overs need.** They need something tall and sturdy, such as a plyo box, but name no equipment, so Over
  the log comes up for whoever has nothing to jump over. An odd object is not it: nobody jumps over a backpack.
- **More workouts without equipment**, and for partners. With little time, the same ones soon come back.
- **Workouts for the equipment that has none**: the sled, SkiErg, bike, suspension trainer, clubbell, battle rope, trap bar and
  more. Every piece has exercises, but 15 of the 36 are in no workout.
- **A video for the exercises that have none.**
- **Muscles for the exercises that have only zones.** Look for more sources.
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
- **Fix what was misread by hand** before starting or saving. The app has no editor for it.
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
