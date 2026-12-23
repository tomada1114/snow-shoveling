---
name: saving-progress
description: Save and restore a game safely - what goes in the save and what goes in preferences, when to write, format versions and migrations, fixtures from earlier builds, and what happens when a save cannot be read or written. Use when adding, renaming or removing a stored property or saved enum case, when a save fixture test fails, when progress is lost or reset, when adding a setting, or when adding an erase button.
---

# Never lose a player's progress

A crash costs a minute. A lost save costs the game, and it cannot be repaired
after release. The rules that produce the state are in
[implementing-gameplay](../implementing-gameplay/SKILL.md).

## What goes where

| Value | Home |
| --- | --- |
| Anything a rule reads, the random generator included | `GameState`, saved through `SaveCodec` |
| Sound, vibration, reduced motion | Preferences (`UserDefaults`), kept when progress is erased |
| Anything computed from the above | Nowhere; compute it again |
| What the player bought with money | The store's own record, never only the save |
| `Tuning` | Not saved, so a rebalanced price applies to old games too |

Because `Tuning` is not saved, check that an old state stays valid under new
values: a level above a lowered maximum, a target already passed.

## When to write

Write at moments the player would be angry to lose: leaving the app, opening a
panel, a purchase, a chosen reward, the end of a level. Do not write every frame.
Encode a whole state in one atomic write, so an interrupted write leaves the
previous save intact.

## Changing the format

Once a build has left this Mac, its saves exist. Then:

1. Raise `SaveCodec.currentVersion`.
2. Freeze the old shape in its own struct that nothing else uses, and convert it to
   the current state. Do not reuse live types; they will change again.
3. Decide each new value for an old game by what the player would expect, not by
   zero. Someone past level 5 has already seen the tutorial.
4. Add a `SaveFixture` with bytes the old build actually wrote. Never edit an
   existing fixture: when it fails, the format broke.
5. Test old bytes to a state, and keep playing that state.

Renaming a stored property or an enum case with a saved raw value is a format
change even though every test of the new code passes. Adding a case is safe for old
saves. Removing one is not. A `UserDefaults` key is a format too: a renamed key
silently resets the setting.

Before any build has been given to anyone, change the shape freely and drop the old
fixtures. Say that you did.

## When it goes wrong

| Situation | Behavior |
| --- | --- |
| No save exists | A new game. This is normal, not an error |
| The save cannot be read, or is damaged | Start playable, keep the file untouched, block writing over it, and tell the player |
| The save is from a newer version | The same, with advice to update |
| Writing fails | Keep playing, report it to the caller, try again at the next moment |
| Erasing fails | Keep the current game and say so |

Starting a new game and saving it over an unreadable file turns a bug that an
update could fix into a permanent loss. Only an explicit choice by the player may
remove that file.

## Testing storage

`SaveStoring` promises things to its callers: nothing saved loads as `nil`, the
last save wins, a failed write leaves the earlier data, erasing twice is fine.
Write those promises once as a set of cases and run it against `InMemorySaveStore`
and the file store in a temporary folder. A fake that behaves better than the real
store hides exactly the failures that matter.

## Self-check

Round-trip a state from the middle of a game, play both copies on with the same
commands and compare. Decode every fixture. Make load, save and erase fail in turn
and check what remains. Report the format version, whether it changed, and what
happens to a game saved by the previous build.
