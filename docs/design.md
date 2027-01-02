# Design system

`src/style.css` decides everything the app looks like, so that we can restyle it in one
place, and give iOS its own look. Views say what a thing is, not how it looks.

## Before you style something

1. **Use a function from `UI/`** if one fits:
   - `Button`: `primary` for the one thing to do next, `secondary` for the running clock, notices and questions,
     `secondaryIcon` for one beside a button or a field, `quiet` for a small one beside a
     title or a text, `close`, `icon`, `opener` for an icon that opens a sheet or the side panel and shows that it is open (`openerInRow` beside a field, `openerWithText` beside a wide button), `switch` for an icon that is on or off, `star` for the one of a favourite, `disabled`, `unavailable` for an icon that cannot do its work now, and
     `externalLink` for a link that looks like a button.
     `DeleteQuestion` asks before something is deleted
   - `Screen`: `view` for a page with its title, `viewWithActions` for one that ends in a
     wide button, which stays at the bottom and rounds the card it cuts off, `viewWithSearch` for a list, whose search takes the place of the title in the bar as you scroll, `viewHeroTitle` for a page of the wiki, which draws the rest
     itself, `viewStep` for one of a few screens in a row, with how far you are in the bar once the questions begin, its title at the top and a big icon below it, which shrinks on a low screen and then goes (`step-icon`), `viewStepSearch` for the search of one, which stays below that bar, `section`, `sectionUnlessEmpty`, `card` and `message`. `Frame` puts the way
     back, alone in the left corner, and the profile beside the title. A name of any length leaves room for them with `titleBesideAction` when there is one icon before the profile, `titleBesideActions` for two, and `titleBelowActions` for three. Both stay at the top, and on the first screen of a tab the title starts large and shrinks into the bar. `titleInBar` keeps it small, on Today.
   - `Optional`: `when`, `unless` and `view` for a part that is only sometimes there
   - `RowList`: rows that link somewhere, together in one card. They have no arrow: in a list where every row
     leads somewhere, it only repeats itself. `linkWithArrow` is for a row on its own, or between rows that lead nowhere. `button` is a row that does
     something, with the word for it at its end. `plain` leads nowhere, for a row that only has an action and `plainWithTag` is for rows to read, with a word in the accent colour at the end of one that stands out. `withAction` puts a small button or link beside a row. `adding` is a card that ends in a plus, and leads to where you can add something; `addingButton` looks the same, for when more has to happen than following a link. `shortLink` is for a long
     list: one line for each text, and `shortPlain` looks the same but leads nowhere. `long` draws a list of any length a part
     at a time, more of it when you come near the end; `keyed` and `nearEnd` are its parts, for one with sections. `amountLinks`,
     inside a card, writes the amount of each and its name as one text, in rows of 36 pixels: less than the 44 of our other touch targets, so that you see a whole workout at a glance; each can end in an icon to tap. `card` is a
     row that is a card of its own, highlighted when it is
     done. `view` takes any rows, such as a `fact`: a name and its value.
     `numbered` is for steps, and `labelled` for lines that start with a label
   - `Sheet`: what comes up from the bottom, over the screen, and goes when you swipe it
     down at least a quarter of its height, in Safari half. Long content scrolls between the title and the
     button, and a swipe on it closes the sheet once it is at its top. `Main` opens it with
     an address of its own, so that Android's back button closes it. On a wide screen it lies in
     the side panel instead, with a cross to close it. Only what a first star does is explained over the whole screen there too, and over another sheet
   - `Toast`: says for a moment, over the bottom of the screen or of a sheet, what just changed, with "Undo" when that left the screen, or why a press did nothing. `Main` has the only one
   - `CheckList`: a card with groups that unfold to rows you can check and star. The checkbox in the title of a group
     checks them all. `single` is a checkbox without a group. `Button.foldCard` folds a card to one line
   - `floats-over` (`floats.ts`): with `floating`, you drag it by what has `data-handle` in it, within the element around it. Whoever cannot drag needs a
     button to make it go
   - `swipe-away` (`swipeAway.ts`): a card around which it lies goes when you swipe it to either side. Who cannot swipe needs a button too
   - `Choice`: `view` for a few, joined together when they fit on a line, and otherwise chips; `viewApart` for chips also when they fit, for what starts out all chosen; `viewExplained` also says beside
     the title what you get; `viewChips` for one of many, in a line that scrolls sideways. What is chosen has no check mark,
     although Material has one: nothing may move when you choose. They look like the segmented button and the filter chips of
     Material 3 on Android, in the sizes and with the round corners of ours on iOS, which we liked better. `touch-target` makes a
     chip of 32 pixels 44 to a finger. Google has since replaced the segmented button by
     a connected button group; we keep the segmented one, because the gaps of the other looked cluttered
   - `Stepper`, `NumberField` and `SearchField` for input
   - `Icon`, and `Link`: `icon` for an icon to tap, `external` for another site,
     `name` for a title in a card that leads to a screen of its own, `quiet` for one beside a wide button, which looks like a `quiet` button
