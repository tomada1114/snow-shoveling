---
name: implementing-gameplay
description: Implement the snow-shoveling rules in GameCore - state, commands, events, places and their snow, tools and upgrades, money, saving and tuning values. Use when adding or changing what a gesture does, how snow is scooped, thrown or counted, what something costs, or what is saved.
---

# Implement game rules

Read the [rules](../../../docs/product/game-design.md) for the mechanic, then
work in `Packages/YukikakiKit/Sources/GameCore`.

## One path in, events out

- State changes only through `GameState.apply(_:tuning:)` and
  `advance(by:)`. A new player action is a new `Command` case that carries no
  screen coordinates, so a test, the auto-player and a rendering scenario can
  all replay the same game.
- Return what happened as `GameEvent`s. The state is already final when the
  events are returned, and discarding every event must leave the same state.
  A rule that waits for an animation would make scores depend on frame timing.
- A command the state cannot accept (a finished place, a purchase without the
  money) changes nothing and returns no events.

## Keep the game replayable

- Rules never read a clock or the system random source. Randomness comes from
  the `SeededGenerator` stored in the state; time arrives as the `Duration`
  passed to `advance(by:)`. The seed is drawn in `App/` only.
- Never lay out the whole town's snow. The state holds the town's remaining
  weight plus the cells of the places the player has opened.
- The remaining weight only goes down. The big-throw bonus multiplies money,
  never snow. Snow on the tool still counts as remaining until it is thrown.

## Values, lifetimes and saves

- Every number lives in `Tuning`, under the name the design table uses. Add
  the field there, read it from the rule, and update the design table in the
  same change.
- Prices are fixed values from the design table. They never follow live
  income, so a price cannot move while the player saves for it.
- Give each new value a lifetime: this gesture, this place, or the whole game.
- `GameState` is the save. Changing a stored property's name or shape, or the
  raw value of a saved enum, breaks saves on players' devices: bump
  `SaveCodec.currentVersion`, keep decoding the old version from a frozen
  struct, and add a new `SaveFixture` string instead of editing one.
- GameCore imports no UI, rendering or device framework (lint and
  `ArchitectureBoundaryTests` enforce it). A device effect is a value GameCore
  chooses, such as `FeedbackCue`, that `App/` performs. Storage stays behind
  `SaveStoring`.
- `GameStore` is the one live game shared by the scene and SwiftUI. Keep it a
  thin owner; a decision belongs in `GameState` where it is tested as a value.

## Self-check

Write the test first ([testing-gameplay](../testing-gameplay/SKILL.md)). Replay
the same seed and commands twice and compare states. Repeat the final command
and check nothing changes. Round-trip the state through `SaveCodec` mid-game
and keep playing both copies. Report what ran, and what only a
[rendering scenario](../verifying-rendering/SKILL.md) or the device can show.
