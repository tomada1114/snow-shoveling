---
name: writing-issues
description: Write GitHub issues for a game that another session can implement without asking back - split a specification or a feature into pull-request-sized issues, order them with Depends on lines, mark what the owner judges by playing, decide whether an observation deserves an issue at all, and keep the open list true. Use when asked to file an issue, turn a design into issues, split work, note a bug or an idea for later, or tidy the open issues.
---

# Write an issue someone else can finish

The reader has the repository and the issue, not this conversation. Whatever was
decided here and is missing there will be guessed.

## File, fold in, or drop

| What came up | What to do |
| --- | --- |
| Belongs to the change being made now | Do it there; no issue |
| Real, outside this change, can wait | File it, if the owner agreed to filing |
| Another open issue already covers it | Add the new fact to that issue |
| Depends on a choice only the owner can make | Ask the question; file once it is answered |
| Nobody would act on it if they read it in a month | Drop it, and say so |

Search open and closed issues for the subject first
(`gh issue list --state all --search "<words>"`).

## Split a design

1. Read the specification and what the code already does. File only the difference.
2. Cut by what the player can do afterwards, not by module. "Coins can be spent on
   one upgrade" is an issue; "all shop models" is not, because nobody can play it.
3. Make the first issues a thin path through the whole game: one action, one
   reward, one thing to spend it on, an ending. Width comes later.
4. One issue is one pull request that leaves the game playable and the checks
   green. Split when the acceptance list covers two subjects; merge when one half
   cannot be checked alone.
5. Add an edge only where the work truly cannot start before the other is merged.
   A chain in which everything waits for the previous one is usually a cut along
   the wrong line.
6. Put a stop for playing after the first playable path and after each change to
   the central action. What follows may change with the owner's answer, so keep
   later issues short until then.

Show the list to the owner before filing: title, one line of purpose, dependencies
and where the stops are. File after agreement, in dependency order so that each
number exists when it is referred to.

## The body

Write in the language of the repository's documents, headings included.

```markdown
## Purpose
What changes for the player, and why now.

## Do
- The behavior, with exact values and where each value was decided.

## Done when
- [ ] Something a test, a scenario image or a command shows.

## Decided by playing
- The moment to try, and the question to answer.

## Not in this issue
- The nearby thing a reader might add.

Depends on #N
```

- **Purpose** lets the implementer choose well where the issue is silent.
- **Values** are written out. "A suitable price" sends the decision to someone
  without the context. A value not yet decided is a question to the owner, or is
  marked as a starting value to tune.
- **Done when** lists observations, not activities. "The last purchase disables the
  button and a second tap changes nothing" can be checked; "purchases work
  properly" cannot. Include the limit, the refusal and the ending, not only the
  usual case.
- **Decided by playing** holds everything about feel. A test cannot close it, and
  leaving it among the checks makes the implementer claim something nobody felt.
- **Dependencies** go one per line as `Depends on #N`, exactly. The next issue to
  take is the lowest-numbered one whose dependencies are all closed, and one fixed
  form lets a search or a script answer that.
- Do not repeat what `AGENTS.md` or a skill already says: which commands to run, how
  to test, how to commit. It would be copied into every issue and go stale there.
- Omit a section with nothing to say, apart from Done when.

A bug report instead gives what was done, what was expected, what happened, the
version, and the seed if known. State the cause only if it was found, and mark a
guess as a guess.

Name files and types only as a pointer to where to start; they move. In a public
repository, leave out personal details, secrets and material that may not be
redistributed. A bare `@name` notifies a person; put such text in backticks.

## Keep the list true

The open issues are the plan. When a decision changes one, edit its body so it
reads correctly from the top; do not leave the correction in a comment. Close one
that is no longer wanted, with the reason. After renaming a value or a file, search
the open issues for the old name.

## Self-check

Read each body as a stranger: is any value missing, does any line need this
conversation, could each "Done when" be answered yes or no? After filing, list the
issues again and confirm that every `Depends on` number points to the intended one.
Report the links, the order, and the questions still open.
