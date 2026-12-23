---
name: tuning-gameplay
description: Turn the owner's playtest impressions of feel, pacing or prices into one small, reversible comparison. Use when the game works but an action feels off, a level drags, an upgrade is never or always bought, or a question left for playtesting needs an answer.
---

# Tune one thing at a time

Locate the moment the owner described and write down the question a change would
answer. If the game keeps a list of open questions, tie it to one of them. A rule
that misfired is a bug: reproduce it with [tdd](../tdd/SKILL.md) before tuning
around it.

Change one value and predict the observable difference first, such as "with a
shorter flight the owner can still tell a big hit from a small one". Every value
lives in GameCore's `Tuning`. If the game's written specification repeats the
value, change both in the same commit, because the two must never disagree.

## Compare under matched conditions

Hold the seed, screen size and input sequence fixed. For timing and effects,
compare frames from `just scenarios` with identical inputs. For pace and economy,
run the GameSimulation auto-player on both values and compare play time, gaps with
nothing affordable and leftover money. The auto-player can expose a dominant
option or a dead stretch; only the owner playing on an iPhone can say whether the
change feels better.

An impression names a symptom, not a cause. "Too slow" can be a long animation, a
late first response or a long wait for the next purchase. Find out which before
choosing the value.

## Self-check

Return the original and trial values, the field to restore, the question it
addresses and one thing the owner can check while playing. Separate measured
results from predictions, and keep an unplayed change provisional.
