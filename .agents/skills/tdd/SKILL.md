---
name: tdd
description: Change a game's behavior test-first - pick the surface a test drives, write the failing test, prove it fails for the right reason, make the smallest change that passes, refactor, and start every bug fix from a regression test. Use when adding or changing a rule, scoring or money, an upgrade, a gesture threshold, a save or a script, when fixing a bug, or when a test written after the code only restates it. Where a test goes and what it asserts is writing-tests.
---

# Watch the test fail before writing the code

A test written afterwards asserts whatever the code happens to do. Seeing it
fail first is the proof that it can tell right from wrong.

## Choose the surface

Drive `GameState` with a seed, a `Tuning` and commands, through GameCore's
public API. If the decision sits in `GameScene`, a SwiftUI view or `App/`, move
it into GameCore first ([implementing-gameplay](../implementing-gameplay/SKILL.md)).
A layout calculation is driven through its layout value type, and a motion
through a failing [scenario](../verifying-rendering/SKILL.md).

Feel, fun and reach are judged by the owner on a device. Do not invent a test
for them. A rename or a reformat needs no new test.

## Red

- One behavior per cycle, named after what the player observes. Load
  [writing-tests](../writing-tests/SKILL.md) for its place, its cases and the
  source of the expected value.
- Run `just test-fast <name>` and read the reason. A failed assertion counts.
  A symbol that does not exist yet counts for new code. A filter that matched
  no test, or an unrelated compile error, proves nothing.
- If it passes at once, it does not cover the change. Rewrite it.
- List the edges before the first test: just under, exactly at, past, empty, twice,
  after the end. Write the plain case first, then take the edges one by one, while
  the rule is still cheap to change.

## Green, then refactor

Write only what the failing test demands, then run `just test`. An existing
assertion changes only when the design changed, and the report says so.
Restructure while the tests stay green; a refactor that needs a new expected
value has changed behavior.

When a new rule replaces an old one, write the new rule's test first, and delete
the old test in the commit that deletes the rule, never earlier to get to green.

## Fix a bug

Reproduce the sequence the player met with a fixed seed, and see the test fail
with the bug's own symptom. Then fix the cause and keep the test. If the bug
shows only on screen, let a scenario reproduce it, find the wrong decision, and
start the test from there.

## Signs the cycle was skipped

- Several tests appear together with finished code, and none was seen failing.
- The expected value was copied from what the code printed.
- A test needs three fakes to reach one rule: the rule is in the wrong place.
- The test changes with every refactor: it describes the steps, not the result.
- Code was added for a case no test asked for.

## Self-check

Report the test, the failure seen before the change, and the result after. The
test and the code go in the same commit; a red test is never committed alone.
