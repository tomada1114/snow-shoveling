---
name: writing-repo-scripts
description: Write or change the repository's own automation - shell and Python scripts, just recipes, git hooks and the GamePreview command line - with useful failure messages, tests in temporary folders and no surprise dependencies. Use when editing anything under scripts/, .githooks/ or the justfile, when adding a command-line option to GamePreview, or when a script works here but fails in CI or in a hook.
---

# Scripts that explain their own failure

A script's failure is read by someone, often an agent, who will do exactly what the
message suggests. Most of the care goes there.

## Does it need to exist

A command typed twice is a line in the `justfile`. Write a script when there is a
decision to test or output to interpret. Anything that knows the rules of the game
belongs in Swift, in GamePreview or GameSimulation, where the types are.

## Language

- Shell for calling other programs in order. Python, standard library only, for
  reading files, parsing or comparing.
- Shell scripts start with `#!/usr/bin/env bash` and `set -euo pipefail`, and run
  on macOS's own bash 3.2: no associative arrays, no `mapfile`, no `${name,,}`, and
  no expansion of a possibly empty array under `set -u` without a guard. CI runs
  Linux too, so avoid options that only one `sed`, `mktemp` or `readlink` has.
- Quote every expansion. Read file names with `-z` and `read -d ''`.
- Under `pipefail`, a reader that stops early (`grep -q`, `head`) can fail the
  writer. Capture the output first, then search it.
- Call pinned tools by bare name and let the caller supply the path: the recipe and
  the hook use `mise exec --`, CI puts them on `PATH`.

## Behavior

- Find the repository from the script's own location, not from the current folder.
- Say in the header comment what it checks or makes, its arguments and exit codes.
- A check changes nothing. A script that writes says where, and running it twice
  gives the same result.
- Refuse an unknown argument. A misspelled option that is ignored looks like
  success.
- Results go to standard output, problems to standard error, and a failure is a
  non-zero exit. A run that found nothing to check says so, because "0 files, all
  passed" hides a wrong path.
- Report every problem found, not just the first, when they are independent.

A failure says four things: what failed and where, what was expected, what was
found, and the next command. Never print a secret or the text that matched one.

## In a git hook

Git sets `GIT_DIR` and sometimes `GIT_INDEX_FILE` for a hook. A script that runs git
in another repository from there, as its tests do, must remove every `GIT_*`
variable first or it will write into this one. A hook judges the staged content, not
the working copy, and finishes in seconds.

## Tests

Tests live in `scripts/tests/` and run with the check they belong to.

- Build a small tree in a temporary folder and point the script at it. Never run
  against the real checkout, the network or the user's settings.
- Test each way of failing, with its message, before the way of passing. Include the
  empty tree and a name with a space.
- Replace an external program with a small stub at the front of `PATH`, or pass the
  function that calls it as an argument.
- Write a fixture that looks like a secret in two halves joined at run time, so that
  scanners do not stop the commit.

## Recipes

A recipe has a comment that `just --list` shows. A new one people should know goes
into the command table in `AGENTS.md`. Quote its parameters inside the body.

## Self-check

Run the script, its tests and `just lint`. Break the input on purpose and read the
message as if you had never seen the script: would you know what to do next? Report
the run from a folder other than the root, and from a commit if a hook calls it.
