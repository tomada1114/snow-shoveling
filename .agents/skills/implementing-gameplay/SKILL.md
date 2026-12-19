---
name: implementing-gameplay
description: Implement Unread Zero's rules in GameCore - state, commands, events, row generation, tools and upgrades, currency, saving and tuning values. Use when adding or changing what a gesture does, how mail is cleared or counted, what something costs, or what is saved.
---

# Implement game rules

Read the [rules](../../../docs/product/game-design.md) for the mechanic, then
work in `Packages/UnreadZeroKit/Sources/GameCore`. The swipe is the worked
example: `Command.swipe` → `GameState.apply` → `GameEvent.rowCleared`.

## One path in, events out

- State changes only through `GameState.apply(_:tuning:)` and
  `advance(by:)`. A new player action is a new `Command` case carrying row
  IDs, never coordinates or speeds, so a test, the auto-player and a rendering
  scenario can all replay the same game.
- Return what happened as `GameEvent`s. The state is already final when the
  events are returned, and discarding every event must leave the same state.
  A rule that waits for an animation would make scores depend on frame timing.
- A command the state cannot accept (a row already gone, input after the game
  is complete) changes nothing and returns no events.

## Keep the game replayable

- Rules never read a clock or the system random source. Randomness comes from
  the `SeededGenerator` stored in the state; time arrives as the `Duration`
  passed to `advance(by:)`. A timed rule (spam splitting after 5 seconds, a
  10-second filter) counts that duration. The seed is drawn in `App/` only.
- Never build the billion mails. The state holds counts plus the few rows near
  the screen (`Tuning.Board.rowCapacity`); rows are generated when a gap opens.
  A tool raises `Row.mailCount`, not the number of rows.
- `totalRemaining` only goes down. Bonuses (batch, trash, aftermath) multiply
  free space, never mail cleared. New mail earns space without lowering the
  inbox count.

## Values, lifetimes and saves

- Every number lives in `Tuning`, under the name the design table uses. Add
  the field there, read it from the rule, and update the design table in the
  same change. `Tuning.Economy.attachmentShare` is a placeholder the design
  does not give yet.
- A price or a trash size is an `EarningSpan`: seconds of an inbox's expected
  earnings, never the live rate, so a price cannot move while the player saves
  for it.
- Every cleared row goes through `GameState.clear`. Anything paid on top of a
  row (gold) is kept out of the earnings meter and the trash; counted there,
  gold and trash feed each other without limit.
- Give each new value a lifetime: this gesture, this inbox, or the whole game.
- `GameState` is the save. Changing a stored property's name or shape, or a
  `MailKind`, `Upgrade` or `Perk` raw value, breaks saves on players' devices:
  bump `SaveCodec.currentVersion`, keep decoding the old version (a frozen
  struct such as `SavedStateV1`), and add a fixture beside
  `SaveFixture.version2` instead of editing one.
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
