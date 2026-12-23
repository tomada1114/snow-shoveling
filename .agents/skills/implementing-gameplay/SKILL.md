---
name: implementing-gameplay
description: Implement a game's rules in GameCore - state, commands, events, randomness and time, money and upgrades, saving and tuning values. Use when adding or changing what a gesture does, how something is scored, counted or paid, what something costs, or what is saved.
---

# Implement game rules

Rules live in the GameCore module, which knows nothing about screens or devices.

## One path in, events out

- State changes only through `GameState.apply(_:tuning:)` and `advance(by:)`. A
  new player action is a new `Command` case. It carries positions in the game's
  own units, never screen points, so a test, the auto-player and a rendering
  scenario can all replay the same game.
- Return what happened as `GameEvent`s. The state is already final when the events
  are returned, and discarding every event must leave the same state. A rule that
  waits for an animation would make scores depend on frame timing.
- A command the state cannot accept (a finished level, a purchase without the
  money) changes nothing and returns no events.

## Keep the game replayable

- Rules never read a clock or the system random source. Randomness comes from the
  `SeededGenerator` stored in the state; time arrives as the `Duration` passed to
  `advance(by:)`. The seed is drawn in `App/` only.
- One long gesture sent in one piece or in many small pieces gives the same
  result. Otherwise the touch sampling rate becomes a rule.
- Hold exact quantities as integers in the smallest unit, and decide where the
  remainder goes when dividing. Floating-point totals drift from their parts.
- Keep in the state only what a rule reads. When a huge world is only shown as a
  total, store the total and the part being played, so the size of the state does
  not grow with the numbers on screen.

## Values, lifetimes and saves

- Every number lives in `Tuning`, under one name that the specification also uses.
  Add the field there and read it from the rule.
- Give each new value a lifetime: this gesture, this level, or the whole game.
- `GameState` is the save. Changing a stored property's name or shape, or the raw
  value of a saved enum, breaks saves on players' devices. Follow
  [saving-progress](../saving-progress/SKILL.md) in the same change.
- Tell a tunable number from an invariant. A price is tuned; "progress never goes
  below zero" is not, and gets a check, not a field. When two values must agree (a
  step below its maximum, a table as long as the level count), test the shipped
  `Tuning` for it, so a careless edit fails on the Mac.
- GameCore imports no UI, rendering or device framework (lint and
  `ArchitectureBoundaryTests` enforce it). A device effect is a value GameCore
  chooses, such as `FeedbackCue`, that `App/` performs. Storage stays behind
  `SaveStoring`.
- `GameStore` is the one live game shared by the scene and SwiftUI. Keep it a thin
  owner; a decision belongs in `GameState` where it is tested as a value.
- What a screen lists (prices, availability, the next value) is computed in
  GameCore as a value. The screen and the auto-player read the same list, so they
  cannot disagree about what is affordable.

## Structures this design does without

Each of these solves a problem that the one path in already removes. Propose one
only with the case it would fix.

| Not used | Because |
| --- | --- |
| An event bus or notifications between parts | Events are returned to the one caller, in order |
| A dependency container | `App/` builds a handful of objects by hand |
| A protocol per type | A value needs no fake. A protocol is for the world outside: storage, the store, a clock |
| An entity-component framework | The rules handle few kinds of thing; plain structs replay and save as they are |
| Undo or replay by storing states | A seed and the list of commands already replay the game |

Creating a state, a store or a tuning does nothing but fill in values: no file
access, no timer. Work starts with a call someone can see.

## Self-check

Write the test first ([tdd](../tdd/SKILL.md)). Replay the same seed and commands
twice and compare states. Repeat the final command and check nothing changes.
Round-trip the state through `SaveCodec` mid-game and keep playing both copies.
Report what ran, and what only a
[rendering scenario](../verifying-rendering/SKILL.md) or the device can show.