2. **Otherwise combine a material, a shape and a size**, as in
   `material-card rounded-card p-5`. Markup used twice becomes a function in `UI/`.
3. **If no role fits, add one**, as described below.

Tailwind's classes that only place things, such as `flex`, `gap-4`, `p-5` and `min-h-11`,
are free to use. Every other class must come from `src/style.css`. Tailwind's own
colours, shapes and text sizes are off, and `lint:elm-review` reports the rest. The rule
reads the style sheet, so it knows a new role at once.

## Which button

Every screen has one purpose, and its buttons serve that.

- **One wide button at most**, for the one thing to do next, at the bottom: "Start workout",
  "Save". Never stack a second one. What changes what the button is for can go before it, small and grey, as the filters do on Today. The running clock is the exception: you tap it with
  sweaty hands.
- **On a tablet it is the same button**, as wide as its page and not as the window. When the side panel
  has one too, the one of the screen turns grey (`primary-beside`), so that one stands out. A sheet has none there:
  the screen beside it changes at once.
- **What you do with the whole screen** is an icon in the corner, before the profile, such as the
  bin, the star and the circle with a line that avoids something. `Main.viewScreenActions` says which. The star is beside the profile. All of
  them are always there: one that cannot be used now is faded (`unavailable`), and a press on it says why in a toast.
- **An icon that is on or off** is filled in the accent colour when on, everywhere. When off it is an outline, soft in a row and in the corner as dark as the profile beside it.
- **What you do with a list**, such as filtering it, goes beside its search or its title: an icon, or a `quiet`
  button when an icon would not be clear.
- **What leads to another screen** is a row in a `RowList`, not a button.
- Say what happens: the briefing says "Start workout", and only the timer "Start the clock".

## Wide screens

From 840 pixels wide and 480 high, `Frame` shows the tabs in a rail at the left, and beside the screen a
side panel with what you opened from it. 840 is where Android's guidelines call a window expanded, and
the height keeps a phone on its side as it is upright. An iPad has the same rail, in glass, although
Apple would put the tabs along the top: one layout is enough.

The screen takes the room there is, and the panel is always as wide as a phone. So a page needs no look
of its own for a tablet. The four tabs and the clock are only ever the screen: `Address.elm`
says which pages open in the panel. A page does not know where it is shown:
do not use Tailwind's `md:` or `lg:` in one, because those look at the whole window.

Notices and the bar of the clock stay at the bottom.

## The levels

**Palette**: the colours there are, such as `--palette-green-600`. No view can use them.

**Roles**: what a value is for. Each gives a class.

| Role                                  | Class                                      |
| ------------------------------------- | ------------------------------------------ |
| `--color-accent`, `--color-on-accent` | `bg-accent`, `text-on-accent`              |
| `--color-control`                     | `bg-control`                               |
| `--radius-button`                     | `rounded-button`                           |
| `--text-title`                        | `text-title`: size, line height and weight |
| `--font-weight-strong`                | `font-strong`                              |
| `--spacing-control`                   | `min-h-control`, `size-control`            |
| `--container-page`                    | `max-w-page`                               |
| `--opacity-disabled`                  | `opacity-disabled`                         |
| `--icon-close`                        | `icon-close`, only used by `UI/Icon.elm`   |

A colour has its light and its dark value in one line, as in
`light-dark(var(--palette-white), var(--palette-green-900))`. The `color-scheme` of the page
decides which one counts, also for the browser's own controls. The build turns this into
plain variables for WebViews that do not know `light-dark()`.

**Materials**: what a thing is made of, all but its shape.

