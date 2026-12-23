# Design system

Everything the app looks like is decided in `src/style.css`, on three levels. Each
uses only the one above it.

1. **Palette**: the colours there are, such as `--palette-green-600`. Tailwind makes no
   classes from them, so a view cannot use them.
2. **Roles**: what a value is for, such as `--color-accent`, `--radius-button`,
   `--text-title`, `--spacing-control`, `--opacity-disabled` or `--icon-close`. Each
   gives a class: `bg-accent`, `rounded-button`, `text-title`, `min-h-control`.
3. **Materials**: what a thing is made of. A material sets fill and border, and where it
   makes sense the text colour, shadow and what shows through it.

| Material           | For                                                       |
| ------------------ | --------------------------------------------------------- |
| `material-card`    | cards, rows and what folds open                           |
| `material-bar`     | the tabs and notices along the bottom                     |
| `material-control` | secondary buttons, choices, steppers and what you type in |
| `material-chosen`  | a choice that is switched on                              |
| `material-primary` | the one thing to do next                                  |

A material leaves out the shape, because a card and a row are made of the same and
rounded differently. The functions in `UI/` put material, shape and size together;
use those before you use a material in a page.

## Changing the look

- **A colour everywhere**: change the palette.
- **What one kind of thing looks like**: change its role, such as `--radius-button` or
  `--card-shadow`.
- **Something no role covers**: add a role named after what it is for, not after its
  value: `--radius-field`, not `--radius-small`.

Plain Tailwind is fine for layout, spacing and the size of ordinary text.

## Another platform

A platform is a set of other values for the same roles. The views stay as they are.
There is only one look now. For iOS, `main.ts` would set `data-platform="ios"` on the
`<html>` element, and the style sheet would add something like:

```css
:root[data-platform="ios"] {
  --radius-button: 1.5rem;
  --card-border: none;
  --bar-fill: color-mix(in srgb, var(--color-card) 70%, transparent);
  --bar-backdrop: blur(20px) saturate(180%);
  --icon-close: url("./icons/ios-close.svg");
}
```

- These values also win over the dark ones. A colour set here needs its own dark value,
  unless it is made from other roles, as `--bar-fill` is.
- An icon from `url()` keeps its own colours and size. To let it follow the text, draw it
  as a mask in `icon-*` instead.
- What is built differently, not only painted differently, is not a role. It needs a
  change in `UI/` or `Main`.

`e2e/design.spec.ts` checks that a platform can change the look this way.
