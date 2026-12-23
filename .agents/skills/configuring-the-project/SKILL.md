---
name: configuring-the-project
description: Change the Xcode project, the Swift package or the toolchain - project.yml and generation, Info.plist keys, targets, versions, signing settings, whether to take a third-party library or an asset, moving a tool or Xcode version, and judging a bot's version bump. Use when editing project.yml, Package.swift, mise.toml or .xcode-version, when considering a dependency, when a Dependabot or Renovate pull request is open, or when a build differs between machines or between Debug and Release.
---

# Configure in one place

Every setting has one source that is tracked and readable. Something changed in the
Xcode window is lost at the next generation.

## The project

- `project.yml` is the source, and the `.xcodeproj` is generated and untracked. Edit
  the first and run `just build`, which regenerates.
- A plain Info.plist value is an `INFOPLIST_KEY_…` setting on the app target. A key
  that is a list or a dictionary needs the target's `info` block.
- A new target or module needs a reason in the direction of dependencies: something
  must be kept from importing something else. Update the architecture test and its
  lint rule in the same change.
- Settings that differ between Debug and Release stay few, and each is a difference
  the owner will not feel in play. Rules never differ.

Ask the owner before changing the bundle identifier, supported devices, the oldest
iOS version, capabilities or anything about signing. A capability also needs an
account-side record. A team identifier or profile name never goes into a tracked
file, which in a public repository identifies a person.

## A dependency

The default is none: SpriteKit, SwiftUI and Foundation cover this kind of game, and
each library is code nobody here has read. When one seems needed, bring the owner
the answers:

| Question | A reason to stop |
| --- | --- |
| Need: what would it take to write only the part used? | An afternoon |
| Life: recent releases, more than one maintainer? | Silent for a year |
| License: MIT, Apache-2.0, BSD, ISC, Zlib, or something else? | Unknown, or duties the app cannot meet |
| Weight: how many packages does it bring? | More than it replaces |
| Build time: plugin, macro or binary inside? | Code that runs on this Mac unread |
| Privacy: data collected, manifest included? | No manifest where one is required |
| Platforms: builds for macOS as well as iOS? | The Mac tests would stop building |

GameCore takes none in any case. Once agreed, commit the resolved versions together
with the manifest, and wrap the library behind the game's own type so that it can
leave again.

Images, sounds and fonts are dependencies too. Record the source and license, and
check that the license allows the file to sit in a public repository, which is
stricter than allowing it inside an app.

## Versions

- Tools are pinned exactly in `mise.toml`, never `latest`. Change the pin, run
  `just install`, then `just check`, and fix new findings in the same change.
- Xcode's version is in `.xcode-version`. CI needs a runner that has it, so read the
  runner's current software list before moving it, and look at the first run.
- Move one thing at a time. A new Xcode and a new linter together leave nobody
  knowing which one broke the build.
- `MARKETING_VERSION` is what players see. `CURRENT_PROJECT_VERSION` rises with
  every uploaded build.

## A bot's version bump

A green check says the workflows still run, not that the new code is wanted. Before
recommending the merge:

- Read the release notes of every version in between. Below 1.0.0 a minor bump may
  break things, so read it as a major one, even when the bot groups it with patches.
- For an action, the full commit hash and the version comment change together, and
  the hash is the one that tag points to.
- Stop and tell the owner when the bump changes `permissions`, a secret or a trigger,
  when the publisher or repository changed, or when it brings a new package.
- Never loosen a check to let a bump through
  ([changing-gates](../changing-gates/SKILL.md)). Fix the code, or leave the bump open
  and say what blocks it.

Merge only when the owner asked for that merge, on checks that ran after the last push.

## Self-check

Delete nothing by hand: regenerate with `just build` and run `just check`. Confirm
that the generated project is not staged, and search the diff for team identifiers.
Report the setting, why it is needed, and whether CI has run with it.