| Material              | For                                                      |
| --------------------- | -------------------------------------------------------- |
| `material-card`       | cards, and the lists of rows that look like one          |
| `material-outline`    | a group with only a line around it                       |
| `material-empty`      | where something could have been                          |
| `material-bar`        | what lies along the bottom: the tabs, and notices above  |
| `material-floating`   | what iOS lets float over the screen, in glass            |
| `material-hero`       | the band of the wiki in the colour of the theme          |
| `material-sheet`      | what comes up from the bottom                            |
| `material-toast`      | what says for a moment what changed                      |
| `material-side-panel` | what lies beside the screen on a tablet                  |
| `material-control`    | secondary buttons, steppers and what you type in         |
| `material-chosen`     | a checkbox that is checked                               |
| `material-option`     | a choice, with `material-option-chosen` when switched on |
| `material-unchecked`  | a checkbox that is not checked                           |
| `material-primary`    | the one thing to do next                                 |
| `material-count`      | a count or a check mark on the corner of a button        |
| `material-disabled`   | a button that does nothing now                           |
| `material-progress`   | how far you are, with `material-progress-done` inside it |

Fills tell things apart, not borders: a card is raised from the surface, and a control from
its card. Lines only go between the rows of a card, with `separated`,
around choices, and beside the side panel.

Lines and links work the same way: `separated`, `link-word`, `link-action` and
`tab-chosen`. A word that links to the wiki is only italic, so that it does not distract from the text,
and a title that does looks like any other. `video-player` gives a video its shape.

Each has its own values, such as `--card-border` and `--bar-fill`. They give no class.
They start out from the roles: `--color-raised` changes cards, bars and controls
together, `--card-fill` only cards.

## Light, dark and themes

The settings put `data-appearance` and `data-theme` on `<html>`. A script in `index.html`
does so before the first paint, from what `Settings/wear.ts` saved. `Settings/Look.elm`
knows which there are; anything else looks like green, following the phone.

