---
name: implementing-rendering
description: Build Unread Zero's shared SpriteKit scene in GameRendering - row and header nodes, layout, colors, touch handling and the animations that follow game events. Use when changing what the mail list looks like, how a finger gesture is read, or how a cleared row moves, and when deciding whether something belongs in SpriteKit or SwiftUI.
---

# Render the game

The iOS app and the Mac checker draw the same `GameScene`, so anything built
here can be verified without a simulator. The scene holds no rules. It sends
`Command`s to `GameStore`, animates the returned `GameEvent`s, and then lays
rows out from `store.state` again.

## State is the layout, events are the flourish

- `syncRows` places every row in `store.state.rows` where `BoardLayout` says
  it belongs. An event only adds motion on the way there (`sendOff` for a
  cleared row). If every animation were skipped, the screen would still settle
  on the state. Keep that property: a restored save has no events to replay.
- Show the change at the moment of contact. A touched row changes color in
  `pointerDown` and follows the finger in `pointerMoved`; durations come from
  `Tuning.Feel` by name.
- The scene is created at `GameScene.defaultSize` and resized to the device,
  so anything laid out by width must be redone in `didChangeSize`.
- `isSuspended` freezes the scene behind a SwiftUI panel. Announce a panel
  (`onPerksReady`) only after rows have settled, or the frozen frame shows
  them halfway.
- Reuse nodes. Hundreds of rows will fly at once, so a cleared `RowNode` goes
  back to `spareNodes` and `configure(row:size:)` resets everything a previous
  use changed.

## Where things go

| Concern | Home | Why |
| --- | --- | --- |
| Positions and hit-testing | `BoardLayout`, a value type | Unit-tested without a scene |
| Colors and fonts | `Theme`, as `RGB` values | Scenarios compare pixels to them |
| A threshold that turns a finger movement into an action | GameCore, like `DragGesture` and `SwipeGesture` | Tested with numbers, tuned in `Tuning` |
| Finger input | `pointerDown/Moved/Up/Cancelled` in scene coordinates | iOS touches and replayed scenarios take the same path |
| Counters and buttons visible during play | SpriteKit (`HeaderNode`, `FooterNode`, `NoticeNodes`) | SwiftUI overlays are missing from Mac images |
| Shop, settings, perk choice, result card | SwiftUI in `App/`, sending commands through `GameScene.send` | Text-heavy screens outside the list |
| Vibration, sound, opening a panel | `onFeedback`, `onSound`, `onShopRequested`, `onPerksReady`, set by `App/` | The package stays free of device APIs |

## Constraints that bite

- GameRendering compiles for macOS and iOS and never imports SwiftUI. `SKColor`
  is `NSColor` on one and `UIColor` on the other; put the difference behind
  `#if os(macOS)` as `Theme.RGB.color` does, and run `just build` as well as
  the Mac tests.
- `scaleMode = .resizeFill` is set in `App/`. Without an `SKView` it makes the
  scene zero-sized.
- Rows carry no text. A mail kind is a color and a shape together, so it stays
  readable for people who see color differently; the look must not imitate a
  real mail app.
- Rows are at least 56pt tall and nothing small needs aiming. Every gesture
  works with one thumb.

## Self-check

Add or extend a [scenario](../verifying-rendering/SKILL.md) that replays the
gesture and look at its images. Check the smallest and largest sizes. Confirm
`exitingRowCount` returns to zero and the list matches the state after the
motion ends. Rules behind the gesture belong to
[implementing-gameplay](../implementing-gameplay/SKILL.md). Report what the
Mac images cannot show: safe areas on a device, thumb reach, frame rate.
