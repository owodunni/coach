# To do

Tasks for coming sessions, most valuable first within each section. Each should fit
in one session. [product.md](product.md) has the goals, and
the app's wiki explains the words used here. Remove a task when it is done.

## Make it yours

What we focus on now, in the order to build it: each uses what comes before. The [feature map](features.md#planned) has
what we decided and what is still open. Answer that before you build one.

- **[Filter on zones](features.md#filter-on-zones).** Make a prototype first, which also shows that it is only for today.
- **[Injuries](features.md#injuries).** They choose exercises to avoid, so they come after those. They wait for the list of injuries: the product owner is finding out how other apps do it. They become a step of the introduction too.
- **[Your own goal](features.md#your-own-goal)**, such as getting stronger. Work out the goals first. Then try the weights in a simulation, as we did for favourites. It becomes a step of the introduction too.

## Make it usable for a real workout

- **Teach the swipe that removes a block**, and that "Undo" brings it back. Nothing on a phone says so since the cross is gone. Try a hint, such as a card that moves
  aside a little the first time, or a line that goes once you have swiped.
- **Try the clock with the phone locked for ten minutes**, with "Round done" on the lock screen, and with YouTube Music: it works
  with Spotify.
- **Try a follow-along on a phone.** Check that it goes on where it was when you leave it and come back, that the
  screen stays on, and what a turned phone shows. YouTube refused to start partway in our automated browser.
- **Make the small video more like picture in picture.** The product owner wants its buttons on the video, shown only when you touch it. YouTube's terms
  for embedded players forbid anything on top of them, so decide first what we risk. A tap on the player does not reach us, so it also needs a layer over it, and a play button of
  our own. Going on while you look at another tab of Coach or another app is a second step: now the video is only on the screen of the clock.
- **Check that saved workouts survive a reinstall.** Android should back them
  up to the owner's Google Drive by itself; try it on a phone.
- **Keep the app open when you go back from its first screen.** Android 11 and older close it then, and the
  clock with it.
- **Keep the clock upright when the keyboard opens.** On a small phone it leaves less height than width, which
  turns on the layout for a phone on its side: the field for your score and "Done" are cut off at the right.

## Coach more

- **Speak**: "ten seconds", "rest", "last round", and the next exercise.
- **Rest between the sets of a round.** The clock can only rest between rounds.

## Library

- **Keep a library many times as large on the phone.** A browser's local storage holds about 5 MB, and
  the library already takes about 1 MB: IndexedDB holds far more. And `Library/Download.elm` looks for each item in a
  list, which gets slow: use a `Dict`.
- **Take away `GET /v1/library`** when nobody has an app from before `/v1/changes`. It
  sends everything, and is over the 10 ms of the free plan.
- **Say so when your own item cannot be read.** A block in the library that becomes another
  kind can make your own workout with it impossible. It is still saved, but no longer
  shown. The server cannot know, as your own workouts are only on your phone.
- **Add a power yoga.** The filter has the style, but the library has no workout for it. It is a follow-along, of
  [this video](https://youtu.be/ZbtVVYBLCug): someone has to list its poses, with zones for those that take strength.
- **Start the video of a block at its own chapter**, if you miss seeing an exercise just before you do it. A video now always starts at its beginning.
- **More blocks and pairings.** Composed workouts are only as good as these. Most metcons have no skill block, and most partner
  metcons are not paired with anything.
- **Compare our exercises with [SetLift’s library](https://setlift.app/exercises)**, which has 638: which ones we lack, and which
  substitutes it recommends, closest match first. Decide for each whether it suits us, and write our own texts.
- **More substitutes.** The more of them, the more a composed metcon can vary. Strength
  blocks stay as they are, as a substitute has no load.
- **Fill in the exercises of the one follow-along**, "Steel Mace Flow for Beginners". It can say them now, but someone has to watch the
  video: its page only names the rounds. Until then steering does not know what it trains, and what you avoid cannot rule it out.
- **Show the rounds of a flow.** A follow-along says its exercises, but not which are in which round, or when that starts.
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
- **Compare the library with [Muscle & Strength](https://www.muscleandstrength.com/)**, which has more than 1500 exercises, to proofread ours and
  find what it lacks. Read its terms first: free to read is not free to copy, so what we add is in our own words. The
  `publish` skill says how to review.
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
