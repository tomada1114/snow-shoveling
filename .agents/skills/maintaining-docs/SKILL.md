---
name: maintaining-docs
description: Change the snow-shoveling game's documents without letting them drift from each other or from Tuning - record a decision the owner made, turn a proposal into a decision, settle or add an open question, or change a number that the design, code and skills repeat. Use when the owner approves, rejects or changes something in docs/, when a playtest settles an open question, or when two documents, or a document and the code, disagree.
---

# Keep the documents in agreement

The owner reads these documents. Write them in short, plain Japanese.

| Text | Owner |
| --- | --- |
| Rules, numbers, screens, what is left out | [game design](../../../docs/product/game-design.md) |
| What is undecided or needs playing | [open questions](../../../docs/product/open-questions.md) |
| How the Mac checks work | [development](../../../docs/development.md) |
| Structure, commands, permissions | `AGENTS.md` |

## Know whose decision it is

Only the owner's own words turn a 【案】 into a decision. Agreement with one
point does not cover the rest of its table, and silence is not approval. When
the scope of a yes is unclear, keep the mark and ask about the exact row.

## Make the change everywhere at once

1. Search `docs/`, `README.md`, `AGENTS.md`, `.agents/skills/` and `Tuning` for
   the number, the name and the old wording.
2. Edit the design first. Once a value is implemented, `Tuning` and the design
   table change in the same commit; go through
   [tdd](../tdd/SKILL.md) for the code.
3. Recompute what follows from it. The district 1 estimate depends on loads,
   strength and prices. If you cannot recompute it, say in the text that it
   predates the change.
4. Rewrite in the present tense, in place. Git holds what it used to say, so
   leave no dated entry, decision log or "changed from" note.

The design describes snow while the code still plays the mail version. That gap
is known: do not edit the design to match old code, and do not describe an
unbuilt rule as working. `README.md` says what runs today; update it when that
changes.

## Settle or add an open question

Write the answer into the design, then remove the item from the open questions.
The items are numbered and `docs/development.md` and the
[tuning-gameplay](../tuning-gameplay/SKILL.md) skill cite the numbers, so keep
the other numbers as they are and fix every mention of the removed one. A new
item takes the next unused number.

## Self-check

Run `just check-docs`. It finds broken links and headings and skill wiring; it
cannot see two documents that state different numbers, so search again for the
old value. Report which documents changed, what became a decision and on which
words of the owner, and what is still 【案】.
