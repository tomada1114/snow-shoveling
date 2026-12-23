---
name: designing-game-feedback
description: Design or review how a game's actions look, sound and feel - the response to a touch, a hit, a gain, a level cleared and the ending - how large each moment's reward is, and how strong and in what priority haptics fire. Use when an action feels flat or late, everything celebrates equally, cues compete within one gesture, a reward mechanic (combo, surprise, streak) is proposed, or an effect must stay readable with sound, haptics or motion reduced.
---

# Make every action visible

Start from the accepted gesture and its complete outcome: what changed, by how
much, and what the player gained. Show the change the instant the finger touches,
before any other effect, because a late first response reads as a missed touch.
Make every outcome readable with the sound off; sound may add emphasis but never
carry information alone.

Give each duration, distance and strength a name in `Tuning`, and discuss effects
by those names, so a proposal maps to one value someone can change.

## Pick one cue per gesture

Fire at most one haptic per gesture. GameCore chooses it as a `FeedbackCue` and
the App only plays it. When one action causes several events, let the rarest
carry the accent and fold the rest into its visuals instead of queuing cues.
Merge sounds and haptics that would fire within a short window, around 80 ms.

## Keep rules ahead of effects

The state is already settled when events arrive. Skipping every effect must leave
the same state and the same final screen, and the next input stays available
while effects fade. A number shown to the player is the true one; an effect never
rounds it up.

With haptics off or motion reduced, replace shake and flash with a lasting change
in position, color or number rather than dropping the information.

## Size the response by rarity

Before adding an effect, list the events the gesture produces and how often each
happens at this point in the game. Common events get a short response, rare ones
a larger one, and the ending stays the largest. An effect on every event at full
size makes nothing stand out. Read [reward-design.md](references/reward-design.md)
for the tiers, which reward mechanics fit which promises, and the research behind
them.

Present any tiering as a proposal for the owner to settle by playing.

## Self-check

Return the cue, what it outranks in the same gesture and what remains visible
with sound, haptics and motion reduced. Check a sequence with
[verifying-rendering](../verifying-rendering/SKILL.md) at the start, middle and
end frames. Leave haptic strength and timing on a real iPhone to the owner, and
route a timing comparison to [tuning-gameplay](../tuning-gameplay/SKILL.md).
