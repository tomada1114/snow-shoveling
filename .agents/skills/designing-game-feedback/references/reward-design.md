# Reward design

How to decide which moments get a response, how large, and which reward
mechanics fit a game. The sizes here are a starting draft; the owner settles
them by playing.

## What a reward is for

A reward acknowledges what the player just did. It is not a payment that becomes
the reason to keep going, and it is not pressure to come back. Check each idea
against what the game promises: whether it can be failed, whether it ends, and
whether it asks the player to return on a schedule.

## Size a response by how rare the event is now

A response the player can fully predict stops carrying news, so the same effect
on every event fades. Reserve larger responses for rarer events.

| Tier | Typical events | Response |
| --- | --- | --- |
| 1 | The basic action, many times a minute | Within 200 ms: the thing touched changes, a short sound, a light haptic. Never delays the next touch |
| 2 | A bonus, a find, a purchase | A richer sound (an extra note, a higher pitch), stronger motion, the gain shown as a number |
| 3 | A level cleared, a new tool or ability | A moment the screen gives way to, a second or two, skippable by touch |
| 4 | A chapter finished, the ending | The largest moments of the game. Hold on what the player accomplished |

Rules that keep the tiers meaningful:

- **Rarity is measured at the current stage.** A big hit is rare in the first
  chapter and constant in the last. As the player grows, move an event down a
  tier instead of letting tier 2 fire every second.
- **Aggregate at high rates.** During a continuous gesture, use one sound and one
  haptic per gesture or per short window, with pitch or density standing for the
  amount. One sound per unit becomes noise and hides the next tier.
- **Escalate within a gesture, not over the session.** A long combo may rise in
  pitch; the thousandth hit of the day earns nothing.
- **Sound, motion and haptic start on the same frame** as the change they
  describe. Apart by more than roughly a tenth of a second they read as two
  events.
- **An effect, once introduced, fires every time.** A missing expected response
  registers as something going wrong.
- **Say what was done.** "12 hits, +120 coins" is information; a generic "Great!"
  is a prize.
- **Leave room.** The last chapter has to feel bigger than the first. Spend the
  large effects late.

## Mechanics

| Mechanic | Use it when | Watch for |
| --- | --- | --- |
| Hit sound and motion on the touched thing | Always; the base layer | Everything else rests on it |
| Rolling counter | A gain's size matters | One roll per action, or the number never rests |
| Anticipation before a payoff | Something builds up under the finger | It must not delay input |
| Escalation within one gesture | A gesture can be done better or longer | It resets, so it is never a loss |
| Occasional small surprise | The basic action is already satisfying | In small doses; it must not become the goal |
| Progress made visible | The game has an end or a level has one | A goal that moves away breaks it |
| Personal record | A run is repeatable, or on a final result card | During a one-time game it turns play into a test |
| Timers, lives, loss on a miss | Failure is part of the promise | Never add them only to create pressure |
| Day streaks, daily rewards, login bonuses | The game is meant to be a daily habit, and the owner chose that | They punish absence. Leave them out of a game that ends |
| Near-miss staging, loss-framed copy | Leave out | They pull a player on against their own judgment |
| Endless variable payout | Leave out | The payout replaces the game |

A mechanic earns a place when it gives the player competence (I am getting
better), autonomy (I chose this) or a result worth sharing. One that only adds
volume goes.

## Why these hold

- **Prediction error** (established): dopamine neurons respond to rewards
  that were not predicted, and stop responding to ones that were (Schultz,
  Dayan & Montague 1997). The step to "tier by rarity" is design inference.
- **Wanting is not liking** (established): the pull to act again and the
  pleasure of the moment are separate systems (Berridge & Robinson 2016).
  Aim for a moment the player enjoys, not an urge to tap.
- **Uncertainty** (supported): reward signals rise with unpredictability
  (Fiorillo, Tobler & Schultz 2003). Hence surprises in small doses and no
  endless variable payout.
- **Feedback and motivation** (supported, meta-analysis): expected rewards
  for doing a task lowered later interest, while positive feedback raised it
  (Deci, Koestner & Ryan 1999). Hence acknowledgement over prizes.
- **Juice** (practice knowledge): layered sound, motion and particles on an
  action make a plain game satisfying (Jonasson & Purho 2012; Swink, *Game
  Feel*). Craft, not experiment.
- **Sound and sight fuse** within a short window, about 160 ms for simple
  pairs (Wallace & Stevenson 2014). Hence the same-frame rule.
- **Near-misses** raise the urge to continue while feeling worse than a
  clear miss (Clark et al. 2009). Hence they stay out.

When explaining a choice to the owner, keep these labels: the findings are
research, the step to a specific effect is inference.

## Reduced settings

No more than three flashes a second. With motion reduced, replace motion with a
lasting change in position, color or number instead of dropping the feedback.
Reduced motion does not mute sound, so sound has its own switch, and haptics
theirs.
