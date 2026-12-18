---
name: designing-gameplay
description: Design or review the core loop of clearing a billion unread mails, the upgrades and their prices, the first minutes and proposed rules. Use when judging what the player should spend free space on next, whether an upgrade or rule earns its place, or whether a pacing or price change keeps the game's promises.
---

# Find the spending choice

Read the [game design](../../../docs/product/game-design.md) first; its tables
hold every count, price rule and timeline, and they are starting values. State
the choice in the player's words at one reachable moment: a small upgrade
affordable now, saving for the next tool that multiplies mails per row by ten,
or unsubscribing a sender to cut new arrivals for good. Use only what the
screen shows then: remaining count, free space, new-arrival share and the
shop. Keep remaining mails and free space apart, because they move differently.
For the first minutes, name what each beat teaches through play alone,
since the game shows no instruction text.

## Check a proposal against the promises

Reject or reshape a proposal that breaks one of these, citing the rule:

- No failure, time limit or skill check. Any touch makes progress.
- The remaining count never rises. New arrivals pay free space but never add
  to it; bonuses from batches, the trash and aftershocks apply to free space only.
- Luck changes only order and speed, never whether a player can finish.
- An upgrade changes how the thumb moves or what the screen shows. Never a
  bare "+10%", a renamed copy of another upgrade or more than five levels.
  Nothing can be bought forever, because running out of things to buy is
  part of the ending.

For anything listed under "入れないと決めたもの" (idle progress, prestige
loops, ads, subject-line jokes, lookalikes of real mail apps, two-finger
gestures and the rest), decline with that table's reason rather than redesigning it.

## Price and pace

Price by seconds of the current income needed to buy it: small upgrades at
the average gap for that inbox, tools at about three times that. Among items
buyable at the same time, keep speed gained per unit spent within 0.8–1.25×
of each other; tools alone sit near 2× on purpose so saving is worth it.
Keep the required clearing speed at or below a third of what the main
gesture can reach, so the thumb can rest. For example, inbox 5 needs about
10 rows per second and the fling reaches 30–40, so it passes only at the low
end; raise row thickness before asking for faster hands.

## Self-check

Give the decisive moment, the competing purchases and one observation that
would overturn the recommendation. Mark enjoyment claims as hypotheses.
Send a playtest comparison to [tuning-gameplay](../tuning-gameplay/SKILL.md),
how a clear should look and feel to [designing-game-feedback](../designing-game-feedback/SKILL.md)
and rule changes in code to [implementing-gameplay](../implementing-gameplay/SKILL.md).
