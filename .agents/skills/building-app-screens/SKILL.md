---
name: building-app-screens
description: Build or change a SwiftUI screen drawn over or beside the game scene - shop, settings, results, pause, a first-run panel - what the view may decide, pausing and resuming the scene, sheets, Dynamic Type, touch targets, VoiceOver, Reduce Motion and previews. Use when adding or editing a view in App/, when a panel covers the game, when text is cut off or a button is hard to hit, or when deciding whether something belongs in SwiftUI or in the scene.
---

# Build the screens around the game

A view shows state and forwards what the player tapped. The Mac tests and the
rendering scenarios do not see `App/`, so a decision made in a view is a decision
nothing checks.

## SwiftUI or the scene

Anything the player reads or touches while playing belongs in the scene
([implementing-rendering](../implementing-rendering/SKILL.md)), where the Mac
images show it. A screen that stops play belongs in SwiftUI, where lists, text
sizes and VoiceOver come from the system.

## What a view may decide

| In the view | In GameCore |
| --- | --- |
| Layout, order, which style | Which items are listed, their price, whether they can be bought |
| Calling `GameStore` through the session object | What the purchase does |
| Which panel is open | Whether a reward is waiting to be chosen |
| Wording and symbols | The number, and how it is formatted |

- A `switch` over a GameCore enum lists every case, so a new status cannot be
  shown as an old one.
- Keep "which panel is open" in one optional enum on the session object, not in
  several `Bool`s. Two panels open at once then cannot be expressed.
- Extract a subview that takes only the values it draws when `body` stops fitting
  on a screen.

## Covering and uncovering the game

- Opening any panel pauses the scene, and closing it by any route resumes it: the
  close button, a swipe down, a purchase that ends the panel. Drive both from the
  one place that holds the panel, never from each button.
- Save when a panel opens and after each purchase, because the player may leave
  the app from there.
- Elapsed time while covered must not reach the rules. Check that the first frame
  after closing does not jump.
- A panel that needs an answer (choose one of three) has no way to close without
  one. Any other panel closes with a visible button as well as a swipe.

## System first

Use standard components, text styles and semantic colors, and depart from them
only where the game's look was decided. A shop that behaves like Settings needs no
explanation.

- Text styles only, no fixed point size. At the largest accessibility size, let
  the layout change (`ViewThatFits`, or a stack that turns vertical) before
  letting text shrink or be cut.
- Every target is at least 44 by 44 points. Enlarge the hit area with
  `.contentShape`, not the glyph.
- Color never carries meaning alone: an item too expensive to buy is also
  disabled, a finished one also has a mark.
- Numbers that change in place use `.monospacedDigit()`.
- Never hard-code a safe-area inset or a device height. Pin a bar with
  `.safeAreaInset`.
- With Reduce Motion on, a transition becomes a fade or nothing, and no
  information exists only in the movement.
- A control showing only a symbol has an `accessibilityLabel` that says what it
  does. A caption and its value are read together
  (`.accessibilityElement(children: .combine)`). An overlay that is not a system
  sheet gets `.accessibilityAddTraits(.isModal)`.

## Destructive and paid actions

Erasing progress asks once, names what is lost, and shows a failure if the erase
did not happen. Never put it beside a button tapped often. A price is on the
button that charges it.

## Previews

One `#Preview` per state worth seeing: nothing affordable, everything bought, the
longest name, the largest text size. Build them from an in-memory save and a fixed
seed.

## Self-check

Run `just build`. Then look at the changed screen in Simulator
([checking-ios-builds](../checking-ios-builds/SKILL.md)) on the smallest supported
phone, in light and dark if the screen follows the system, and at the largest text
size. Open and close it by every route and confirm the game continues. Report which
of these were seen, and that no automated check covers the rest.