`src/themes.css` has the themes, with the names of Material's colour roles. They are the default scheme (tonal spot) of
[Material Theme Builder](https://material-foundation.github.io/material-theme-builder/), made with the library behind it,
`material-color-utilities`. From one source colour it derives a primary, a secondary, a neutral and a neutral variant colour:

| Theme  | Source colour |
| ------ | ------------- |
| Green  | `#378653`     |
| Blue   | `#0076e2`     |
| Violet | `#855fdf`     |
| Orange | `#c45700`     |
| Teal   | `#368289`     |
| Gold   | `#977100`     |

Each role is a tone of one of these colours, from 0 for black to 100 for white:

| Role in `themes.css`                                        | Colour          | Light       | Dark       |
| ----------------------------------------------------------- | --------------- | ----------- | ---------- |
| `light`, `dark` and `on-dark`: the accent, and text on it   | primary         | 40          | 80, 20     |
| `primary-container`                                         | primary         | 90          | 30         |
| `hero`                                                      | primary         | 40          | 30         |
| `secondary-container`, `on-secondary-container`             | secondary       | 90, 30      | 30, 90     |
| `surface`, `surface-container`, `surface-container-highest` | neutral         | 96, 100, 90 | 6, 12, 22  |
| `on-surface`                                                | neutral         | 10          | 90         |
| `on-surface-variant`, `outline`, `outline-variant`          | neutral variant | 30, 50, 80  | 80, 60, 30 |

Mono is ours, in greys only. It has no hue to tell things apart, so its tones are further apart: 18 and 90 for the accent, 85 and 40 for what is
chosen.

- What is chosen has the secondary colour that the scheme derives, a duller shade of the accent.
- iOS takes the accents, and has neutral surfaces of its own.

To add a theme, make it with the builder, write a `[data-theme="..."]` block, and add it to `Settings/Look.elm` and
`e2e/look.ts`, so that the tests check its contrast.

- What says something with its colour is the same in every theme: `work`, `rest`, `set` and the kinds of blocks:
  `warm-up`, `skill`, `strength`, `metcon`, `flow` and `cool-down`. Do not make those from the theme.
- Those are drawn on the wiki's hero. Look at `/wiki` in a new theme: where they do not
  stand out, the theme needs a darker `--theme-hero`: orange and blue have tone 20.
- `sample-light`, `sample-dark` and `sample-theme` show in the settings what you can choose,
  and `chosen-ring` marks what you chose.

## Which text

The app comes with its own font, Inter, so that it looks the same on every Android phone.
iOS uses its own.

| Role                                                  | For                                         |
| ----------------------------------------------------- | ------------------------------------------- |
| `text-title`                                          | the title of the screen                     |
| `text-heading`                                        | the name of a workout, a band of the wiki   |
| `text-section`, `text-subsection`                     | the parts of a screen, and their parts      |
| `text-card-title`                                     | the title of a sheet or of a card           |
| `text-lead`                                           | text that matters more than the text around |
| no class                                              | ordinary text                               |
| `text-detail`                                         | what you can skip                           |
| `text-value`, `text-score`                            | a value you set, a result                   |
| `text-button`, `text-count`, `text-drawing`           | labels on those                             |
| `text-kind`                                           | the kind of a block, as a label on its card |
| `text-icon`, `text-icon-large`                        | the size of an icon                         |
| `text-clock`, `text-clock-phase`, `text-clock-rounds` | the clock, read from the floor              |
| `text-clock-sets`, `text-clock-many-sets`             | the sets on it, smaller when there are many |

`font-label` is for what names an input or a round, `font-strong` for what stands out in a
text. Leave both out where a text role already has a weight. Use `text-ink-soft` for text
that explains.

## Adding to it

Name a role after what it is for, not its value: `--radius-field`, not `--radius-small`.
A role that only repeats another is worth adding if a platform might tell them apart.

- **A colour**: put new values in the palette, then add the role to `@theme`, with
  `light-dark()`. If text goes on it, add its `on-` partner, such as `--color-work` and
  `--color-on-work`. The accessibility tests in `e2e/` check the contrast. The
  label on a button needs more than they ask: at least 6 to 1. Do not borrow a
  colour that means something else: `set` is red because it is a set, not a warning.
- **An icon**: draw it in `UI/Icon.elm` with `view`, on a 24 by 24 grid of lines, and add it
  to that module's `exposing`. The lines take the colour of the text. An icon that is a
  character instead gets a role such as `--icon-close`. Give it an image for iOS too, in
  `UI/ios-icons.css`. A `person` keeps ours, as Framework7 has none who trains, and what else it lacks goes in `UI/ios-icons/`, such as the dumbbell. Screen readers skip icons, so label
  what it is in.
- **A kind of button**, say one that deletes: add its colours, a `material-danger` with its
  own values, modelled on `material-primary`, and a function in `UI/Button.elm`.

## Another platform

A platform gives the same roles and materials other values; the views stay as they are.
On an iPhone or an iPad, in Safari or in the web view of another app, `index.html` puts
`data-platform="ios"` on the `<html>` element before the first paint. Then these count:

- **`src/ios.css`** has the values: San Francisco instead of Inter, rounder cards, and glass. They win over ours in both modes, so give a colour both. The accent is
  left to the themes. A value made from roles, like `--floating-fill`, follows them by itself.
- **The same file** has rules for what is built differently, and not only painted
  differently. Each hangs on a class from the end of `src/style.css`:

  | Class                      | On iOS                                                |
  | -------------------------- | ----------------------------------------------------- |
  | `toolbar`, `toolbar-group` | the icons beside the title float in glass             |
  | `screen-title`             | leaves more room for those icons                      |
  | `screen-actions`           | the wide button floats, and what is behind fades out  |
  | `tab-bar`                  | a pill of glass, which the screen scrolls behind      |
  | `tab-rail`                 | on a tablet, a card of glass beside the screen        |
  | `segments`                 | a segmented control, not Material's segmented button  |
  | `separated-rows`           | lines that start in from the edge                     |
  | `search-field`             | a magnifier inside it                                 |
  | `panel-title`              | room for the glass around the cross of the side panel |

  `data-screen`, from `Frame`, tells the `first` screen of a tab from those `opened` from
  there. `clear-of-bar` keeps the end of a screen above the tabs.

  On an iPad the side panel is a card too. It ends above the clock, and slides in from the right.

  `lint:elm-review` reports a rule on anything but an `@utility` of `src/style.css`, a `data-`
  or `aria-` attribute, a pseudo-class and a few elements: a rule on `px-4` would change with
  the padding of a view. It also reports two utilities that do the same, unless a platform
  styles both.

- **`src/UI/ios-icons.css`** has the icons, from Framework7 and our own in `UI/ios-icons/`: Apple does not let websites use
  its own. Every icon has its name in `UI/Icon.elm` as `data-icon`, and a mask puts another
  image in its place, in the colour of the text. When you add an icon, add its image here too.
- **`src/UI/ios.ts`** does what CSS cannot: it measures the bar at the bottom, so that the
  end of a screen stays clear of it.

To see it on your computer, let the browser pretend to be an iPhone.
A preview can also switch between the looks in its settings, on any device. `e2e/ios.spec.ts` checks
the layout, and `e2e/design.spec.ts` that any platform can change the look.
