# Design system

`src/style.css` decides everything the app looks like, so that we can restyle it in one
place, and later give iOS its own look. Views say what a thing is, not how it looks.

## Before you style something

1. **Use a function from `UI/`** if one fits:
   - `Button`: `primary` for the one thing to do next, `secondary` for the rest,
     `secondaryIcon` for one beside a button or a field, `quiet` for a small one beside a
     title, `floating` for one over the screen, `close`, `icon`, `disabled`, and `link` or `externalLink` for a link that looks like a button
   - `Screen`: `view` for a page with its title,
     `viewWithActions` for one that ends in a wide button, which stays at the bottom, `card`, `message`, and `roomForFloating`, last in a screen below a floating button. `Main` puts the way back
     and the gear beside the title.
   - `RowList`: rows that link somewhere, together in one card, or amounts
   - `Sheet`: what comes up from the bottom, over the screen
   - `Choice`, `Stepper`, `NumberField` and `SearchField` for input
   - `Icon`, and `Link`: `icon` for an icon to tap, `external` for another site
2. **Otherwise combine a material, a shape and a size**, as in
   `material-card rounded-card p-5`. Markup used twice becomes a function in `UI/`.
3. **If no role fits, add one**, as described below.

Tailwind's classes that only place things, such as `flex`, `gap-4`, `p-5` and `min-h-11`,
are free to use. Every other class must come from `src/style.css`. Tailwind's own
colours, shapes and text sizes are off, and `lint:elm-review` reports the rest. The rule
reads the style sheet, so it knows a new role at once.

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

**Materials**: what a thing is made of, all but its shape: a card and a row are the same
stuff, rounded differently.

| Material            | For                                                       |
| ------------------- | --------------------------------------------------------- |
| `material-card`     | cards, rows and what folds open                           |
| `material-outline`  | a group with only a line around it                        |
| `material-empty`    | where something could have been                           |
| `material-bar`      | the tabs and notices along the bottom                     |
| `material-sheet`    | what comes up from the bottom                             |
| `material-control`  | secondary buttons, choices, steppers and what you type in |
| `material-chosen`   | a choice that is switched on                              |
| `material-primary`  | the one thing to do next                                  |
| `material-floating` | a button that lies over the screen                        |
| `material-badge`    | a count on the corner of a button                         |
| `material-disabled` | a button that does nothing yet                            |

Fills tell things apart, not borders: a card is raised from the surface, and a control from
its card. Lines only go between the rows of a card, with `separated`.

Lines and links work the same way: `separated`, `separated-above`, `link-word`,
`link-title`, `link-action` and `tab-chosen`.

Each has its own values, such as `--card-border` and `--bar-fill`. They give no class.
They start out from the roles: `--color-raised` changes cards, bars and controls
together, `--card-fill` only cards.

## Which text

The app comes with its own font, Inter, so that it looks the same on every phone.

| Role                                                  | For                                         |
| ----------------------------------------------------- | ------------------------------------------- |
| `text-title`                                          | the title of the screen                     |
| `text-heading`                                        | the name of a workout, a band of the wiki   |
| `text-section`, `text-subsection`                     | the parts of a screen, and their parts      |
| `text-card-title`                                     | the title of a card in the settings         |
| `text-lead`                                           | text that matters more than the text around |
| no class                                              | ordinary text                               |
| `text-detail`                                         | what you can skip                           |
| `text-value`, `text-score`                            | a value you set, a result                   |
| `text-button`, `text-badge`, `text-drawing`           | labels on those                             |
| `text-icon`, `text-icon-large`                        | the size of an icon                         |
| `text-clock`, `text-clock-phase`, `text-clock-rounds` | the clock, read from the floor              |

`font-label` is for what names an input or a round, `font-strong` for what stands out in a
text. Leave both out where a text role already has a weight. Use `text-ink-soft` for text
that explains.

## Adding to it

Name a role after what it is for, not its value: `--radius-field`, not `--radius-small`.
A role that only repeats another is worth adding if a platform might tell them apart.

- **A colour**: put new values in the palette, then add the role to `@theme` and to the
  dark block. If text goes on it, add its `on-` partner to both, such as `--color-work` and
  `--color-on-work`. The accessibility tests in `e2e/` check the contrast. The
  label on a button needs more than they ask: at least 6 to 1. Do not borrow a
  colour that means something else: `set` is red because it is a set, not a warning.
- **An icon**: draw it in `UI/Icon.elm` with `view`, on a 24 by 24 grid of lines, and add it
  to that module's `exposing`. The lines take the colour of the text. An icon that is a
  character instead gets a role such as `--icon-close`. Screen readers skip icons, so label
  what it is in.
- **A kind of button**, say one that deletes: add its colours, a `material-danger` with its
  own values, modelled on `material-primary`, and a function in `UI/Button.elm`.

## Another platform

A platform gives the same roles and materials other values; the views stay as they are.
There is only one look now. For iOS, `main.ts` would set `data-platform="ios"` on the
`<html>` element, and the style sheet would add something like this at its end:

```css
:root[data-platform="ios"] {
  --radius-button: 1.5rem;
  --color-accent: var(--palette-blue-700);
  --card-border: none;
  --card-shadow: 0 1px 3px rgb(0 0 0 / 15%);
  --bar-fill: color-mix(in srgb, var(--color-raised) 70%, transparent);
  --bar-backdrop: blur(20px) saturate(180%);

  --icon-stroke: 1.5;

  [data-icon="book"] {
    background: currentColor;
    mask: url("./icons/ios-book.svg") center / contain no-repeat;

    > * {
      display: none;
    }
  }
}

@media (prefers-color-scheme: dark) {
  :root[data-platform="ios"] {
    --color-accent: var(--palette-blue-300);
    --card-shadow: none;
  }
}
```

- These values also win over our dark ones, so a colour set here needs a dark value here. A
  value made from roles, like `--bar-fill`, follows them by itself.
- Every icon has its name in `UI/Icon.elm` as `data-icon`. The mask puts another image in
  its place, in the colour of the text; the rule inside hides our own lines. For an icon that
  is a character, another one is enough: `--icon-close: "×"`. To give it an image, set the
  character to `""`, and `display: inline-block` with a width and height of `1em`.
- A bar only shows what is behind it, and the tabs now sit below the screen, not over it.
- What is built differently, not only painted differently, needs a change in `UI/` or
  `Main`. `docs/todo.md` lists what we know of.

`e2e/design.spec.ts` checks that a platform can change the look this way.
