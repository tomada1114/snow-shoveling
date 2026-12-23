---
name: designing-errors
description: Decide how a failure is represented, passed on, shown to the player and logged in a game - refused action versus error versus programmer mistake, error enums and typed throws, translating system errors, wording, retry and log privacy. Use when adding a throw, an error case, a catch or try?, when an error is swallowed or shown as raw system text, or when deciding what the player sees after a failure.
---

# Give each failure one owner

Ask who can do something about it. That decides the representation, the place it is
handled and whether the player hears of it.

## Which kind is it

| Kind | Example | Representation |
| --- | --- | --- |
| A normal "no" of the game | Buying without the money, a move after the end | No change and no events; or a status in the offered list |
| Something absent | No save yet, setting never changed | An optional or a default |
| The world failed | Disk full, damaged save, sound engine stopped | A thrown error |
| The code is wrong | An index out of range, inconsistent tuning | `precondition` with a message, met in a test long before the player |

A refused purchase is not an error. Throwing for it forces every caller to handle
something that happens all the time.

## Shape of an error

- One small enum per boundary, such as `SaveError`, not one for the whole game and
  not one per function.
- A case exists because the caller acts differently on it. "Unreadable" and "from a
  newer version" lead to different advice, so they are two cases. Two causes with
  the same consequence are one.
- Cases carry only what the caller needs, are `Equatable` so tests can name them,
  and hold no save contents and no finished sentence.
- Use typed throws (`throws(SaveError)`) at a boundary, so that a new case becomes a
  compile error in every `switch`. No `default` over an own error enum.

## Pass it on

- Translate a system error at the adapter that met it. A Cocoa error in GameCore or
  in a view ties them to a framework.
- Do not catch what you cannot improve. `catch` either acts, translates, or does
  not exist. An empty one is a bug report nobody receives.
- `try?` is right only when the reason truly makes no difference to what comes next.
- Leave the state as it was before the failed operation, or finish it. A purchase
  is never half done.
- Return the failure to someone who can act: `save()` that failed tells its caller,
  even if today the caller only tries again later.

## Tell the player

Speak only when progress, money or something they just asked for is affected. A
missed sound is silent.

Say what happened to their game, whether anything was lost, and what to do now, in
that order, without codes or framework names. The wording lives in `App/`, in one
exhaustive `switch` over the error, so a new case cannot reach the player unworded.
Offer a retry only if trying again can work. Never interrupt a drag or a
celebration; wait for the next pause.

## Log it

Log once, where it is handled, not at every level it passes. Use `os.Logger` with a
fixed subsystem and a category per area.

- `error` for something that needs a fix, `notice` for a notable event, `debug` for
  the rest. Nothing per frame.
- Values are private in release logs by default. Mark public only what identifies
  no one: the case name, a version number.

## Self-check

For each new case, name who handles it and what the player sees. Force it through
the fake in a test and assert the case, not its text. Search the change for `try?`,
empty `catch` and `default`. Report any failure that still ends in silence and why.
