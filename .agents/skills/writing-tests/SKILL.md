---
name: writing-tests
description: Write or review one test of a game and put it in the right place - GameCore rules, layout, the auto-player, a rendering scenario, the Simulator or the device; where expected values come from, boundary cases, fakes instead of mocks, save fixtures, and what makes a test worthless. Use when adding, reviewing or repairing a test, when a test is flaky, when a save fixture fails, or when checking pacing and prices. The order of work is tdd.
---

# A test that can catch the bug

[tdd](../tdd/SKILL.md) decides when a test is written. This skill decides where
it goes and whether it is any good. Run `just test` (seconds, on the Mac) or
`just test-fast <name>`.

## Put it in the cheapest place that can fail

| What could break | Where to catch it |
| --- | --- |
| A score, a price, a level being cleared, a save | `GameCoreTests`: `GameState` with a fixed seed and commands |
| A threshold between "almost" and "did it" | `GameCoreTests`, at the boundary and just below it |
| Where something sits, what a point hits | `GameRenderingTests`: the layout type with numbers |
| Pacing, time between purchases, leftover money | `GameSimulationTests`: `AutoPlayer` over a whole stage |
| Something left on screen, a motion ending in the wrong place | A [rendering scenario](../verifying-rendering/SKILL.md) |
| Safe areas, SwiftUI overlays, suspend and resume | Simulator ([checking-ios-builds](../checking-ios-builds/SKILL.md)) |
| Feel, reach, frame rate, heat | The owner on a device |

If a rule can only be checked in a scene, it is in the wrong module.

## Expected values come from outside the code

Work the number out by hand from the approved rule: three hits at 40 coins with
a 1.5 times bonus pay 180. A test that computes `hits * coins * bonus` agrees
with the same mistake in the code.

Give a behavior test its own small world: copy `Tuning.starting` and shrink it.
Keep the check that shipped values match the specification separate, in
`TuningTests`. Then a price change breaks one test, not thirty.

## Cases to sweep

- A limit: just under, exactly at, still pushing past it, and releasing with
  nothing gathered.
- A threshold or bonus: just below and exactly at each step, and whether an
  upgrade moves it.
- Money: one short, exactly enough, the same purchase twice, the last step.
- An ending: just above and just below the condition, input after it is over,
  the last action of the whole game.
- One gesture sent whole and the same gesture sent in pieces.
- After a refused command, the state is unchanged and no event is returned.

On every rule change, also check what the game promises at all times. Write each
promise as an invariant over a long seeded run: totals equal the sum of their
parts, a value that must only fall never rises, and the game can always be
finished.

For pacing, print `AutoPlayer.Report` and read it as well as asserting: a run
can stay inside its length while everything is bought in the first half. Look at
several seeds. It measures a scripted player, not a person.

## House style

- Swift Testing, named as a sentence in backticks that states the behavior:
  ``func `a full inventory refuses another item`()``. Suites name the type and the
  subject: `@Suite("GameState — inventory")`.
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
- Keep the fake honest. Write what the port promises as one set of cases and run it
  against the fake and the real implementation. Then break one promise in the fake
  and see the set fail; a set that still passes checks nothing.
- Test a failure by its case (`#expect(throws: SaveError.corrupted)`), not by its
  message.
- A suite that needs a prepared state builds it through commands in a small helper
  named for the situation (`gameWithOneLevelLeft()`), so each test shows only what
  matters to it.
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
