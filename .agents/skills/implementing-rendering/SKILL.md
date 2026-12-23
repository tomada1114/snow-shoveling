---
name: implementing-rendering
description: Build a game's shared SpriteKit scene in GameRendering - nodes, counters, layout, colors, touch handling and the animations that follow game events. Use when changing what the play screen looks like, how a finger gesture is read, or how something on screen moves, and when deciding whether something belongs in SpriteKit or SwiftUI.
---

# Render the game

The iOS app and the Mac checker draw the same `GameScene`, so anything built here
can be verified without a simulator. The scene holds no rules. It sends `Command`s
to `GameStore`, animates the returned `GameEvent`s, and then lays itself out from
`store.state` again.

## State is the layout, events are the flourish

- An event only adds motion on the way to what the state says. If every animation
  were skipped, the screen would still settle on the state. Keep that property: a
  restored save has no events to replay.
- Show the change at the moment of contact, in `pointerDown` and `pointerMoved`;
  durations come from `Tuning.Feel` by name.
- The scene is created at `GameScene.defaultSize` and resized to the device, so
  anything laid out by width must be redone in `didChangeSize`.
- `isSuspended` freezes the scene behind a SwiftUI panel. Announce a panel only
  after the motion has settled, or the frozen frame shows it halfway.
- Reuse nodes for anything that flies or repeats, and reset everything a previous
  use changed.
- When many small parts change, redraw once per frame and only the changed area,
  however many changes that frame received. Before trading clarity for speed,
  measure ([profiling-performance](../profiling-performance/SKILL.md)).
- With `reducesMotion` on, large movement, shaking and flashing become a fade or a
  still change, and the player still learns the same thing.

## Where things go

| Concern | Home | Why |
| --- | --- | --- |
| Positions, hit-testing, screen to game coordinates | A layout value type | Unit-tested without a scene |
| Colors and fonts | `Theme`, as `RGB` values | Scenarios compare pixels to them |
| A threshold that turns a finger movement into an action | GameCore | Tested with numbers, tuned in `Tuning` |
| Finger input | `pointerDown/Moved/Up/Cancelled` in scene coordinates | iOS touches and replayed scenarios take the same path |
| Numbers and buttons visible during play | SpriteKit | SwiftUI overlays are missing from Mac images |
| Shop, map, settings, results | SwiftUI in `App/` ([building-app-screens](../building-app-screens/SKILL.md)), sending commands through `GameScene.send` | Text-heavy screens outside the play field |
| Vibration, sound, opening a panel | Closures on the scene such as `onFeedback`, set by `App/` | The package stays free of device APIs |

## Constraints that bite

- GameRendering compiles for macOS and iOS and never imports SwiftUI. `SKColor`
  is `NSColor` on one and `UIColor` on the other; put the difference behind
  `#if os(macOS)` as `Theme.RGB.color` does, and run `just build` as well as the
  Mac tests.
- `scaleMode = .resizeFill` is set in `App/`. Without an `SKView` it makes the
  scene zero-sized.
- Never let color alone carry a meaning. Add a pattern, a shape or a label, so it
  stays readable for people who see color differently.
- Touch targets are at least 44pt. A finger hides what is under it, so decide
  where the result shows.
- A cancelled touch must end the gesture as cleanly as a released one.

## Self-check

Add or extend a [scenario](../verifying-rendering/SKILL.md) that replays the
gesture and look at its images. Check the smallest and largest sizes. Confirm
temporary nodes return to zero and the screen matches the state after the motion
ends. Rules behind the gesture belong to
[implementing-gameplay](../implementing-gameplay/SKILL.md). Report what the Mac
images cannot show: safe areas on a device, reach, frame rate.
