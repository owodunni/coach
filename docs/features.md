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

What we have decided but not built is at the end, under [Planned](#planned).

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

### Introduction on first launch

- **Goal**: It fits your situation.
- **Problem**: a new athlete got only workouts without equipment, until they found the filter.
- **How**: the first time you open Coach three short lines say what it is, why you would use it, and that it fits you. After that it asks how much time you have, what equipment, and which exercises you love or avoid. Then Today shows a
  workout that fits. The time is your first [filter](#filter), and the rest is in your [profile](#profile), where you can change it.
- **On purpose**: the first screen asks nothing and has no more than those lines: the product owner wanted "just 3 short bullets with what coach is and why they should use it and how we personalize it". The introduction goes against "No planning", so it is quick, and comes only once. You can skip each question, or close it all with the cross. Without
  equipment the button says "No equipment", because that is an answer too.
  The length is chosen just above the button, because the product owner said: "For the time question its hard to reach the top. To solve we want to get the options lower on the screen."
  Every step looks like the first screen: "Questions title stay at the top then we can use a icon and a similar icon layout to move the interactive elements further down on the screen."
  The icon is smaller on a low screen, and gone where it would push the choices out of sight. We tried equipment and exercises without it: "The icons on all three screens was better!"
  The exercises look and work like the [Exercises tab](#exercises-and-words), with its search and chips, "so they can search for more". Those people feel most about are in a section "Popular", "and then the others below",
  each only once. A search or a chip shows one list. Both icons are in every row, because no row leads to a page where you could avoid it. There are no words and no filter on equipment here, as the question before asked about that: the list leaves out those that need equipment you did not check;
  what you chose for one of those stays in your profile.
  Each answer is saved at once, so closing it half-way keeps what you chose. When the app is closed half-way, it starts again if you had
  answered nothing, and is over if you had.
  Who already has something saved does not get it after an update. Opening Today always saves something, so that is everyone who saw it once. Today's workout is
  picked after the questions: one picked before would count as shown, and steering would avoid it.
  A new install gets it from the web app in the APK, so main builds a new APK for every change to the screens. One from before the introduction
  opened Today and offered a restart, and after that it was no longer the first launch.
  Who opens a link to a workout or an article on a new install gets that, and no introduction after it.
  A press on a grey icon says why in a [toast](#undo-in-a-toast), as everywhere. [What your first star does](#what-your-first-star-does) is not explained over
  it, but still comes later, as it says more. A notice about the app waits until it is over.
- **Check**: `Library.Storage.isFirstLaunch`, `tests/Library/StorageTest.elm`, `tests/NavigationTest.elm`, `e2e/introduction.spec.ts`

### Workout of the day

- **Goal**: No planning.
- **Problem**: planning a workout costs energy before you have even started.
- **How**: Today shows one workout that fits your filter, and you can start it within two taps.
  "Another workout" gives the next that fits.
- **On purpose**: there is randomness to it, but the same input always gives the same workout. The input is the date,
  your filter, your favourites, what you avoid and what you trained, or were shown, on the days before. So it stays all day, also
  after you did it. Doing another workout does not change today's: it counts from tomorrow. All else being equal, a
  [composed](#composed-workouts) one, or one with a [substitute](#substitutes-for-what-you-cannot-do) from Coach, is less likely than another from the library or your own. What it is
  picked from is fixed once a day, so a download, or a remix you make, does not change it, and
  a workout that is retired today stays. Another filter, or a star for equipment, starts from the day's own
  workout again. So does avoiding it, or an exercise or a main block that it has, and taking such a choice back, when you did not do the workout yet. Any other [favourite](#favourites-and-what-you-avoid) keeps it. Until you set a filter, only workouts without a partner come up, for the equipment you
  have: none, until you say so.
- **Check**: `tests/Today/WorkoutOfTheDayTest.elm`, `tests/Today/ChoicesTest.elm`,
  `e2e/today.spec.ts`

### Steering

- **Goal**: It works towards your goals.
- **Problem**: you want variety, and the workout of the day could be yesterday's again, or train the same.
- **How**: you never get a workout similar to yesterday's while there are others to choose from. After that, you do not get one with a main
  block of the last seven days while there are others. Similar means that it has the same main block, or that at least half of the main zones of the two together are in both.
- **On purpose**: yesterday's workout of the day counts also when you did not do it, and so does what you did instead. Of the workouts you skipped with "Another workout", only the last one you got counts.
  "Not similar to yesterday's" goes before the seven days: when few workouts fit your filter, one of four days ago is better than one like yesterday's.
  A block with substitutes is still the same block. When nothing else fits your filter, the one from longest ago comes back, and yesterday's itself at last,
  because there is a workout for today as long as one fits. Of what is left, it takes the half that is least similar to what you trained in the last three days,
  because always the best one gave few different workouts. It hides none: "Another workout" gets to the others last.
  We steer, we do not program. Being heavy again, or about as long, counts a little. It goes by what you trained, not how hard it
  was: that takes more questions than we want to ask, and a guess would often be wrong. Later, a workout may make
  another more likely, as when a box has the same strength or gymnastics come back over a couple of weeks with another load.
- **Check**: `tests/Today/SteeringTest.elm`, `tests/Today/WorkoutOfTheDayTest.elm`, [results.md](results.md)

### Filter

- **Goal**: It fits your situation.
- **Problem**: most workouts do not suit the time, equipment and company you have today.
- **How**: one sheet to say what you have. Today and the list of workouts both go by it, and it
  is still there after a restart. When you lack the equipment for an exercise, a [substitute](#substitutes-for-what-you-cannot-do) takes its place.
- **On purpose**: no filter is not the same as a filter with nothing chosen. Without one, the
  list shows every workout; with an empty one, it leaves out those that need equipment.
  Clearing the filter keeps your equipment, because you still have it tomorrow: Today goes by it,
  and the list does not until you choose something again.
  Time counts the whole workout, up to its caps. A workout fits in the minutes and fills at least half:
  before, 30 minutes could give you 4, and "45+ min" had no end. Half is enough, because no clock counts
  setting up and resting between blocks. The cost is variety: without equipment fewer workouts are left for
  half an hour.
  The times are ≤15, 30, 45 and 60+. Before, there were also 10, 20 and "Any", and it was hard to choose the right one.
  60+ says that you have an hour or more, and gives what takes longer than 45 minutes. Were it only what takes
  over an hour, a workout of 50 minutes would fit none of them, and there would be few: to find a long workout you should
  not have to list them all. A time you chose before becomes the nearest.
  ≤15 is everything up to 15 minutes, however short, and need not be filled: with "at least half" no time would find
  what is shorter. It can give you four minutes; 30 and 45 keep the rule, because that is too little when you have half an hour. The sign says it, as the plus does for
  60+; "-15" looks like a negative number.
  There is no "Any": as with the styles, nothing chosen means any, and a second tap takes a choice off.
  You can choose several times, and a workout has to fit one of them. Another time only adds composed workouts, and
  takes none away, until you have them all: every time, or every style but yoga, is the same as none, because neither rules
  anything out. So it says "Any length" then too.
  A warm-up does not bring a workout between two times that do not meet.
  Beside their title it says how long the workouts take, such as "≤15 or 23–45 min", or you would not know what a time
  allows. The other choices have no such text: with one beside every title the sheet was cluttered.
  A choice has no check mark when it is chosen: it moved what was beside it, which was disorienting. The colour
  has to say it alone. Of our own colours, a dark tint of the theme looked disabled, a contrasting hue stood out too much, and a neutral grey
  looked bad, so it is the one of Google's default scheme. The accent is for the main button. What changes from day to day comes first, and
  equipment last. On Today the button is beside
  "Start workout", small and grey, because starting is what you mostly do. It shows your time, or with several the shortest and the longest workout (with both ≤15 and 60+ there is neither, so it says what is between them: "≤30, 45+"), as we take that to
  change more from day to day than your equipment. When no workout fits, it is the wide button. In the lists it is
  beside the search field: inside it, it seemed to work only while you search. It is not in the top left corner,
  where you expect the way back and a thumb hardly reaches, nor a row of chips above the workout, which takes room
  to repeat what you know.
  The checkbox of a group of equipment checks all of it, or none, as in the filters of the Exercises tab: in a gym you have whole groups, and
  one tap for each piece is too much. A tap on the name of a group only unfolds it. The names of what you chose are not
  below it: that line came and went as you chose, and moved everything under it. The checkbox says whether you have all, some or none. With a
  partner you get only workouts for partners. Of a set with options, the equipment for one is
  enough. The groups of equipment come from the server, so that we can change them without a new version of
  the app: a macebell among the odd objects was hard to find. A group without equipment is not shown.
  An odd object, such as a rock or a packed bag, is equipment too. It was not, as you can find one anywhere, but then
  Rock and fold came up for someone who had neither dumbbells nor anything else with some weight.
  You can choose several styles, and none means any. A workout whose main blocks differ in style is
  CrossFit: deadlifts and then a Tabata is what a box does. Tabata is HIIT, but the filter keeps them
  apart, because staying on an exercise or two is another workout than eight different ones.
  Yoga only comes when you choose it, also as one block of a workout: who opens Coach for CrossFit would not expect it, and steering
  would suggest it after every hard day, because a stretch trains no zones. Without a filter the list has it, as it has everything. Calisthenics comes unasked, because strength without equipment
  suits whoever trains at home. It is only for strength and skill: a metcon with your own weight, such as Cindy, stays CrossFit, or the two would
  be hard to tell apart.
  A warm-up, a skill and a cool-down are chosen from the start, and taking one off means that you get none of it: a choice is
  not a wish, because "must have a skill" would leave fewer workouts with every choice. They are chips, as a list with checkboxes like that
  of the equipment was too much for three. The main kinds are not there. A workout from the library with a kind you took off
  is left out as a whole, not shortened. Without warm-ups there is none before strength either, because you chose that yourself.
- **Check**: `tests/Workouts/FilterTest.elm`, `tests/Workouts/FilterSheetTest.elm`,
  `src/Workouts/Filter.elm`

### Substitutes for what you cannot do

- **Goal**: It fits your situation.
- **Problem**: with little equipment you never see most of the library, although you could do much of it with another exercise.
- **How**: when you lack the equipment for an exercise, or [avoid](#favourites-and-what-you-avoid) it, Coach puts in the first substitute that you can do. Without
  one, or when it needs more than two, the workout is left out. The name says what came in, a line below it why, and the briefing what it is instead of. One tap takes it back.
  Where the name lists the exercise, the substitute takes its place: “Sit-ups, then push-ups”. Otherwise it comes after “with”, as in “Annie with jumping jacks”.
- **On purpose**: it is one rule for both, so that they work the same. The block is scaled, because it is not as prescribed. A load stays only where the exercise does.
  Strength gets no substitute, because that has no load, and a [follow-along](#follow-along) none, because the video goes on as it is. Of a set with options one is enough,
  so it gets a substitute only when you can do none of them. When the first substitute is the only one for another exercise of the block too, the next one comes.
  A workout gets two at most, because with more it no longer feels like the same one: “Fran with dumbbell thrusters and bent-over dumbbell rows” is still Fran, but Wes with
  four substitutes is not Wes. An exercise that comes more than once counts as one, and what you chose in your remix does not count. A composed workout has the same limit, or one
  that was left out would come back like that. A block that comes for one you avoid counts too, but not a warm-up that Coach adds, because the limit is about the workout itself.
  A composed workout that you starred before there was a limit stays as it is.
  Such a workout is half as likely as one from the library as prescribed, like a [composed](#composed-workouts) one: with the same chance, someone with dumbbells had one on more than half
  of the days, and those that fit as prescribed were crowded out. When the same
  main blocks can also be composed with the same substitutes, only the one from the library comes, because it is the same to you and would have twice the chance.
  A note, such as “1.5 × your bodyweight”, comes after what the substitute is instead of, because it was written for that exercise.
  “Sit-ups, then handstand push-ups with push-ups” was a weird name for a workout that is just the names of its exercises. So the substitute takes the place of the exercise in the
  name of a block, of a workout and of your [remix](#remixes), but only where the name is a list with the exercise in it: “Slow push-ups” keeps “with”, and so does
  a workout with another main block that still has the exercise. Only a plural is replaced, because “run” can be a verb: “Sit up and run, twice” would become “Sit up and rowing, twice”. A lighter load or another scaling keeps “with”, because the exercise stays. A remix from before keeps its name until you change it.
  The list of workouts does this only for equipment, and only while you filter: it shows what you avoid too, but never puts that in. A workout that fits as prescribed is shown
  so. The original is there when you clear the filter, and behind the line below the name.
- **Check**: `tests/Workouts/MadePossibleTest.elm`, `tests/Workouts/ListPageTest.elm`, `tests/Today/WorkoutOfTheDayTest.elm`, `e2e/today.spec.ts`

### Equipment in the profile

- **Goal**: It fits your situation.
- **Problem**: the equipment you have was only in the filter, below what you choose for a day, so
  it was hard to see and change what the app thinks you have.
- **How**: the [profile](#profile) names all of it, and leads to the list where you check and star it.
- **On purpose**: it is the list of the filter, not a second one, so a change in one place is a
  change in the other. The filter keeps it, for when you train somewhere else.
- **Check**: `e2e/profile.spec.ts`

### Favourite equipment

- **Goal**: It works towards your goals.
- **Problem**: you want to use the equipment you like more often, without missing the rest.
- **How**: a star in the filter. A workout that needs it for more than the warm-up has six times
  the chance of the same one without.
- **On purpose**: a favourite never hides other workouts. A star also says that you have the
  equipment, but you can uncheck that and keep the star, for when you train somewhere else. [Your first star](#what-your-first-star-does) says so.
  It counts for composed workouts too: one whose substitute brings in your favourite is more likely than the same workout
  without it, although a composed one is otherwise less likely. Six was chosen in a simulation: with three, a star gave fewer days with your
  equipment than we were used to, and more than six hardly adds any. That is not six times as many days: steering comes first, and still
  keeps similar workouts apart.
- **Check**: `tests/Workouts/FavouritesTest.elm`, `tests/Workouts/FilterSheetTest.elm`

### Favourites, and what you avoid

- **Goal**: It works towards your goals.
- **Problem**: some exercises, blocks and workouts you look forward to, and others you never want to do. You had to change them or ask for another each time.
- **How**: a star makes an exercise a favourite: on its page, in the Exercises tab, on the page of a block and in the briefing of a workout, also on Today. A block and a workout have one on their pages and in every list of them, and Today beside the name of its workout. An icon on its page avoids it. A favourite makes workouts with it more likely. What you
  avoid is not in the workout of the day: Coach puts in a [substitute](#substitutes-for-what-you-cannot-do), or leaves the workout out. The Exercises tab, the list of workouts and that of the blocks
  show what you chose.
- **On purpose**: the star is in more places than the icon to avoid, because favourites are chosen readily, and avoiding mostly comes from injuries. In a list, what
  you avoid has that icon in place of the star, and a press takes that back, because you expect to press it where you see it. You start to avoid one only on its page. There, both icons are always in the corner, and
  you take one back before you choose the other: with a star on, the icon to avoid is grey, and the other way around. A press on a grey one changes nothing, and a toast says why. At first choosing one took the other away, and its place stayed empty. The product owner said: "We should
  always show all icons on the top bar but disable the once that can't be pressed". The bin of [your own](#remixes) is grey while it is a favourite, because you would lose what you said you like. What you avoid can be deleted. Choosing either also closes the question to delete it. [Your first star](#what-your-first-star-does) says what that does. Nothing on the page moves when you choose. Avoiding is only for that exact exercise, not its variations, because you can avoid those the same way: with burpees avoided you still get burpee pull-ups. A favourite hides nothing, weighs as much as [favourite equipment](#favourite-equipment), and does not count in a warm-up.
  Two in a workout, of either kind, count as one. Avoiding counts in every kind of block, the warm-up too. The substitute is scaled, because
  Coach changed the workout for you, and you can take the exercise back in the briefing; in a [composed workout](#composed-workouts) it is
  still Rx, unless you starred that before, and so it is in the warm-up that Coach adds. A [follow-along](#follow-along)
  that does not say its exercises stays. Where a set has options, one that you do not avoid is enough. A workout with what you avoid is still in the
  list, and you can start it. Something is a favourite or avoided, not both. Choosing one keeps today's workout, with your changes: you
  look up any exercise, and a star on it should not throw away what you did. Only when you avoid one that today's workout has, or no longer avoid
  one that Coach put a substitute in for, does it start from the day's own workout again. In the second case, a workout that you changed stays too. A workout that you did stays, so then it counts from the
  next. "Another workout" always goes by the new choice.
  With an exercise avoided, nothing may be left: Today then says what you can change, without saying
  which of them is to blame, and leads to the exercises, blocks and workouts you avoid. What is saved can later say why you avoid an exercise.
- **On purpose, in the lists**: your favourites are in a section above the list of exercises, blocks or workouts, and again in the list itself, which stays in its normal order. At first
  they moved to the top of the list, away from under your thumb. In the list, the row that you star stays where it is on the screen: the list scrolls by as much as the
  section grows, before you see it. It cannot when you take a star back at the very top. For a moment after a tap on a star the list ignores the next one, because the second tap of an
  accidental double tap would take the star back, star the row that came up, or star what you just no longer avoid. The section changes at once, not when you come back, because you want to find a favourite on top right after you starred it.
  It has the favourites that fit the filter. With the chip Favourites or Avoided on, or while you search, there is only one list, because few are left and each would come twice.
- **On purpose, for blocks and workouts**: a favourite workout is picked more often, and so is every workout with a favourite block. Two favourites in a workout still count as one. A warm-up that
  is a favourite itself does count, although the exercises in a warm-up do not. A workout you avoid is never the workout of the day, but its blocks can still be in others.
  One with a main block that you avoid is left out. For a warm-up or a cool-down, Coach puts in another and keeps the workout. For a skill block it is other practice that
  goes well with the workout. When none fits, or a warm-up is left, it goes without. The new one follows the same rules as a [warm-up for today](#warm-up-for-today), so it can be
  exchanged with one tap. That makes no remix, as it is not your change. When you avoid one of these in today's workout, only that block changes: your own changes and the main blocks stay.
  A block has no star in the briefing: it is on the page of the block, one tap away.
  A [composed workout](#composed-workouts) has a star too, because the product owner said: "It should be possible to favorite composed workouts."
  At first it had none, as it may never come back. Now the star brings it back: it is in the list of workouts and can be the workout of the day on every day that it
  fits, by the same rules as any favourite. One in the library can have the same name, so its line in the list starts with "Composed". Without
  one of its blocks it leaves the list. It cannot be avoided, because without a star it does not come back: its icon to avoid is always grey, and a press says that you avoid its blocks.
  The star of a workout is for that one, also when Coach put
  a substitute or another warm-up in it, but not for your remix of it, which has its own.
  Every workout counts once, also a favourite that is in the list twice, and "Pick one for me" picks it no more often than another.
  Under "Avoided", the [filter](#filter) does not count in the list of workouts: Today leads there when nothing fits that filter, and then you have to see all that you avoid.
- **Check**: `tests/Preferences/PreferenceTest.elm`, `tests/Today/WorkoutOfTheDayTest.elm`, `tests/Workouts/ListPageTest.elm`, `tests/Library/CollectionTest.elm`,
  `e2e/exercises.spec.ts`, `e2e/library.spec.ts`

### What your first star does

- **Goal**: It works towards your goals.
- **Problem**: a star and a circle with a line do not say what they do to the workout of the day.
- **How**: the first time you star or avoid an exercise, a block or a workout, or star equipment, a sheet shows the icons and says what each does, with the name of what you pressed. "Got it", a tap beside the sheet,
  a swipe and Android's back close it, and "Read more" leads to its article in the wiki. That leads on to the one about [picking a workout](#wiki), which says in which step a favourite and what you avoid count: the product owner expected "a link to how workouts are picked" there.
- **On purpose**: at first a toast said it at every press on a page, and before that a line below the title, which moved all that is under it when it came. The product owner said: "Tested 100 rather than having the
  toast to explain favourite and unfavorit popup everyone its pressed have a modal pop up the first time." And: "If one have been seen the others can still be shown when they interact with that
  feature." So each of the four comes once, because they do different things, and the phone remembers which you saw as soon as it shows. "Equipment stars also get a modal first time", with only the star, as you do not avoid equipment.
  The heading beside the circle is only "Avoid". At first it also said that you find it on its page, but "it's too much". The texts give the name, because "it" was not clear: "Workouts with it are the workout of the day more often." A [composed workout](#composed-workouts) says there that you avoid its blocks instead, and no other workout does.
  Your press counts at once: the sheet only explains it, so taking a choice back never opens it. A second tap right after the first does nothing, because an accidental double tap would close the sheet or take the star back.
  It lies over the whole screen on a tablet too, where other sheets are in the side panel, because there is no "outside" to tap there. What is under it stays as it was, also the filter with the star you pressed, and going back from the article leads there too.
  Its words are no links, so that there are only two things to do. The stars on the [wheel in the wiki](#wiki) do not open it.
- **Check**: `e2e/preferences.spec.ts`, `tests/AddressTest.elm`

### Undo in a toast

- **Goal**: It works towards your goals.
- **Problem**: when you take back a star or what you avoid, the row can leave the list, and another comes under your finger. An accidental double tap then changed that one too, and you
  did not see which.
- **How**: a toast at the bottom says for five seconds what changed. It has "Undo" when what you tapped is gone from the screen: a row that left its list, or
  [a block that you removed](#adding-and-removing-blocks).
- **On purpose**: choosing a favourite has no "Undo", because nothing leaves: undo is there to get back in what left, such as after a double tap in the list of your favourites. In
  the whole list the row stays under your finger, so there is no toast at all when you star it, and neither is there for the star of equipment. At first both had one.
  Taps are not slower, and only the [whole list](#favourites-and-what-you-avoid) ignores a second one, as it has no "Undo". There is only one toast at a time: a new one takes the place of
  the old, so after a double tap "Undo" takes back the second tap, the accidental one. It puts back everything as it was before that tap, also today's workout.
  A press on a grey icon in the corner shows a toast without "Undo", which says why nothing happened.
  It lies over the screen, so that no row moves, and above the wide button, so that you can still press that. It is as wide as the screen, so that "Undo" is always in the same place. At first it was only as wide as what it says, to hide little.
  It goes when you open another screen or change something else, and it stays while you are on it with a keyboard.
- **Check**: `e2e/exercises.spec.ts`, `e2e/today.spec.ts`, `e2e/remix.spec.ts`

### History

- **Goal**: It works towards your goals.
- **Problem**: you want to see what you did, and what the days before had for you.
- **How**: below today's workout, what you did today, and then each day before with its workout of the day.
  Those you did are highlighted, and so is today's workout itself once you did it. Below the name is how it went, in the words of the clock.
- **On purpose**: today is there only once you did a workout, whether that is the workout of the day or another. The filter changes only today. A workout is done when the clock ends its last
  block, not when you start it or stop early. It belongs to the day you started it, also when you train past midnight. A day keeps the last workout you got and all you
  did, and asking for another does not replace one you did. A day on which you did not open the
  app is not there. It saves names too, so that a workout that is gone can still be shown, and
  the main blocks, so that it still steers. Only main blocks say how they went, each with its name when there are more, because a warm-up is only
  completed. A workout that you stopped says how far you got, without being done: it is what you did that day. A block that you stopped within two minutes
  says nothing, as in the [profile](#profile). What
  Today showed you also [steers](#steering) the next workouts of the day, together with the [results](#results).
- **Check**: `tests/Today/HistoryTest.elm`, `e2e/today.spec.ts`

### List of workouts

- **Goal**: It fits your situation.
- **Problem**: sometimes you know what you want, or want to choose for yourself.
- **How**: every workout, to search by name, format, equipment or exercise. "Pick one for me"
  opens one of those shown, for when you cannot decide. A [composed workout](#composed-workouts) is there once you star it.
  Chips show only your [favourites or what you avoid](#favourites-and-what-you-avoid), and favourites are above the list as well as in it.
- **On purpose**: the search and the filter count together, and the search is still there when
  you come back. Only the first rows are drawn, and more as you scroll, so that the list is as
  fast in a large library; the lists of blocks and the Exercises tab do the same. In all three the search takes the
  place of the title in the bar as you scroll, so that it and the filters are always there. When you type, the list goes back to its start,
  or you would be in the middle of what you find.
- **Check**: `tests/Workouts/ListPageTest.elm`, `e2e/workouts.spec.ts`, `e2e/coach.spec.ts`

## What a workout is made of

### Blocks and pairings

- **Goal**: No planning.
- **Problem**: it takes experience to know which blocks go well together.
- **How**: blocks can be used in many workouts, and name those they go well with. A
  [composed workout](#composed-workouts) follows these. Their list has the chips "Favourites" and "Avoided" too, so that Today can
  lead to the blocks you avoid when nothing fits. Your favourites are first of their kind.
- **On purpose**: a pairing counts both ways, also when only one of the blocks names it.
- **Check**: `tests/Workouts/WorkoutTest.elm`, `src/Workouts/Block.elm`

### Warm-up for today

- **Goal**: No planning.
- **Problem**: hardly any workout in the library has a warm-up, so you had to think of one yourself.
- **How**: the workout of the day gets one by itself: one that is paired with its blocks, or else a
  general one. A swipe or its cross removes it, and leaves a way to [add one](#adding-and-removing-blocks) in its place. Once you unfold it, it has a button for
  another one.
- **On purpose**: it is always there, without asking. It counts towards the time in your filter, so
  there is none when none fits, as when the workout leaves no time for it: leaving such workouts out would leave
  almost nothing for ten minutes. Today then says so, as you could not tell why it was missing. Before strength you
  should not go without, so there the shortest one comes on top of your time, and Today says that too. When your [filter](#filter) leaves out
  warm-ups there is none at all, and "Add a warm-up" is in its place. Another one can be
  had with one button, instead of removing it and looking for one in the list of blocks. That makes no remix either. A warm-up
  that you added yourself, or that is in your remix, has no such button. Only today's workout gets one, not those you open from the list. It
  makes no remix, as it is not your change. A remix whose blocks you chose yourself gets none, and
  without the warm-up it is the workout itself again, also when it is a composed one. Its id says what it is made of, like that of a composed workout.
- **Check**: `tests/Workouts/WarmedUpTest.elm`, `src/Today/WorkoutOfTheDay.elm`

### Adding and removing blocks

- **Goal**: It fits your situation.
- **Problem**: today's workout can miss something you want to do, or have a block too many.
- **How**: add a block to today's workout on its page, which then takes you to Today. It can be taken
  out there again. Today ends with a way to the list of blocks, which has a search and a choice of kind. A swipe to either side removes a block in the briefing, or its cross on a large screen;
  "Undo" in a [toast](#undo-in-a-toast) brings it back. The blocks below move up at once. Either makes a [remix](#remixes).
  When you changed today's workout and it has no warm-up, such as when you removed it, "Add a warm-up" is in its place, and leads to the warm-ups in the list of blocks.
- **On purpose**: there was a cross on every block to remove it. The product owner said: "let's remove the X completely and only have the swipe to remove", because the cards
  look better without. On a large screen it is still there, for a mouse, in the top right corner of every card. On a phone only a screen reader and a keyboard find it. Nothing on the screen of a phone says that you can swipe yet:
  hints are in [todo.md](todo.md). A swipe needs no question first, because of the undo. That was in the place of the block at first, where it was in the way,
  so it went after two and a half seconds. Now every undo that goes away by itself is the same toast. "Add a warm-up" does nothing in the first moment, as a double click on the cross
  would press it. The list of blocks only leads to them: a plus on every row was too much, and you see what a block is before you
  add it. You come back to Today to see it in its place. The list has a search and kinds because the cool-downs came after hundreds of metcons. A block goes where it belongs, so there is nothing to move. Only blocks can be
  added, not a whole workout: in a workout, the name of a block leads to its page, which has the button.
  A button on each block there seemed too much. It stays Rx, because every block is still done as written. The
  last main block cannot be removed. A block that Coach gave a substitute today is still that block: its page offers to
  remove it, not to add it once more. Added blocks come after a plus in the name, and more than two are only counted: written like
  a changed exercise, they were easy to mistake for one, and filled the screen. A card always has the name of its block, also
  when the workout has the same one: for most workouts it is the only way to that page. Adding the warm-up again that Coach recommended
  today leads back to that workout, because then nothing is changed.
- **Check**: `tests/Workouts/RemixTest.elm`, `tests/Blocks/AddToTodayTest.elm`, `e2e/remix.spec.ts`, `src/Blocks/ListPage.elm`

### Composed workouts

- **Goal**: It fits your situation.
- **Problem**: the library runs out, most of all when you have little time or equipment.
- **How**: Coach puts workouts together from blocks that fit your filter, for Today. It starts
  from a main block, then adds a warm-up, another main block, skills and a cool-down while there is time.
- **On purpose**: it follows the pairings and is not random; only a warm-up or a cool-down that has no
  pairings at all can do without one. Its id says what it is made of, so that it need not be
  saved to be found again. That is also all that a [star](#favourites-and-what-you-avoid) saves of it. When Coach composes
  the same one that day, or the library has it, it comes only once. A metcon has a substitute on some days, for variety, and always when
  you lack the equipment. Another block has one only for what you [avoid](#favourites-and-what-you-avoid). That substitute is part of the prescription, so it is Rx. Strength
  never gets one, because a substitute has no load. Today and the page of the workout say that it is composed, with a link to
  the wiki, or you could not tell.
- **Check**: `tests/Workouts/ComposerTest.elm`

## Doing it

### Briefing

- **Goal**: It coaches.
- **Problem**: with the clock running, it is too late to find out what an exercise is or what
  the format means.
- **How**: every block before you start, each on a card of its own with its kind as a label, its format and every exercise a link to
  how it is done, with a star to make it a favourite. Today shows it too, so that you can start from there. Warm-ups, skills and
  cool-downs are folded until you tap them, so that the main blocks stand out.
  A main block that you did before has [your best](#your-best) in it.
- **On purpose**: rounds are written as one, such as 21-15-9, only when nothing but the
  repetitions differs. Starting stays in reach at the bottom, and the tabs stay too, so that
  nothing jumps on the way to it. All blocks used to share one card, with the kind in small text: it was hard
  to see what each was for and where the next began. The warm-up was the first thing you saw, and not what the workout is about. You should see the whole
  workout at a glance, as on the board of a box, without scrolling: so a folded card is one line, and what swaps the block, and
  the link to its page, come when you unfold it. A format is not explained here but leads to its article in the wiki, because whoever knows CrossFit
  knows it: an arrow that unfolded the explanation was one more thing to look at. The page of the block still explains it. The rows of exercises are lower than our other touch targets. The title of Today is not large, for the same reason. An amount is plain text
  before its exercise, as on the board: "4 Box jumps". It used to be in a green badge, where nobody could tell what the number meant,
  and then in a column of its own, where you wondered whether it belonged to the exercise. So the two are one text, and the names do not line up. Where rounds differ, "Rounds" is
  said once, above their numbers, because repeating it on every row hid what changes. Another warm-up is as open as the one before it.
  Each kind has a colour of its own, the same in every theme. They used to share the accent and one yellow, which were hard to tell apart, most of all in the gold theme.
  The kind, the time and the buttons of a card stay where they are when it unfolds: they used to move down
  when the arrow after the name made it two lines, which was distracting.
  A block with your changes stays open, or you would not see them, and taking one back would no longer be one tap.
- **Check**: `tests/Workouts/PrescriptionTest.elm`, `tests/Workouts/PageTest.elm`,
  `e2e/workouts.spec.ts`

### Options, scalings and substitutes

- **Goal**: It fits your situation.
- **Problem**: a prescription is the same for everyone, but your level and equipment are not.
- **How**: in the briefing, pick an option, or choose a scaling or a substitute. You can choose those two also on the page of an
  exercise opened from it. On that page the whole row chooses, and takes you back to
  where you opened it: Today or the workout. The book beside it leads to the page of the
  substitute. A set can offer a smaller target, meant for that block. One tap changes it back.
  A change makes a [remix](#remixes).
- **On purpose**: an option is Rx, because the board lets you choose; any change is scaled. The
  rating is said of each block, never of the whole workout. A substitute can take more or less,
  such as twice as many single-unders, but a time stays the same, and the load goes away. Only
  similar exercises are offered, because they keep what the workout is for. A substitute need
  not work the other way round. The row used to open the page of the substitute, with a small
  button to choose it: whoever tapped the row thought that nothing happened.
- **Check**: `tests/Workouts/AttemptTest.elm`, `tests/Workouts/PageTest.elm`,
  `e2e/remix.spec.ts`

### Remixes

- **Goal**: It fits your situation.
- **Problem**: what you changed was lost, and there were two ways to say that a workout is not
  quite right: a change that counted once, and a copy of your own.
- **How**: your first change to a workout saves a remix of it, with nothing to name or save. It
  is named after your changes and leads back to its original. Changing it again saves in the
  same remix, and changing everything back removes it. You can also delete it on its page, but a
  [favourite](#favourites-and-what-you-avoid) only once you take its star away.
- **On purpose**: the original stays, and can have several remixes. They are workouts like any
  other: in the list, and picked as the workout of the day, but those with the same main
  block do not come within seven days of each other while there are others. Making a change that you already have a remix with leads to that one.
  Picking an option makes no remix. The workout that you changed stays today's, also when it no
  longer fits the filter, until you ask for another. Going back leads to the remix where you
  changed the original. What it needs and trains goes by the exercises you do. Results stay
  when a remix is gone. Swapping and scaling exercises, and [adding and removing blocks](#adding-and-removing-blocks), are the
  only ways to change a workout: there were editors for
  workouts, blocks and exercises, and they were not good enough to keep. What people made with
  them still works and can be deleted, unless something else of theirs uses it. Your own stay
  on your phone, so nobody's content needs moderating. What cannot be read is kept and never
  saved over, for a version of the app that can.
- **Check**: `tests/Workouts/RemixTest.elm`, `tests/Library/OwnTest.elm`,
  `tests/Today/WorkoutOfTheDayTest.elm`, `e2e/remix.spec.ts`, `e2e/own.spec.ts`

### Clock

- **Goal**: It works from across the room, and it coaches.
- **Problem**: during a workout you should not have to work out what comes next, or look for a
  small button with sweaty hands.
- **How**: takes you through one block at a time, readable from the floor and by ear: large
  time, a colour for work and for rest, the round and its sets, and beeps before each phase
  ends.
- **Beside a video**: a workout can have a video that shows its sets one by one. It fills the screen with the clock in a bar above, because
  YouTube allows nothing on top of its player. The clock does not follow it, because you pause the video during your sets. It only waits for the
  video to begin, as loading and an advertisement are not your time, and you can start without. The player goes on from block to block, and has
  its own button for the full screen. You can make the video small, for when you know the sets but want to look something up. It floats over the whole clock like the
  picture in picture of a phone, and you drag it by its top edge to where it is not in your way: in a strip of its own it pushed the clock aside. An X closes it for the rest of
  the workout, and then the workout is like any other. Its buttons are above the player, not on it. The player is drawn at the 200 pixels YouTube asks for and then made smaller. Play, pause and stop stay at the right end of the bar: a button that came while you paused moved them. Between blocks, the bar leaves out your splits and the results so far. When the video cannot play, the clock fills the screen and starts at once.
- **On purpose**: ten seconds to get ready. It says "Round 2 of 3" and not the rounds left,
  which called the only round the last one. At your own pace, every round counts up from zero,
  as its split does. You tap for a round only when the clock cannot know that it is done. So in a block that asks for it, a round that is only a time, such as a
  hold of ten seconds, counts down and ends by itself: you cannot tap in a planche, and a strength block can have holds and repetitions with the same rest. You can still end it early. A block has to ask for it, because a stretch can be meant
  for as many goes as you need. The rest is also your time to get into the hold, as the clock does not wait for you.
  During a rest it shows the sets of the next round. In an AMRAP with rest, the round goes on after the
  rest instead, and the score is one for all the work together, because that is what a box means by "go on where you stopped". As
  intervals, nothing said so and nobody counted the rounds. You can still say during the rest that a round is done, for when you finish it just before the beep. You can skip a block only while paused,
  and a running clock has no links to the wiki, so that a stray tap does no harm. Its buttons
  are wide and stacked, unlike on any other screen. Work and rest have the same colours in
  every theme. On its screen, also on a tablet and with the score, Android's bars are hidden. After a swipe
  from the top or the bottom they stay until you come back to the clock: with bars that go away by themselves, Android takes
  the first swipe back to show them, and going back would take two. A video that fills the screen has those.
- **Check**: `tests/Clock/PageTest.elm`, `tests/Clock/TimelineTest.elm`, `e2e/clock.spec.ts`, `e2e/followAlong.spec.ts`, `e2e/phone.spec.ts`

### Follow-along

- **Goal**: It coaches.
- **Problem**: a flow with a macebell or a kettlebell is hard to follow from text, and the best ones are
  on YouTube. A clock beside a video that says when to work only distracts.
- **How**: a block can be a video that leads. It fills the screen in place of the clock, and its end ends the block. The briefing
  lists its exercises, to look them up before you start.
- **On purpose**: during the video there is no clock, no beeps, and no list of rounds or exercises, to keep it simple for now.
  It stays in the rotation, and the rules hold for it as for any other workout: [steering](#steering) goes by its exercises. They are filled in
  by hand. One that does not say them counts as training every zone when Coach chooses today's workout, and as none once you
  have done it. The list has no amounts, as the video says how long you go on.
  You cannot change its exercises, because the video goes on as it is. Turning the
  phone is up to you. The buttons are in a bar above the video, because YouTube allows nothing on top of its
  player. Going back in the video takes nothing from your result: it keeps the furthest you came. It has no
  notification: a video only plays inside Coach. We do not load YouTube's own script, because in the Android app that could use every
  native command.
- **Check**: `tests/Clock/PageTest.elm`, `tests/Workouts/PageTest.elm`, `tests/Today/SteeringTest.elm`, `e2e/followAlong.spec.ts`, `src/Clock/followAlong.ts`

### Clock in the background

- **Goal**: It works from across the room.
- **Problem**: you look something up, change the music or the phone locks, and lose the clock.
- **How**: it goes on in a bar above the tabs until you stop it, and the screen stays on while
  it runs. In the Android app, a notification shows it outside Coach and on
  the lock screen, beeps, can pause it, and has the "Round done" of the clock, or "Finish" in the last round.
- **On purpose**: only the web app decides, and Android follows: a press on the notification
  goes to the web app first. Android gets everything still to come at once, because Android
  slows the web app down in the background. Music gets quieter for a beep and pauses with the
  clock, in any player and without asking for a permission. You read the time and end a
  round without unlocking the phone, so the notification is not one of Android's silent ones, which it keeps off the
  lock screen; it still makes no sound of its own. A press ends only the round that the button
  was shown for, so that a late one does not end the next. A second press can still end the next round once the button
  is shown for that one. The round is beside the phase, where it stands out. A large pause or play icon
  says whether the clock runs, and is a button. It comes first on the collapsed notification, and is the only
  button there; "Round done" is on the expanded one. Android decides when to expand it. Its Live Updates always are, but
  cannot have our colours or layout; its media player, which Spotify uses, always is too, but would share its place and
  the buttons of your headphones with your music. In a browser the clock is silent in
  the background, and shows the right time when you come back.
  There is one clock, so starting another asks first: a stray tap used to lose the workout you were in. It asks
  only when you would lose something: work that has begun, a block still to come, or a part of the score you
  did not fill in. A clock that was only getting ready for its first block has nothing to lose. Otherwise the new one starts at once, because the way to a workout stays short. The question is a
  sheet, so going back closes it, and the clock goes on meanwhile.
- **Check**: `src/Clock/Phone.tla`, `tests/Clock/PageTest.elm`, `e2e/phone.spec.ts`,
  `e2e/browser.spec.ts`

### Score

- **Goal**: It works towards your goals.
- **Problem**: you want to know how it went, without counting while you train.
- **How**: when a block ends, the clock shows its score, its rating, and splits if you ended
  the rounds yourself. Under a scaled block it says what you changed, in the words of the briefing.
- **On purpose**: it asks only for what the clock cannot know, such as extra reps or the
  heaviest load. It asks for that only when a set still has a load with your picks and changes: a
  substitute has none, so a block with nothing else is scored by its format. A warm-up or
  a skill block has only been completed. A block that you stop halfway has no rating, because
  nobody can say yet whether it would have been Rx. It does show your changes, which are certain. An option that you picked
  is not among them, because it is Rx. The changes are smaller than the score, and on a phone on its side the time stays in view while
  you scroll through them, so that you see first how it went.
- **Check**: `tests/Clock/PageTest.elm`, `tests/Workouts/AttemptTest.elm`, `src/Workouts/Score.elm`

### Results

- **Goal**: It works towards your goals.
- **Problem**: to choose what comes next, Coach has to know what you did, and it was lost when
  the clock stopped.
- **How**: saves a result for every block on your phone while you train, so that closing the
  app loses less than a minute.
- **On purpose**: it saves the facts and works out the rest, such as the zones, when it is
  needed. Then a correction counts for older results too. A block that you stop halfway has a
  result; one that you skip before its work begins has none. What cannot be read is kept, and
  never saved over. You see them in the [history](#history), in the briefing as [your best](#your-best), and on the page of the block. What you trained is in your [profile](#profile).
- **Check**: `src/Workouts/Results.tla`, `tests/Workouts/ResultsTest.elm`,
  [results.md](results.md)

### Your best

- **Goal**: It works towards your goals.
- **Problem**: you did Cindy two months ago and do it again today, and nothing could tell you what to go for.
- **How**: a line in the briefing, at each main block you did before, says your best and when. The page of the block has your results, the newest first, with the best marked.
- **On purpose**: a result belongs to the block, so it counts in any workout. It is one line, and there is none for a block you never did, so that the exercises stay in
  sight. Only the same work is compared. Rx and scaled are not: the best Rx result is your best, and only without one the best scaled one, which says so. When you
  are about to do the block with changes, your best with those same changes comes first and says so, because a score with a band is no use to someone who does it on
  their knees. A substitute of a [composed workout](#composed-workouts) is part of its prescription, so its score is never the best of the block as prescribed. It does count for the
  same block with that substitute from the library, where it is called scaled. A block that you stopped is never your best, but is on the page of the block, unless
  you stopped within two minutes. Without a best, it says when you last did it, as with a block that you only complete, or when you counted no rounds:
  “0 rounds” is nothing to go for. Of results that are as good, the newest counts.
- **Check**: `tests/Workouts/EarlierResultsTest.elm`, `e2e/workouts.spec.ts`, [results.md](results.md#how-they-are-shown)

### Timer

- **Goal**: It works from across the room.
- **Problem**: you want to time something that is not a workout in the app.
- **How**: the same clock, set by hand to any format but a follow-along. An AMRAP gets rests when you set it to more than one time.
- **On purpose**: it has no score and does not end up in the history. It is not a second kind
  of clock.
- **Check**: `tests/Timer/PageTest.elm`, `e2e/timer.spec.ts`

## Learning

### Exercises and words

- **Goal**: It coaches.
- **Problem**: you do not know an exercise or a word. And with more and more exercises, a plain list no longer
  shows what there is.
- **How**: a list of the exercises, with one search. Chips show your favourites, what you avoid or one zone, or the words instead, and a sheet
  like that of the workouts chooses equipment. A star at the end of a row makes the exercise a favourite. The language of CrossFit is always above the list, as the way in to learn more. An exercise has its steps, muscles or zones, equipment,
  video, skills, scalings, substitutes, sources and the workouts with it.
- **On purpose**: the tab and its screen are called Exercises, with a dumbbell, because the product owner asked for it: "Library should be called exercises and have a different title and icon." It was the Library, with a book.
  What it does stayed the same, and so did its address, `/library`. The library is still all that everyone gets. The heading between your favourites and the list says how many
  exercises there are, so that it does not repeat the title. The words are only there when you choose them, because exercises are what you look for in the list. A search that
  finds no exercise but does find words says so, and shows them with one press. A word that also matches an exercise,
  such as “round”, is only there when you choose the words. A stretch has no zones and says so, which is not the same as an exercise that
  does not say. The link to look for a video is only there when there is none. Your [favourites](#favourites-and-what-you-avoid) are above the list and in it.
  In a search, matches in the
  title come first. The workouts are not in this list: they have a screen of their own.
  The list of exercises stays, with filters, instead of going away as it grows: it is where you
  see what the app has. Favourites and avoided are chips, right after "All", because the list has to be able to show only those, and a chip says that it does. The list shows
  what you chose, so what you take off leaves it at once.
  Choosing equipment here changes no workout, and an exercise needs only one of the chosen pieces
  to be shown. A zone shows only
  the exercises that have it as a main zone.
- **Check**: `tests/Library/EntryTest.elm`, `tests/Exercises/FilterTest.elm`, `e2e/library.spec.ts`

### What it trains

- **Goal**: It coaches.
- **Problem**: the name of a zone does not show what an exercise is good for, and for a block or a workout you had
  to add it up yourself.
- **How**: a drawing of the body on the page of an exercise, a block or a workout, with what it is for in the
  colour of the theme and what only helps in a paler one, and the names below. A name leads to its article in the wiki, and so does
  a tap on a working muscle in the drawing.
- **On purpose**: an exercise has muscles or zones, not both, as the zones follow from the muscles. Where we only know the zones,
  the drawing shows all their muscles, but the names stay those of the zones, so that we do not claim more than we know. For a
  block or a workout, the names are those of the zones as soon as we only know the zones of one of its exercises, and the
  drawing still shows the muscles that we know of the others. A workout leaves out its warm-ups, skill blocks and
  cool-downs, as steering does, and goes by your picks and changes. The front and the back are beside each other, so
  that there is nothing to tap to see it all. A muscle in the drawing leads to the word that is named below it, so to its zone when we only know the
  zones, and one that rests leads nowhere. Many are too small for a finger, and a screen reader skips the drawing, so the names are always there too.
- **On purpose**: the lower back belongs to the core, not to the hips, because in a superman hold it feels like the core. It has no zone of its own,
  as hardly any exercise is for the lower back alone.
- **Check**: `tests/Exercises/ZonesTest.elm`, `src/Exercises/ZonesView.elm`, `e2e/exercises.spec.ts`, [results.md](results.md#what-an-exercise-needs)

### Profile

- **Goal**: It works towards your goals.
- **Problem**: what Coach knows about you was spread out, and you could not see what you trained lately.
- **How**: on top your body, coloured by what you trained in the last seven days. Below it your equipment, your favourite
  exercises and those you avoid, each leading to where you change it. It opens from every screen but the settings and the clock of a phone, and leads to the settings.
- **On purpose**: it goes by your [results](#results), not by what Today showed you, with your picks and changes. Today counts too, because you want to see
  what you just did. What was a main zone or muscle in any of those workouts has the strong colour, and what only helped the paler one, so it does not say how
  often or how hard. As for a workout, warm-ups, skill blocks and cool-downs are left out, and as in steering, so is a block that
  you stopped within two minutes. A result keeps its block, so a workout that is gone still counts, but an exercise that is gone does not, as nothing says its zones.
  Of many exercises there are three names and how many more, as the Exercises tab lists them. Equipment is all there, because its own list folds it into groups.
  With no exercise chosen, the row leads to all of them, because you cannot choose from an empty list.
  The settings are one tap further away, and keep light and dark, the themes and the builds.
- **Check**: `tests/Profile/PageTest.elm`, `src/Today/LastDays.elm`, `e2e/profile.spec.ts`

### Wiki

- **Goal**: It coaches.
- **Problem**: the language of CrossFit shuts out whoever is new to it.
- **How**: every word has an article, and is a link wherever the app mentions it. The zones and muscles
  are words too, with a drawing of where they are. The workout of the day starts with what it is and what the filter does. Composed workouts,
  and how one is picked, have articles of their own. The language of CrossFit begins with the workout of the day, because CrossFit turns around it. On a wheel in the article about picking, you go through the steps of an example, star equipment, star or avoid an exercise, a block or a workout,
  ask for another workout and go on to the next day. What an article says about favourites or avoiding has the filled star or circle beside it, once for paragraphs in a row, so that you know the button again.
- **On purpose**: it is also the glossary of the code, so an article that disagrees with the
  types does not compile. A text links only the first mention of a word, and never push or pull,
  which are zones but also plain words: "push with your legs" is right. Your own exercises are
  never linked: one called "Rest" would take over a word. The wheel picks by the rules of Today itself, not by a copy of them, so that it always shows
  what the app does. It has a library and a week of its own, and changes nothing of yours.
- **Check**: `tests/Wiki/`, `src/Wiki/Wheel.elm`, [language.md](language.md), `e2e/wiki.spec.ts`

## Around it

### The shared library

- **Goal**: No planning.
- **Problem**: new workouts should not wait for a new version of the app.
- **How**: a server has the library. The app downloads what changed in it at every start and when
  you come back to it.
- **On purpose**: the app works fully without the server, from the copy it came with or the
  last download. What it cannot read is left out, and the rest is kept. Retired items are no
  longer offered, but still work where they are used. Your filter and favourites are never
  sent.
- **Check**: `tests/Library/DownloadTest.elm`, `e2e/own.spec.ts`, `src/Library/Sync.tla`, `server/`, [server.md](server.md)

### Updates

- **Goal**: Groundwork.
- **Problem**: installing an APK for every change is a chore, and a bad update could leave you
  without the app.
- **How**: the app looks for new screens at every start and when you come back to it, downloads
  them in the background and offers to restart. One that does not start is undone.
- **On purpose**: nothing changes until you restart, and it does not offer that while a clock
  runs, because a restart would lose it. It asks for a new APK only when the native code
  changed, and until then keeps the newest web app that the installed one can run.
- **Check**: `src/Builds/Updates.tla`, `src-tauri/src/builds.rs`, `e2e/builds.spec.ts`

### Previews

- **Goal**: Groundwork.
- **Problem**: a pull request has to be tried on a real phone before it is merged.
- **How**: a link opens it in any Coach, and the settings show which one is running, switch
  between them and leave.
- **On purpose**: a preview is signed with another key and never installed as an update of
  Coach. Previews share a library apart from the real one, so that the code of a branch never
  touches that. The debug APK asks before it updates, so that a push does not change what you
  are testing. Only a preview lets you choose between the looks of iOS and Android, to try both
  on any device. Its settings can also step forward through the days, to get a feel for the workout of the day without waiting for it. A
  day you step over counts as one you did not train. Their history and results are not saved, because on a phone a preview shares its files with Coach. While a clock is
  running you cannot go to another day, or what you did would be lost or saved on the wrong one.
- **Check**: `e2e/builds.spec.ts`, [server.md](server.md)

### Web app on the home screen

- **Goal**: Groundwork.
- **Problem**: there is no app for the iPhone, and you do not always have a network.
- **How**: the web app can be put on the home screen, and starts without a network.
- **On purpose**: a newer build waits until you accept the restart, or Coach is closed in every
  tab; reloading is not enough, so that no page mixes two builds. Sound starts only after a
  tap, because an iPhone demands it.
- **Check**: `src/Builds/offline/Offline.tla`, `e2e/offline.spec.ts`, `e2e/browser.spec.ts`

### Light, dark and themes

- **Goal**: Groundwork.
- **Problem**: one look does not suit every room or every taste.
- **How**: follow the phone, or choose light or dark, and a theme.
- **On purpose**: a choice counts at once, and the app opens in it without a flash of another
  colour. Colours that mean something, such as work and rest, are not part of a theme. The icons in Android's bars go by
  what Coach shows, because Android colours them for the phone's own mode, and they were hard to see in the other one.
  On Android the themes are the default scheme of Material Theme Builder, as our own colours looked worse there than on iOS. iOS
  has the same accents on its neutral surfaces.
- **Check**: `tests/Settings/LookTest.elm`, `e2e/settings.spec.ts`, `e2e/phone.spec.ts`, [design.md](design.md)

### The look of iOS

- **Goal**: Groundwork.
- **Problem**: on an iPhone or an iPad, the web app looked like an app from another phone.
- **How**: the same screens there get the font, glass, tab bar and icons of iOS, from the first
  paint.
- **On purpose**: only the look differs, never what a screen does, and other platforms keep
  theirs. The icons are not Apple's own, because Apple does not let websites use them.
- **Check**: `src/ios.css`, `e2e/ios.spec.ts`, [design.md](design.md)

### Two pages on a tablet

- **Goal**: Groundwork.
- **Problem**: on a phone, a sheet or a page covers the screen you opened it from. A tablet has
  room for both.
- **How**: the tabs are in a rail at the left, and what you open from a screen comes in a side
  panel beside it. So do the sheets, so that you see the workouts change while you filter.
- **On purpose**: the tabs and the clock are only ever the screen. The panel is as wide as a
  phone, so that a page needs no look of its own. A phone on its side stays as it is upright.
  An iPad has the same rail, although Apple would put the tabs along the top: one layout is
  enough.
- **Check**: `tests/AddressTest.elm`, `e2e/sidePanel.spec.ts`, [design.md](design.md)

### Going back

- **Goal**: Groundwork.
- **Problem**: on a phone you go back without looking, and expect to be where you were.
- **How**: going back returns to the same place on the screen before, and closes an open sheet
  first.
- **On purpose**: a sheet has an address of its own, for Android's back button. After deleting
  something of your own, you never go back to a page that is gone.
- **Check**: `e2e/coach.spec.ts`, `e2e/remix.spec.ts`, `tests/NavigationTest.elm`, `tests/RouteTest.elm`

## Planned

None of this is in the app yet. When you build one, move its entry to where it belongs, in the form of the others.
Only **Decided** is a [product decision](product.md#product-decisions). **Problem** and **Proposed** are
drafts to agree on, and **Open** has no answer yet.

### How they fit together

- **Decided**: the order to build them is that of the entries below. The choice of a zone goes before steering.
- **Proposed**: the [profile](#profile) keeps what is true of you, and the filter what you want today. Equipment is in both, as it is now.
- **Proposed**: what you say has this order, and the first one wins:
  1. Exercises to avoid, also those an injury chose, and the filter rule workouts out.
  2. Steering prefers what is not like the last days.
  3. Favourites and your own goal make what is left more likely.
- **Decided**: injuries have no rules of their own. They choose exercises to avoid, and you can change that choice.
- **Proposed**: an injury wins over a favourite. The star stays, for when you are well again.
- **Decided**: a substitute that Coach puts in for an injury is scaled, as one for what you
  [avoid](#favourites-and-what-you-avoid).
- **Decided**: a [follow-along](#follow-along) stays in the rotation, and the rules hold for it as for any other workout.

### Filter on zones

- **Goal**: It fits your situation.
- **Problem**: some days you want to train one part of the body, and have to look through the list for it.
- **Decided**: you choose zones, not muscles, as most exercises only say their zones. It goes before steering, because you
  asked for it. A prototype comes first, built on the drawings of the body in the wiki.
  A zone is for today only, while the rest of the filter stays. Otherwise you would train the same every day, which
  steering is there to prevent.
- **Decided**: the app has to tell you that it is temporary. What you want for longer, such as stronger legs, is
  [your goal](#your-own-goal).
- **Proposed**: it looks at the main blocks, as steering does.
- **Cost**: one more choice in a sheet that we have kept from getting cluttered.
- **Open**: how do we tell you that it is only for today? The prototype should try this.
- **Open**: how much of a workout has to train the zone? Can you choose several, and does a workout then need one or all of them?
- **Try**: choose pull the day after pull-ups, and get a workout for pull.

### Injuries

- **Goal**: It fits your situation.
- **Problem**: with a sore shoulder you have to know yourself which exercises to leave out, and change each workout.
- **Decided**: an injury puts the exercises that do not suit it among those you
  [avoid](#favourites-and-what-you-avoid). From there one rule holds for both: a substitute takes their place, or the
  workout is left out. It does so once, when you choose the injury, so you can allow an exercise again and it stays allowed.
- **Decided**: an exercise that comes to the library while you have the injury, and does not suit it, is avoided too. Otherwise a
  new shoulder press could turn up while your shoulder is sore. What you allowed stays allowed.
- **Decided**: when you take the injury away, its exercises go from the list too. One that you avoided before the injury stays.
  So an exercise you avoid has to say why: you chose it, an injury did, or both.
- **Proposed**: an exercise that two injuries chose stays until both are gone. The list says which injury chose an exercise. Coach
  does not treat an injury: it avoids what we know loads it, and says that it can miss something.
- **Decided**: the [profile](#profile) shows your injuries, and the [introduction](#introduction-on-first-launch) asks for them.
- **Cost**: every exercise in the library needs to say which injuries it does not suit. Your own do not say it, so you avoid those yourself.
- **Open**, and needed before we build it: the list of injuries, from how other apps do it. Does it matter how bad one is?
- **Try**: avoid push-ups, choose a sore shoulder and allow the ring row. No workout of the day has a press. Take the injury
  away, and only push-ups are left.

### Your own goal

Not ready to build: we work out the details first.

- **Goal**: It works towards your goals.
- **Problem**: Coach gives you variety, but does not know what you want to get better at.
- **Decided**: you choose a goal, such as getting out of breath, stronger or better at gymnastics, and get workouts that suit it better.
  It is for what you want over a long time, also for a part of the body, such as stronger legs. What you want only today goes in the filter.
- **Decided**: it is one good choice a day, not a plan for the weeks ahead, which we [left out](product.md#not-goals-for-now).
  It works much like a favourite: it makes workouts more likely and hides none.
- **Decided**: we call it "your goal", or "your goals". A block has a [goal](../src/Wiki/Glossary.elm) too, and the context
  says which one is [meant](language.md#changing-a-word).
- **Proposed**: what suits each goal:
  - **Out of breath**: short metcons, HIIT and Tabata, and exercises such as running and jumping rope. Being a metcon is not enough, as nearly every
    workout has one.
  - **Stronger**: a strength block, and for stronger legs one that trains the thighs. Steering makes a heavy workout a little less likely after a heavy day, and that stays.
  - **Gymnastics**: skill blocks, and exercises such as pull-ups, handstands and toes-to-bar. Not every exercise without a load, or air squats would count.
- **Cost**: the library has to have enough for each goal. Of the 386 workouts in it, 28 have a strength block and 2 a skill block. Composed ones add to
  that. And no exercise says yet that it is gymnastics or monostructural.
- **Decided**: the [introduction](#introduction-on-first-launch) asks for your goal, and not for styles, which are close to it and stay in the filter. We work out the
  question together with the goals.
- **Proposed**: it has a section in the [profile](#profile), where you choose it.
- **Open**: does the profile also show what is due for that goal?
- **Open**: which goals are there, and can you choose several?
- **Try**: choose stronger, and count the days with a strength block in the next two weeks, with and without it.
