# Reward design for the snow-shoveling game

How to decide which moments get a response, how large, and which reward
mechanics fit this game. The sizes here are a starting draft; the owner
settles them by playing.

## What the game promises

Every touch makes progress, the remaining weight never rises, and the game
ends in two to three hours. There is no failure, no timer and nothing to
lose. A reward here acknowledges what the thumb just did; it is never a
payment that becomes the reason to keep going, and never pressure.

## Size a response by how rare the event is now

A response the player can fully predict stops carrying news, so the same
effect on every event fades. Reserve larger responses for rarer events.

| Tier | Events in this game | Response |
| --- | --- | --- |
| 1 | Snow cut under the thumb; an ordinary throw | Within 200 ms: the snow leaves, a short sound, a light haptic. Never delays the next touch |
| 2 | A throw with a bonus, a find under the snow, a purchase | A richer sound (an extra note, a higher pitch), stronger motion, the money gained shown as a number |
| 3 | A place cleared, a new tool | A moment the screen gives way to, a second or two, skippable by touch |
| 4 | A district finished (five times) and the last throw that brings spring | The largest moments of the game; the uncovered ground is the reward, so hold on it |

Rules that keep the tiers meaningful:

- **Rarity is measured at the current stage.** A one-ton throw is rare in
  district 1 and constant in district 4. As tools grow, move an event down a tier
  instead of letting tier 2 fire every second.
- **Aggregate at high rates.** While the thumb keeps cutting snow, one sound and one
  haptic per gesture or per short window, with pitch or density standing for
  the amount. One sound per cut becomes noise and hides the next tier.
- **Escalate within a gesture, not over the session.** A drag that keeps
  going may rise in pitch; the thousandth throw of the day earns nothing.
- **Sound, motion and haptic start on the same frame** as the snow's change.
  Apart by more than roughly a tenth of a second they read as two events.
- **An effect, once introduced, fires every time.** A missing expected
  response registers as something going wrong.
- **Say what was done.** "42 kg, +42 yen" is information; a
  generic "Great!" is a prize.
- **Leave room.** District 5 has to feel bigger than district 1. Spend the large
  effects late.

## Mechanics, checked against the promise

| Mechanic | Here | Why |
| --- | --- | --- |
| Hit sound and motion on the touched snow | Use; the base layer | Everything else rests on it |
| Rolling counter | Use for the remaining weight and money | Shows the size of a gain; one roll per throw (`counterRollDuration`) |
| Anticipation before a payoff | Use for the load growing on the tool | The build must stay visible without delaying input |
| Escalation within one gesture | Use for a long scoop | Gives a sense of getting better at the gesture |
| Occasional small surprise | Use sparingly: the finds under the snow | Unpredicted extras stay fresh only in small doses, and must not become the goal |
| Progress made visible | Use: the remaining weight, the ground showing through, the map | The end is always in sight and never moves back |
| Personal record | Only on the result card (play time, biggest throw) | A fact about the finished game, not a target during it |
| Day streaks, daily rewards, login bonuses | Leave out | The design rules out idle and return pressure; the game is finished once |
| Timers, lives, loss on a miss | Leave out | There is no failure in this game |
| Near-miss staging, loss-framed copy | Leave out | They pull a player on against their own judgment |
| Endless variable payout | Leave out | The game has an end state, and that is the point |

A mechanic earns a place when it gives the player competence (my thumb is
getting better), autonomy (I chose this upgrade or place) or a result worth
sharing. One that only adds volume goes.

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

No more than three flashes a second. With "揺れと光を弱める" on, replace
motion with a lasting change in position, color or number instead of dropping
the feedback. Reduced motion does not mute sound, so sound has its own
switch, and haptics theirs.
