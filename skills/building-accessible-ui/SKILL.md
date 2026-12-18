---
name: building-accessible-ui
description: Minimum accessibility and layout rules every web or app interface must meet (contrast, touch target size, mobile-first layout, icons, form labels). Use when writing or changing any user-facing UI - pages, components, forms, buttons, navigation, modals - in HTML, CSS, Tailwind, React, Vue or similar, and when reviewing a UI before calling it done, even if the user does not mention accessibility.
---

# Building accessible UI

These rules are the floor, not the design. They decide whether people can read, tap and fill in the interface at all, on a phone as well as a desktop. Style choices (colors, fonts, layout ideas) are free as long as they stay above this floor.

If the project already has its own design system or accessibility rules, follow those where they are stricter.

## The rules

| Rule | Minimum | Why |
|---|---|---|
| Text contrast | 4.5:1 for normal text, 3:1 for large text (24px+, or 18.66px+ bold) | Below this, text is hard to read in sunlight and for people with low vision (WCAG 2 AA). |
| UI contrast | 3:1 for borders of inputs, focus rings, icons that carry meaning | Users must see where a field or button is. |
| Touch targets | 44x44 CSS px for anything tappable (padding counts) | Smaller targets cause mis-taps on phones. |
| Layout | Mobile-first: base styles for a narrow screen, `min-width` media queries for wider ones | Most traffic is mobile; desktop-first layouts break on small screens. |
| Icons | SVG from one icon set. Use the set the project already has; if it has none, suggest two or three sets that fit the project and let the developer choose before adding one | Mixed sets look broken; emoji and icon fonts render differently per device. The set is a project-wide choice, so the developer makes it. |
| Icon-only buttons | An accessible name (`aria-label` or visually hidden text) | Screen readers otherwise announce just "button". |
| Form fields | A visible `<label>` for every input. A placeholder is an example, never the label | Placeholders disappear on typing and usually fail contrast. |
| Focus | Keep a visible focus style; never `outline: none` without a replacement | Keyboard users lose track of where they are. |

## Before you say the UI is done

Check each item and tell the user the result. If you could not check one (no browser, no contrast tool), say which one.

1. Every text/background color pair you added meets the contrast row above. Compute the ratio instead of estimating it by eye.
2. At 375px width there is no horizontal scroll and nothing overlaps.
3. Every tappable element is at least 44x44px.
4. Every input has a visible label; every icon-only button has an accessible name.
5. Tab through the page: focus is always visible and moves in a sensible order.

## Common mistakes

- Light gray text on white (`#999` on `#fff` is 2.8:1, fails). Darken the gray instead of enlarging it.
- Making the icon 44px instead of the tap area. Keep the icon small; give the button padding.
- Adding a second icon library for one missing icon. Look for a close match in the existing set first.
- Hiding a label with `display: none` (screen readers skip it). Use a visually-hidden class if the label must not show.
