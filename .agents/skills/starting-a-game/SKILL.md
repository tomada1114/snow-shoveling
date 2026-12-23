---
name: starting-a-game
description: Start a new iPhone game repository from an existing one - what to copy unchanged, what to rename, what to throw away, which decisions come first, and the first playable path. Use when creating a new game from this repository, when replacing one game's rules with another's, or when a leftover of the previous game turns up.
---

# Start the next game from this one

The way of working carries over; the game does not. Copy the first, remove the
second completely, and let the checks prove it at each step.

## 1. Decide before copying

Ask the owner for these; each is costly to change later.

| Decision | Why early |
| --- | --- |
| The one action the player repeats, and what makes it feel good | Everything else hangs from it |
| Portrait or landscape, iPhone only or also iPad | Decides every layout |
| The oldest iOS version | Decides which interfaces exist |
| Display name, code name, bundle identifier | The identifier is permanent once a build is distributed |
| Public or private repository | Decides what may be written in commits and issues, and which services are free |

The code name appears in the project and target. The module names (GameCore and the
others) name roles, so they stay as they are in every game.

## 2. Copy unchanged

- `AGENTS.md`, `CLAUDE.md`, `.agents/skills/`, and `.claude/skills/` as symlinks
- `justfile`, `mise.toml`, `.xcode-version`, `scripts/`, `.githooks/`, `.github/`
- `.swiftlint.yml` files, `.swiftformat`, `.editorconfig`, `.gitignore`
- `.codex/`, the Codex settings and command rules

Copy tracked files only, so that no build output, personal setting or secret comes
along. If something here must be edited before it fits the new game, it was in the
wrong place: fix it in the source repository too
([authoring-skills](../authoring-skills/SKILL.md)).

## 3. Rename

Change the project, target and scheme name and the bundle identifier in
`project.yml`, then the same name in the `justfile`, `.swiftlint.yml`, the CI
workflow, the `App` type and `README.md`. In `.codex/`, rename the rules file and
change the names, the bundle identifier and the example commands inside: Codex checks
each rule against its examples. Reset the version to its first value. Then search every
tracked file, and file names, for the old name in each spelling: joined, hyphenated,
lower case, and the displayed name.

## 4. Keep the skeleton, remove the game

| Keep | Remove |
| --- | --- |
| `GameStore`, `Command`, `GameEvent`, `apply` and `advance` with no old cases | Old rules, items, text, prices |
| `SeededGenerator`, `SaveCodec` at version 1, the save stores | Old save versions and every `SaveFixture` |
| An empty `Tuning`, `Theme`, `GameScene` with pointer input | Old nodes, colors, layouts |
| `Scenario`, `Stage`, the offscreen renderer, one empty-screen scenario | Old scenarios and images |
| `AutoPlayer`'s shape, `ArchitectureBoundaryTests` | Old pacing expectations and tests of old rules |

Never carry a bundle identifier or a save format from a game that has players.
Images, sounds and fonts come along only if their license covers the new game.

## 5. Write the game down

Start the game's own documents at the index that `AGENTS.md` tells the reader to
open first. One page is enough: what the game is, the central action, what it
promises, what it will not be, what is undecided. Mark a proposal as one. Leave out
empty headings meant for later.

## 6. Commit, then check

1. Commit the bare skeleton once `just install` and `just check` pass.
2. Make one commit that breaks a lint rule and see the hook refuse it. A copied hook
   that was never installed looks exactly like a passing one.
3. Create the remote only when the owner asks. Watch the first CI run to the end; a
   runner label or an Xcode version may differ.
4. Once CI has passed on the default branch, ask the owner before running
   `just github-setup`. It writes the labels, the repository settings and the branch
   protection kept in `.github/` to GitHub, and ends direct pushes to that branch.
   Set the description and topics by hand, and confirm that secret scanning and push
   protection are on.

## 7. The first playable path

Build one action, one reaction, one reward and an ending before any second item or
screen ([designing-gameplay](../designing-gameplay/SKILL.md)). Then let the owner
play it on a device. Plan the rest after that answer
([writing-issues](../writing-issues/SKILL.md)).

## Self-check

The search for the old names finds nothing outside history. `just check` and the
first CI run pass. The app starts on an empty scene in Simulator with the new name
under its icon. Report the decisions still open and the settings waiting for the
owner.
