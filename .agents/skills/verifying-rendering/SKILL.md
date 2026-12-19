---
name: verifying-rendering
description: Verify Unread Zero's screen and motion on the Mac by rendering the shared scene to images and replaying finger input frame by frame with GamePreview. Use after changing layout, colors, nodes, gestures or animations, when a visual bug needs reproducing, or when asked to show what the game looks like.
---

# Verify what is drawn

`GamePreview` renders the same `GameScene` the app uses, offscreen, with the
seed, screen size and clock fixed. Look at the images yourself; a passing
scenario only proves what it asserts.

```sh
just preview                 # one still at build/preview/still.png
just scenarios               # every scenario; images in build/preview/
cd Packages/UnreadZeroKit && swift run GamePreview scenario swipe-row <dir>
```

A scenario exits non-zero with its name and frame number on failure. Images
are named `<scenario>-<frame>-<label>.png`.

## Write a scenario

Add a `Scenario` beside its relatives in `Sources/GamePreview` (`Trace…`,
`Bar…`, `Milestone…Scenarios.swift`) and list it in `Scenario.all`. `swipe-row`
is the template. `Stage(tuning:owning:)` starts a game that already has
upgrades; `Tuning.plain()` removes new, gold and attachment mail so counts can
be done by hand. Read prices from `shopOffers`, since tuning moves them.
Through a `Stage`:

1. Send input with `stage.drag`, `swipeRow` or `tap`, or directly with
   `scene.pointerDown/Moved/Up`, the path iOS touches take, and call
   `stage.advance(frames:)` between moves (one frame is 1/60 s).
2. `stage.capture("label")` at the start, mid-motion and after settling.
3. Assert three layers, because each catches what the others miss:
   - **State**: `stage.store.state` (total, inbox, free space).
   - **Nodes**: `scene.rowPosition(for:)`, `displayedRowIDs`,
     `exitingRowCount`. Expose a new read-only property on the scene when a
     check needs one; do not reach into private nodes.
   - **Pixels**: `stage.expect(frame, at:is:)` against a `Theme` color at a
     point that only the intended result colors (the gap a dragged row leaves).

Cover the start, a frame in the middle and the end of a motion: direction,
duration, and that what should disappear is gone. For layout, run the smallest
and largest sizes as `layout-sizes` does. For a bug, write the scenario that
fails first and keep it.

## What this cannot tell you

- Replaying `pointer…` calls is not a touch test. Edge swipes, Notification
  Center, the home indicator and thumb reach need a device.
- SwiftUI overlays are not in the images.
- The clock is virtual, so render time says nothing about iPhone frame rate.
- A hosted CI runner may have no Metal device; the run then fails with
  `Metal is not available`, which is an environment limit, not a regression.

Known traps, already handled in `OffscreenRenderer` and `Stage`: the first
update time must not be zero, the clear color must match the scene background,
and `.resizeFill` is never set here.

## Self-check

Open the captured images and describe what they show, including anything
wrong that no assertion covers. Report the scenarios run and their result, the
sizes checked, and what remains unverified on a device. Rendering code itself
belongs to [implementing-rendering](../implementing-rendering/SKILL.md); iOS
builds to [checking-ios-builds](../checking-ios-builds/SKILL.md).
