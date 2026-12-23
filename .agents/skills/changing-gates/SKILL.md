---
name: changing-gates
description: Change what checks this repository - lint rules, the architecture test, the pre-commit hook, just check, CI jobs and tool versions - and recognize when a change weakens a check to make a failure disappear. Use when a lint rule, hook or CI job seems wrong, when tempted to disable, skip or exclude something to get to green, when adding a check, or when editing .swiftlint.yml, .swiftformat, .githooks/, scripts/lint.sh, the justfile or .github/workflows/.
---

# Change a check without losing it

A failing check is a finding about the code until shown otherwise. Fix the code
first. Loosening a check needs the owner's agreement, asked for with the finding
and the reason the rule does not fit.

## What counts as weakening

Most of these are invisible to every check, because they tell the check to stop
looking. Review is the only thing that catches them.

| Change | Do instead |
| --- | --- |
| `// swiftlint:disable`, a rule added to `disabled_rules`, a raised limit | Fix what the rule describes; split the function, name the number |
| A path added to an `excluded` or ignore list | Fix the file. Only generated output is excluded |
| An assertion loosened, a test disabled, skipped or deleted | Fix the code. An assertion changes only when the approved behavior did |
| A `SaveFixture` string edited until it decodes | Add a save version ([saving-progress](../saving-progress/SKILL.md)) |
| A framework removed from the forbidden list in the architecture test | Move the code to the module that may import it |
| `@unchecked Sendable`, `nonisolated(unsafe)`, `try!` | Change the type or handle the error ([writing-swift](../writing-swift/SKILL.md)) |
| `continue-on-error`, a job or step removed, a condition that skips it | Fix the cause of the red job |
| A retry around a flaky test | Find the shared state or the unseeded value |
| A pixel check moved to a point that always passes | Check a point only the right image colors |
| Committing without the hook | Fix what the hook reports |
| Spelling a refused command another way | Stop and ask |

## When the rule really is wrong

- Wrong for the whole project: change the configuration, in a commit of its own,
  with the reason beside the setting.
- Wrong at one place only: an exception on that one line with its reason beats
  relaxing the rule for every future file.

Never mix either with the feature that ran into it. The reader must be able to
judge the check on its own.

## Adding or changing one

1. Name the mistake it catches and show it happened or easily could. A check
   without a real mistake behind it only costs time.
2. Put it at the cheapest layer that sees the problem: the compiler, then lint,
   then a test, then CI, then review. A type that cannot express the mistake needs
   no check.
3. Give it one implementation. The recipe, the hook and CI call the same script,
   so passing here and failing there cannot happen. Keep the hook to seconds and
   leave tests and builds to `just check` and CI.
4. Write a message that says what was expected, what was found, and what to do.
5. Watch it fail on the mistake, then pass on the fix. A check never seen failing
   may be checking nothing. For a hook, make an ordinary commit with it.
6. If existing code breaks the new rule, fix that code in the same change, or do
   not turn the rule on.

A list kept in two places (forbidden imports in lint and in the architecture test)
changes in both in one commit.

## CI

- A third-party action is pinned to a full commit hash with the version in a
  comment. `permissions` stays at `contents: read` unless a step needs more, and
  no secret reaches a pull request's code.
- Give each job a time limit, so a hung simulator does not hold the queue.
- Rerun by machine only a job that never got a runner. Tell it by GitHub's own
  annotation, not by the red mark, and leave the run alone if any check failed: a
  rerun that can turn a failed check green hides a flaky test.
- A job name that branch protection requires is part of an interface. Renaming it
  blocks every pull request until the setting follows.

## Tool versions

Tools are pinned exactly in `mise.toml`, and Xcode in `.xcode-version`. A newer
formatter or linter reports new findings; fix the code in the same change rather
than pinning back or switching the rule off.

## Self-check

Run `just check`, and for a hook change a real commit. State which mistake the
check caught when tried, and whether anything is now checked less than before. If
so, quote the owner's agreement.
