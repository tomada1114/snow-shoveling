---
name: designing-game-feedback
description: Design or review how shoveling snow looks and feels — scooping, a full load, the throw and its bonus, finds under the snow, a cleared place and the arrival of spring — how large each moment's reward is, and how strong and in what priority haptics fire. Use when a throw feels flat or late, everything celebrates equally, cues compete within one gesture, a reward mechanic (combo, surprise, streak) is proposed, or an effect must stay readable with sound, haptics or motion reduced.
---

# Make every throw visible

Read the [game design](../../../docs/product/game-design.md), especially the
screen layout and "手触りの出発値". Start from the accepted gesture and its
complete outcome: which snow leaves the ground, how far the remaining weight
drops and how much money arrives. Cut the snow the instant the thumb touches
it, before any other effect, because a late first response reads as a missed
touch. Make every outcome readable with the sound off; sound may add emphasis
but never carry information alone.

Name timings by the names in the design's feel table — `throwDuration`,
`fullLoadShake`, `payDisplayDuration`, `counterRollDuration` and the rest —
so a proposal maps to one value in `Tuning.Feel`
([Tuning.swift](../../../Packages/YukikakiKit/Sources/GameCore/Tuning/Tuning.swift)).

## Pick one cue per gesture

Fire at most one haptic per gesture. GameCore chooses it as a `FeedbackCue`
and the App only plays it. The design's feel table says which moment is
light, medium or heavy. When one throw earns a bonus, uncovers a find and
clears the place, let the cleared place carry the accent and fold the rest
into its visuals instead of queuing cues. Keep the remaining weight honest
while bonuses inflate only money.

## Keep rules ahead of effects

The state is already settled when events arrive. Skipping every effect must
leave the same state and the same final screen, and the next scoop stays
available while effects fade. Keep each moment legible with "振動を切る" and
"揺れと光を弱める" on: replace shake and flash with a lasting change in
position, color or number rather than dropping the information.

## Size the response by rarity

Before adding an effect, list the events the gesture produces and how often
each happens at this point in the game. Common events get a short response,
rare ones a larger one, and spring stays the largest. An effect on every
event at full size makes nothing stand out. A reward acknowledges what the
thumb did; it never becomes pressure or the reason to continue. Read
[reward-design.md](references/reward-design.md) for the draft tiers, which
reward mechanics fit this game and which the design rules out, and the
research behind them.

The tiers for sound, haptics and number animation are a draft. Present any
tiering as a proposal for the owner to settle by playing.

## Self-check

Return the cue, what it outranks in the same gesture and what remains visible
with sound, haptics and motion reduced. Check a sequence with
[verifying-rendering](../verifying-rendering/SKILL.md) at the start, middle
and end frames. Leave haptic strength and timing on a real iPhone to the
owner, and route a timing comparison to [tuning-gameplay](../tuning-gameplay/SKILL.md).
