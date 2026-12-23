---
name: authoring-skills
description: Add, change, split or remove a project skill of the snow-shoveling game, or bring one in from another repository - what belongs in a skill rather than AGENTS.md or docs/, the frontmatter, symlink, table row and evals each one needs, and how to adapt a borrowed skill instead of copying it. Use when editing anything under .agents/skills/, when a skill never fires or repeats another, or when just check-docs reports a skill problem.
---

# Keep each skill worth loading

## Decide where the text belongs

| Text | Home |
| --- | --- |
| What the game is, its numbers and decisions | `docs/`. A skill links to it |
| A rule every task needs, or a permission | `AGENTS.md` |
| How to do one kind of recurring work here | A skill |
| Detail only some of that work needs | That skill's `references/`, linked with when to read it |

This repository has no `.claude/rules/`. State a rule in one place and link to
it. Extend a skill whose subject already covers the new text before starting
another.

## Bring one in from another repository

Take the reasoning, not the page. For each instruction ask what mistake it
prevented there and whether this game can make that mistake now.

1. Drop what depends on a tool, module, check or team that does not exist here.
   Another Swift app's rules on repositories, localization or coverage floors
   are not this game's rules.
2. Rewrite the rest around this game's own cases: scooping, loads, yen, places,
   replayed input, saves.
3. Fold it into an existing skill where one owns the subject.
4. Leave out anything whose time has not come, and say so in the report.

## Shape

- The folder name equals `name`. The frontmatter holds only `name` and
  `description`, one line each, with no colon followed by a space.
- `description` says what it covers and when to load it, in the words a request
  would use, and names the neighbor when two could match.
- The body is English and short; aim for under 100 lines. Write the decision and
  its reason. Leave out what a capable developer does anyway.
- Do not assign a model or effort to any step.
- Name only commands that have worked here.
- End with `## Self-check`: what to verify and what to report.
- `evals/evals.json` holds about three requests with the behavior expected.
  Include one the skill should push back on.

## Wire it up

Real files live in `.agents/skills/<name>/`. Add the symlink
`.claude/skills/<name>` pointing to `../../.agents/skills/<name>`, and the row in
the skill table of `AGENTS.md`, in the same commit. Removing a skill undoes all
three; search for its name afterwards.

## Self-check

Run `just check-docs`. It checks wiring and links, not whether the skill helps.
Read the description beside the others for overlap, and say whether you tried
the evals or only wrote them.
