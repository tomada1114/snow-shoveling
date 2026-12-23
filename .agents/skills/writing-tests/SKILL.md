---
name: writing-tests
description: Write or review one test of the snow-shoveling game and put it in the right place - GameCore rules, layout, the auto-player, a rendering scenario, the Simulator or the device; expected values from the design tables, boundary cases for load, strength, bonuses and prices, fakes instead of mocks, save fixtures, and what makes a test worthless. Use when adding, reviewing or repairing a test, when a test is flaky, when a save fixture fails, or when checking pacing and prices. The order of work is tdd.
---

# A test that can catch the bug

[tdd](../tdd/SKILL.md) decides when a test is written. This skill decides where
it goes and whether it is any good. Run `just test` (seconds, on the Mac) or
`just test-fast <name>`.

## Put it in the cheapest place that can fail

| What could break | Where to catch it |
| --- | --- |
| A weight, a price, a place being cleared, a save | `GameCoreTests`: `GameState` with a fixed seed and commands |
| A threshold between "almost" and "did it" | `GameCoreTests`, at the boundary and just below it |
| Where something sits, what a point hits | `GameRenderingTests`: the layout type with numbers |
| Pacing, time between purchases, leftover money | `GameSimulationTests`: `AutoPlayer` over a whole district |
| Something left on screen, a motion ending in the wrong place | A [rendering scenario](../verifying-rendering/SKILL.md) |
| Safe areas, SwiftUI overlays, suspend and resume | Simulator ([checking-ios-builds](../checking-ios-builds/SKILL.md)) |
| Feel, reach, frame rate, heat | The owner on a device |

If a rule can only be checked in a scene, it is in the wrong module.

## Expected values come from outside the code

Work the number out by hand from the
[game design](../../../docs/product/game-design.md). Clearing 10 kg of heavy
snow pays 30 yen. A test that computes `weight * price * bonus` agrees with the
same mistake in the code.

Give a behavior test its own small world: copy `Tuning.starting` and shrink it.
Keep the check that shipped values match the design table separate, in
`TuningTests`. Then a price change breaks one test, not thirty.

## Cases to sweep

- Load: just under full, exactly full, still dragging when full, releasing an
  empty tool.
- Strength: snow thinner than one pass; heavy snow when strength is below its
  hardness, which still loses the minimum.
- Bonus: just below and exactly at each multiple of the tool's starting load,
  which upgrades do not move.
- Money: one yen short, exactly enough, the same purchase twice, the last step.
- Place: just above and just below the share where the rest slides off, input
  after it is cleared, the last throw of the town.
- After a refused command, the state is unchanged and no event is returned.

On every change to scooping or throwing, also check the promises: the remaining
weight never rises, snow in the cells and on the tool adds up to it, bonuses
change money only, and the game can always be finished.

For pacing, print `AutoPlayer.Report` and read it as well as asserting: a run
can stay inside its length while everything is bought in the first half. Look at
several seeds. It measures a scripted player, not a person.

## House style

- Swift Testing, named as a sentence in backticks that states the behavior:
  ``func `a full tool stops cutting snow`()``. Suites name the type and the
  subject: `@Suite("GameState — scooping")`.
- One behavior per test. Put variations in `@Test(arguments:)`.
- Import the module without `@testable`. Files sit in the folder matching the
  code under test.
- Assert the exact value, and the next state as well as the immediate reward.
  "Greater than zero" passes while the answer is wrong.
- Never sleep. Move time with `advance(by:)` to just before and exactly at the
  boundary.
- A port gets one in-memory fake that can inject failures and count calls
  (`InMemorySaveStore`), not a mock of each call. A test of the real file store
  uses its own temporary folder.
- `SaveFixture` strings are bytes an earlier build wrote. When a fixture test
  fails, the save format broke: fix the code or add a version.
- When `ArchitectureBoundaryTests` fails, move the code to the right target
  instead of loosening the list.

## Reject in review

- A test that never failed, or that passes with the change removed.
- An assertion loosened, or a test skipped or deleted, to get to green.
- A retry around a flaky test. Find the shared state or the unseeded value.
- Checking which methods were called when the resulting state would show it.

## Self-check

Break the code on purpose in the way the test is meant to catch, see it fail,
and restore it. After a save round trip, keep playing both copies and compare.
Report the command and its result, and which observations still need a scenario,
the Simulator or the device.
