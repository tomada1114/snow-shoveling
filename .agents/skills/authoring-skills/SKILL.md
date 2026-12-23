---
name: authoring-skills
description: Add, change, split or remove a project skill, or bring one in from another repository - what belongs in a skill rather than in AGENTS.md or the game's own documents, how to keep it usable in the next game unchanged, and the frontmatter, symlink, table row and evals each one needs. Use when editing anything under .agents/skills/, when a skill never fires or repeats another, or when just check-docs reports a skill problem.
---

# Keep each skill worth loading

## Decide where the text belongs

Skills and `AGENTS.md` are copied unchanged into the next iOS game. Anything true
of one game only would be wrong there.

| Text | Home |
| --- | --- |
| What this game is: its name, numbers, look, decisions, own types | The game's documents, never a skill |
| A rule every task needs, or a permission | `AGENTS.md` |
| How to do one kind of recurring work in any such game | A skill |
| Detail only some of that work needs | That skill's `references/`, linked with when to read it |

A skill stands on its own. It does not link to the game's documents, and it stays
correct when they are absent. It may name the shared conventions: the modules
(GameCore, GameRendering, GameSimulation, GamePreview, App), the types every game
here has, and the `just` recipes. Links go only to other skills and to its own
references.

Test a sentence by imagining a puzzle game and a shooter. If it is false or odd in
one of them, move it out or state the general rule behind it. Take examples from
ordinary game vocabulary: coins, levels, hits, upgrades.

Leave out a procedure that a capable model follows well without help, such as the
order of git and pull request commands. What stays is what it cannot know or would
get wrong: a decision, a limit, a trap met here.

State a rule in one place and link to it. Extend a skill whose subject already
covers the new text before starting another. There is no `.claude/rules/`.

## Bring one in from another repository

Take the reasoning, not the page. For each instruction ask what mistake it
prevented there and whether a game built this way can make that mistake.

1. Drop what depends on a tool, module, check or team that does not exist here.
2. Rewrite the rest around replayed input, tuning values, scenes and saves.
3. Fold it into an existing skill where one owns the subject.
4. Leave out what serves a different kind of product, and say so in the report.

## Shape

- The folder name equals `name`. The frontmatter holds only `name` and
  `description`, one line each, with no colon followed by a space.
- `description` says what it covers and when to load it, in the words a request
  would use, and names the neighbor when two could match.
  Good: "Save and restore a game safely - ... Use when adding or renaming a stored
  property, when a save fixture fails". Bad: "Best practices for saves", which
  matches no request.
- A rule still makes sense with its example deleted. If only the example carries
  it, the next reader copies the example instead of the rule.
- A claim about something outside the repository (an Apple interface, a store rule)
  carries its link and the date it was checked. If it was not checked, leave it
  out.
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

Run `just check-docs`. It checks wiring and that links stay among the skills, not
whether the skill helps. Search the skill for the game's own words. Read the
description beside the others for overlap, and say whether you tried the evals or
only wrote them.
