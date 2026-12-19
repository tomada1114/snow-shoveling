---
name: testing-gameplay
description: Use TDD for Unread Zero's rules and gameplay bugs. Choose the smallest check that reproduces a failure - a GameCore test, a layout test, the auto-player, a rendering scenario or the device - and write it in this project's Swift Testing style. Use when adding a rule, fixing a bug, or checking pacing and prices.
---

# Test gameplay

Start with one observable example. For a bug, reproduce the failing sequence
before changing code, see the test fail for the intended reason, make the
smallest fix, then tidy with the suite green. Run `just test` (seconds, on the
Mac) or `just test-fast <name>`.

| What could break | Where to catch it |
| --- | --- |
| A count, a price, an inbox transition, a save | `GameCoreTests`: drive `GameState` with a fixed seed and commands |
| Which row a point hits, where a row sits | `GameRenderingTests`: `BoardLayout` with numbers |
| A threshold between "moved a little" and "did it" | `GameCoreTests`, at the boundary and just below it |
| Pacing, time between purchases, leftover currency | `GameSimulationTests`: `AutoPlayer` over a whole inbox |
| A row left on screen, an animation ending in the wrong place | A [rendering scenario](../verifying-rendering/SKILL.md) |
| Safe areas, SwiftUI overlays, suspend and resume | Simulator ([checking-ios-builds](../checking-ios-builds/SKILL.md)) |
| Feel, reach, frame rate, heat | The owner on a device |

## Make the case deterministic

Pass the seed and build the state in the test; the rules read no clock and no
system randomness, so the same seed and commands give the same state. When a
case needs a small world, copy `Tuning.starting` and shrink it (two inboxes of
2 and 3 mails reach the end in five swipes). Advance time with
`advance(by:)` to just before and exactly at a boundary. Use worked numbers,
not a second copy of the rule's formula. Rule tests start from `Tuning.quiet`,
which pins the prices; only `FirstInboxTests` reads the shipped ones.

For pacing, print `AutoPlayer.Report` and read it as well as asserting: a run
can stay inside its length band while everything is bought in the first half.
Look at a couple of hundred seeds before trusting a band, since gold mail moves
purchases by tens of seconds.

Check the promises on every change that touches clearing: the total never
rises, bonuses change free space only, and the game can always be finished.

## House style

- Swift Testing. A test is named as a sentence in backticks stating the
  behavior: ``func `a swiped row leaves the inbox and a new row closes the gap`()``.
  Suites are `@Suite("GameState — swiping rows") struct GameStateSwipeTests`.
- Tests import the module without `@testable` and use its public API. Files
  sit in the folder matching the code under test.
- A port gets an in-memory fake that can inject failures and count calls
  (`InMemorySaveStore`), not a mock of each call.
- `SaveFixture` strings are bytes an earlier build wrote. A failing fixture
  test means the save format broke; fix the code or add a version.
- `ArchitectureBoundaryTests` reads imports from source. When it fails, move
  the code to the right target instead of loosening the list.

## Self-check

Assert the next state as well as the immediate reward. Repeat a terminal
action and check it changes nothing. After a save round trip, keep playing
both copies and compare. Report which cases ran, with the command and its
result, and which observations still need a scenario, the Simulator or the
device.
