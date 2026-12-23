---
name: writing-swift
description: Conventions every Swift file of the snow-shoveling game follows - value types, exhaustive switches, access control, where a constant lives, error handling, logging and Swift 6 concurrency across GameCore, GameRendering, GameSimulation, GamePreview and App. Use when writing or reviewing any Swift file here, when choosing between private, internal and public, when adding a log line, or when a Sendable, actor-isolation, lint or macOS-versus-iOS compile error appears.
---

# Write Swift that fits this project

This skill holds what is true in every module. Load the module's own skill too:
[implementing-gameplay](../implementing-gameplay/SKILL.md) for GameCore,
[implementing-rendering](../implementing-rendering/SKILL.md) for GameRendering,
[writing-tests](../writing-tests/SKILL.md) for a test.

## Design

- Reach for a `struct` or `enum`. Use a `class` only for identity, as
  `GameStore` and SpriteKit nodes need.
- A `switch` over an enum declared in this package lists every case and has no
  `default`. A new tool or event then fails to compile everywhere someone has to
  decide about it. No lint rule checks this.
- Comment why, not what. Comments are Japanese, like the rest of the code.

## Access

Narrowest first: `private`, then internal, then `public`. `App/` and the tests
sit outside the module, so what they call is `public`. A test that seems to need
an internal is testing a detail; test the behavior it produces instead of
widening access or adding `@testable`.

## Where a constant lives

| Kind | Home |
| --- | --- |
| A number someone might tune, including durations | `Tuning` |
| Colors and fonts of the scene | `Theme` |
| Positions and sizes | The layout value type |
| Anything else | Beside the one type that uses it |

No global `let` and no shared constants file.

## Errors and logs

- No `try!` and no force unwrap in shipped code.
- Do not swallow an error. `try?` is fine where the next line turns `nil` into a
  decision, as `SaveCodec` does. A save that failed to write must reach a caller
  that can act on it.
- `print` is for `GamePreview` only. Elsewhere use `os.Logger`, and do not log
  what the player's save contains.

## Concurrency and two platforms

- The package builds in Swift 6 mode with warnings as errors. UI-facing state is
  `@MainActor` (`GameStore`, `GameSession`); rules are plain values.
- Do not silence a diagnostic with `@unchecked Sendable` or
  `nonisolated(unsafe)`. Make the type a value or isolate it; if neither works,
  ask the owner.
- The package compiles for macOS and iOS. Put a platform type behind `#if os`,
  and run both `just test` and `just build`, because each compiles one side.

## Self-check

Run `just fmt`, then `just lint`. Do not disable a rule to pass: a new entry in
`.swiftlint.yml` needs the owner's agreement. Report which of the Mac tests and
the iOS build ran.
