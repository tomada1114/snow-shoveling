---
name: designing-game-feedback
description: Design or review how clearing mail looks and feels — rows leaving, batch clears, emptying the trash, the sweep, milestones and inbox zero — and how strong and in what priority haptics fire. Use when a clear feels flat or late, cues compete within one gesture, or an effect must stay readable with sound, haptics or motion reduced.
---

# Make every clear visible

Read the [game design](../../../docs/product/game-design.md), especially the
screen layout and "手触りの出発値". Start from the accepted gesture and its
complete outcome: which rows leave, how far the remaining count drops and how
much free space arrives. Change the row the instant the thumb touches it
(follow the finger, take a color) before any other effect, because a late
first response reads as a missed touch. Make every outcome readable with the
sound off; sound may add emphasis but never carry information alone.

Name timings by their `Tuning.Feel` fields — `rowExitDuration`,
`rowCollapseDuration`, `batchStagger`, `batchHoldBeforeExit`,
`counterRollDuration` and the rest — so a proposal maps to one value in
[Tuning.swift](../../../Packages/UnreadZeroKit/Sources/GameCore/Tuning/Tuning.swift).

## Pick one cue per gesture

Fire at most one haptic per gesture. GameCore chooses it in
`FeedbackCue.cue(for:feel:)`: light for a single row, medium for ten rows or
more, heavy for the sweep and for an emptied inbox; the App only plays it.
When one swipe clears a batch, fills the trash and empties the inbox, let the
inbox zero carry the accent and fold the rest into its visuals instead of
queuing cues. Count each mail once in the rolling counter, and keep the
remaining count honest while bonuses inflate only free space.

## Keep rules ahead of effects

The state is already settled when events arrive. Skipping every effect must
leave the same state and the same final screen, and the next gesture stays
available while effects fade. Keep each moment legible with "振動を切る" and
"揺れと光を弱める" on: replace shake and flash with a lasting change in
position, color or count rather than dropping the information.

The tiers for sound, haptics and number animation are not settled yet. Treat
any proposed tiering as a draft for the owner to decide.

## Self-check

Return the cue, what it outranks in the same gesture and what remains visible
with sound, haptics and motion reduced. Check a sequence with
[verifying-rendering](../verifying-rendering/SKILL.md) at the start, middle
and end frames. Leave haptic strength and timing on a real iPhone to the
owner, and route a timing comparison to [tuning-gameplay](../tuning-gameplay/SKILL.md).
