# Feature map

What each feature is for, so that you can change one without breaking what it is meant to do.
It is written for agents. [product.md](product.md) has the goals and says how we decide, the
[glossary](../src/Wiki/Glossary.elm) the words, and [todo.md](todo.md) what is missing.

Each feature has:

- **Goal**: the goal in `product.md` that it serves. "Groundwork" is what the others need to
  work at all; do not add a feature there because it fits no goal.
- **Problem**: what the athlete struggles with without it.
- **How**: what the feature does about it.
- **On purpose**: choices that can look like a mistake or a gap. Do not "fix" them.
- **Check**: the tests and code to read first. Where a rule here has no test, look in the code.

## Keeping it up to date

- **Before you change a feature**, read its entry. Any change to what the athlete notices needs
  a [product decision](product.md#product-decisions): push back when it is vague, or goes
  against something here.
- **In the same change**, add an entry for a new feature, correct one that is no longer true,
  and remove one whose feature is gone.
- **Take the reasons from the conversation**: the problem the person described, and what they
  turned down. Write the reason, not who said it or when. If you do not know why something is
  as it is, ask, or leave it out. Never make up a reason.
- **A couple of lines each.** Only what the code cannot say: no lists of buttons, and no
  history of changes. A bug or a wish goes in `todo.md`.

## Deciding what to train

### Workout of the day

- **Goal**: No planning.
- **Problem**: planning a workout costs energy before you have even started.
- **How**: Today shows one workout that fits your filter, and you can start it within two taps.
  "Another workout" gives the next that fits.
- **On purpose**: the same filter and favourites give the same workout all day. What it is
  picked from is fixed once a day, so a download, or a workout you make, does not change it,
  and a workout that is retired today stays. Another filter or favourite starts from the day's
  own workout again. Until you set a filter, only workouts without equipment or a partner come
  up. Today does not compose workouts: it has one purpose.
- **Check**: `tests/Today/WorkoutOfTheDayTest.elm`, `tests/Today/ChoicesTest.elm`,
  `e2e/today.spec.ts`

### Filter

- **Goal**: It fits your situation.
- **Problem**: most workouts do not suit the time, equipment and company you have today.
- **How**: one sheet to say what you have. Today, the list of workouts and composing all go by
  it, and it is still there after a restart.
- **On purpose**: no filter is not the same as a filter with nothing chosen. Without one, the
  list shows every workout; with an empty one, it leaves out those that need equipment. Time
  counts the whole workout, up to its caps. With a partner you get only workouts for partners.
  Of a set with options, the equipment for one is enough.
- **Check**: `tests/Workouts/FilterTest.elm`, `tests/Workouts/FilterSheetTest.elm`,
  `src/Workouts/Filter.elm`

### Favourite equipment

- **Goal**: It works towards your goals.
- **Problem**: you want to use the equipment you like more often, without missing the rest.
- **How**: a star in the filter. Workouts that need it come up twice as often on Today, and
  first among the composed ones.
- **On purpose**: a favourite never hides other workouts. A star also says that you have the
  equipment, but you can uncheck that and keep the star, for when you train somewhere else.
  With fewer than two other workouts it changes nothing, so that no workout comes twice in a
  row.
- **Check**: `tests/Workouts/FavouritesTest.elm`, `tests/Workouts/FilterSheetTest.elm`

### History

- **Goal**: It works towards your goals.
- **Problem**: what is right for you today depends on what you trained before, and Coach has to
  know that.
- **How**: below today's workout, each day before with its workout of the day, and those you
  did highlighted.
- **On purpose**: the filter changes only today. A workout is done when the clock ends its last
  block, not when you start it or stop early. A day keeps the last workout you got and all you
  did, and asking for another does not replace one you did. A day on which you did not open the
  app is not there. It saves names too, so that a workout that is gone can still be shown. It
  does not change which workout you get yet.
- **Check**: `tests/Today/HistoryTest.elm`, `e2e/today.spec.ts`

### List of workouts

- **Goal**: It fits your situation.
- **Problem**: sometimes you know what you want, or want to choose for yourself.
- **How**: every workout, to search by name, format, equipment or exercise. "Pick one for me"
  opens one of those shown, for when you cannot decide.
- **On purpose**: the search and the filter count together, and the search is still there when
  you come back.
- **Check**: `tests/Workouts/ListPageTest.elm`, `e2e/workouts.spec.ts`

## Making your own

### Your own workouts, blocks and exercises

- **Goal**: It fits your situation.
- **Problem**: a workout is nearly right, but you want another exercise, other repetitions or
  another time.
- **How**: change a copy of any workout, block or exercise. It is for adapting what is there,
  and that should be the easy way. It is not yet: other repetitions take a copy of the block,
  which you then put into a copy of the workout. You can also still start from nothing, which
  is not what it is for: do not extend that. Some of it is
  [still open](product.md#open-questions).
- **On purpose**: changing something from the library always makes a copy. Your own stay on
  your phone, so nobody's content needs moderating. You cannot delete what something else of
  yours uses, or turn a block into a kind that breaks a workout. What cannot be read is kept
  and never saved over, for a version of the app that can. What you typed is still there when
  you come back from another screen.
- **Check**: `tests/Library/OwnTest.elm`, the `EditPageTest.elm` files, `e2e/own.spec.ts`

### Blocks and pairings

- **Goal**: No planning.
- **Problem**: it takes experience to know which blocks go well together.
- **How**: blocks can be used in many workouts, and name those they go well with. The editor of
  a workout suggests these, and puts each where it belongs.
- **On purpose**: a pairing counts both ways, also when only one of the blocks names it. A copy
  keeps the pairings of the original.
- **Check**: `tests/Workouts/WorkoutTest.elm`, `src/Workouts/Block.elm`, `e2e/own.spec.ts`

### Composed workouts

- **Goal**: It fits your situation.
- **Problem**: the library runs out, most of all when you have little time or equipment.
- **How**: the screen where you make a workout can put one together from blocks that fit your
  filter. It starts from a main block, then adds a warm-up, another main block and skills while
  there is time.
- **On purpose**: it follows the pairings and is not random; only the warm-up can do without
  one. A metcon has a substitute on some days, for variety, and always when you lack the
  equipment. That substitute is part of the prescription, so it is Rx. Strength never gets one,
  because a substitute has no load. It never composes over blocks you chose yourself.
- **Check**: `tests/Workouts/ComposerTest.elm`, `tests/Workouts/EditPageTest.elm`

## Doing it

### Briefing

- **Goal**: It coaches.
- **Problem**: with the clock running, it is too late to find out what an exercise is or what
  the format means.
- **How**: every block before you start, with its format explained and every exercise a link to
  how it is done.
- **On purpose**: rounds are written as one, such as 21-15-9, only when nothing but the
  repetitions differs. Starting stays in reach at the bottom, and the tabs stay too, so that
  nothing jumps on the way to it.
- **Check**: `tests/Workouts/PrescriptionTest.elm`, `tests/Workouts/PageTest.elm`,
  `e2e/workouts.spec.ts`

### Options, scalings and substitutes

- **Goal**: It fits your situation.
- **Problem**: a prescription is the same for everyone, but your level and equipment are not.
- **How**: in the briefing, or on the page of an exercise opened from it, pick an option, or
  choose a scaling or a substitute. One tap changes it back.
- **On purpose**: an option is Rx, because the board lets you choose; any change is scaled. The
  rating is said of each block, never of the whole workout. A substitute can take more or less,
  such as twice as many single-unders, but a time stays the same, and the load goes away. Your
  changes belong to one block of one workout. A substitute need not work the other way round.
- **Check**: `tests/Workouts/AttemptTest.elm`, `tests/Workouts/PageTest.elm`

### Clock

- **Goal**: It works from across the room, and it coaches.
- **Problem**: during a workout you should not have to work out what comes next, or look for a
  small button with sweaty hands.
- **How**: takes you through one block at a time, readable from the floor and by ear: large
  time, a colour for work and for rest, the sets of this round, and beeps before each phase
  ends.
- **On purpose**: ten seconds to get ready. You tap for a round only when the clock cannot know
  that it is done. During a rest it shows the sets of the next round. You can skip a block only
  while paused, and a running clock has no links to the wiki, so that a stray tap does no harm.
  Its buttons are wide and stacked, unlike on any other screen. Work and rest have the same
  colours in every theme.
- **Check**: `tests/Clock/PageTest.elm`, `tests/Clock/TimelineTest.elm`, `e2e/clock.spec.ts`

### Clock in the background

- **Goal**: It works from across the room.
- **Problem**: you look something up, change the music or the phone locks, and lose the clock.
- **How**: it goes on in a bar above the tabs until you stop it, and the screen stays on while
  it runs. In the Android app, a notification shows it outside Coach, beeps and can pause it.
- **On purpose**: only the web app decides, and Android follows: a press on the notification
  goes to the web app first. Android gets everything still to come at once, because Android
  slows the web app down in the background. Music gets quieter for a beep and pauses with the
  clock, in any player and without asking for a permission. In a browser the clock is silent in
  the background, and shows the right time when you come back.
- **Check**: `src/Clock/Phone.tla`, `tests/Clock/PageTest.elm`, `e2e/phone.spec.ts`,
  `e2e/browser.spec.ts`

### Score and result

- **Goal**: It works towards your goals.
- **Problem**: you want to know how it went, without counting while you train. Later, Coach
  needs it too, to choose what comes next.
- **How**: when a block ends, the clock shows its score, its rating, and splits if you ended
  the rounds yourself.
- **On purpose**: it asks only for what the clock cannot know, such as extra reps or the
  heaviest load. A warm-up or a skill block has only been completed. A skipped block has no
  result.
- **Check**: `tests/Clock/PageTest.elm`, `src/Workouts/Score.elm`

### Timer

- **Goal**: It works from across the room.
- **Problem**: you want to time something that is not a workout in the app.
- **How**: the same clock, set by hand to any format.
- **On purpose**: it has no score and does not end up in the history. It is not a second kind
  of clock.
- **Check**: `tests/Timer/PageTest.elm`, `e2e/timer.spec.ts`

## Learning

### Library and exercises

- **Goal**: It coaches.
- **Problem**: you do not know an exercise or a word, and do not want to know beforehand which
  of the two it is.
- **How**: one list of both, with one search. An exercise has its steps, equipment, videos,
  skills, scalings, substitutes and the workouts with it.
- **On purpose**: matches in the title come first. The workouts are not in this list: they have
  a screen of their own.
- **Check**: `tests/Library/EntryTest.elm`, `e2e/library.spec.ts`

### Wiki

- **Goal**: It coaches.
- **Problem**: the language of CrossFit shuts out whoever is new to it.
- **How**: every word has an article, and is a link wherever the app mentions it.
- **On purpose**: it is also the glossary of the code, so an article that disagrees with the
  types does not compile. A text links only the first mention of a word. Your own exercises are
  never linked: one called "Rest" would take over a word.
- **Check**: `tests/Wiki/`, [language.md](language.md), `e2e/wiki.spec.ts`

## Around it

### The shared library

- **Goal**: No planning.
- **Problem**: new workouts should not wait for a new version of the app.
- **How**: a server has the library. The app downloads it at every start and when you come back
  to it.
- **On purpose**: the app works fully without the server, from the copy it came with or the
  last download. What it cannot read is left out, and the rest is kept. Retired items are no
  longer offered, but still work where they are used. Your filter and favourites are never
  sent.
- **Check**: `tests/Library/DownloadTest.elm`, `server/`, [server.md](server.md)

### Updates

- **Goal**: Groundwork.
- **Problem**: installing an APK for every change is a chore, and a bad update could leave you
  without the app.
- **How**: the app downloads new screens in the background and shows them at the next start.
  One that does not start is undone.
- **On purpose**: nothing changes while you use the app. It asks for a new APK only when the
  native code changed, and until then keeps the newest web app that the installed one can run.
- **Check**: `src/Builds/Updates.tla`, `src-tauri/src/builds.rs`, `e2e/builds.spec.ts`

### Previews

- **Goal**: Groundwork.
- **Problem**: a pull request has to be tried on a real phone before it is merged.
- **How**: a link opens it in any Coach, and the settings show which one is running, switch
  between them and leave.
- **On purpose**: a preview is signed with another key and never installed as an update of
  Coach. Previews share a library apart from the real one, so that the code of a branch never
  touches that. The debug APK asks before it updates, so that a push does not change what you
  are testing.
- **Check**: `e2e/builds.spec.ts`, [server.md](server.md)

### Web app on the home screen

- **Goal**: Groundwork.
- **Problem**: there is no app for the iPhone, and you do not always have a network.
- **How**: the web app can be put on the home screen, and starts without a network.
- **On purpose**: a newer build waits until Coach is closed in every tab; reloading is not
  enough. Sound starts only after a tap, because an iPhone demands it.
- **Check**: `src/Builds/offline/Offline.tla`, `e2e/offline.spec.ts`, `e2e/browser.spec.ts`

### Light, dark and themes

- **Goal**: Groundwork.
- **Problem**: one look does not suit every room or every taste.
- **How**: follow the phone, or choose light or dark, and a theme.
- **On purpose**: a choice counts at once, and the app opens in it without a flash of another
  colour. Colours that mean something, such as work and rest, are not part of a theme.
- **Check**: `tests/Settings/LookTest.elm`, `e2e/settings.spec.ts`, [design.md](design.md)

### The look of iOS

- **Goal**: Groundwork.
- **Problem**: on an iPhone or an iPad, the web app looked like an app from another phone.
- **How**: the same screens there get the font, glass, tab bar and icons of iOS, from the first
  paint.
- **On purpose**: only the look differs, never what a screen does, and other platforms keep
  theirs. The icons are not Apple's own, because Apple does not let websites use them.
- **Check**: `src/ios.css`, `e2e/ios.spec.ts`, [design.md](design.md)

### Going back

- **Goal**: Groundwork.
- **Problem**: on a phone you go back without looking, and expect to be where you were.
- **How**: going back returns to the same place on the screen before, and closes an open sheet
  first.
- **On purpose**: a sheet has an address of its own, for Android's back button. After saving or
  deleting your own item, you go back past its editor, and never to a page that is gone.
- **Check**: `e2e/coach.spec.ts`, `e2e/own.spec.ts`, `tests/RouteTest.elm`
