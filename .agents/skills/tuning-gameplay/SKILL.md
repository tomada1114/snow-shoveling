---
name: tuning-gameplay
description: Turn the owner's playtest impressions of feel, pacing or prices into one small, reversible comparison. Use when the game works but a swipe feels off, an inbox drags, an upgrade is never or always bought, or an open question from playtesting needs an answer.
---

# Tune one thing at a time

Locate the moment the owner described and link it to the numbered item in
[open questions](../../../docs/product/open-questions.md) it would answer,
for example item 2 when the trace gesture crowds out the others, or item 4
when late purchases feel far apart. A rule that misfired is a bug: reproduce
it with [testing-gameplay](../testing-gameplay/SKILL.md) before tuning around it.

Change one value and predict the observable difference first, such as "with
a shorter `batchHoldBeforeExit` the owner can still tell which rows were
selected". Every value lives in
[Tuning.swift](../../../Packages/UnreadZeroKit/Sources/GameCore/Tuning/Tuning.swift);
update the matching table in the [game design](../../../docs/product/game-design.md)
in the same change, because the two must never disagree.

## Compare under matched conditions

Hold the seed, screen size and input sequence fixed. For timing and effects,
compare frames from `just scenarios` with identical inputs. For pace and
economy, run the GameSimulation auto-player on both values and compare play
time, gaps with nothing affordable and leftover free space. The auto-player
can expose a dominant option or a dead stretch; only the owner playing on an
iPhone can say whether the change feels better.

## Self-check

Return the original and trial values, the field to restore, the open
question it addresses and one thing the owner can check while playing.
Separate measured results from predictions, and keep an unplayed change provisional.
