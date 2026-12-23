---
name: profiling-performance
description: Find and fix dropped frames, slow launch, growing memory, heat and battery drain in a SpriteKit game - what to count on the Mac, what only a device can measure, reading Instruments, and the usual causes. Use when the game stutters, warms the phone, grows in memory or starts slowly, before adding many nodes, particles or effects, or when asked whether it is fast enough.
---

# Measure, then change one thing

A guess about what is slow is usually wrong, and a fix without a number before and
after proves nothing. If nobody has seen a problem and no count is growing, leave
the code simple.

## The budget

At 60 frames per second one frame has 16.7 ms for rules, scene updates and
drawing together; at 120 it has 8.3 ms. The worst frame matters more than the
average: one 50 ms frame during a drag is what the player feels.

## What can be measured where

| Question | Where |
| --- | --- |
| Does work grow with the length of the game, the number of items, the size of a number? | Mac: a test or a scenario that counts |
| How many nodes exist, and do they return to the starting count after an effect? | Mac: a [scenario](../verifying-rendering/SKILL.md) |
| How long do the rules take over a whole game? | Mac, release build: `AutoPlayer` over a full run |
| Which function is hot? | Instruments on a device; on the Mac only as a hint |
| Frame rate, heat, battery, touch delay | The owner's device, never Simulator |

Simulator and the preview tool draw with the Mac's processor. Their frame times
say nothing about an iPhone. Do not report them as if they did.

## Count first, on the Mac

Counts repeat exactly, so they can be asserted. Prefer them to times.

- Node count at rest, at the busiest moment, and after everything settles. A count
  that ends higher than it began is a leak.
- Nodes created per action. Repeating the same drag a hundred times must not
  create a hundred times the nodes.
- Encoded save size early and late in the game.

## Measure on the device

Ask the owner before signing or installing. Use a release build, because a debug
build is slow in different places. Name the one scene to play and for how long.

- `SKView`'s `showsFPS`, `showsNodeCount` and `showsDrawCount` give a first
  reading. Keep them out of the shipped build.
- Instruments templates that fit: Game Performance, Time Profiler, Animation
  Hitches, Allocations, App Launch. `xcrun xctrace list templates` lists what this
  Xcode has.
- Mark a suspect stretch with `OSSignposter` so it appears by name in the trace.
  Remove the marker afterwards unless it earns its place.

## Usual causes, in the order to check

1. **Nodes built during play.** Build once and reuse from a pool; reset every
   property a previous use changed.
2. **Text and shapes rebuilt every frame.** Assign a label's text only when the
   shown string changes. A complex `SKShapeNode` that never changes shape is
   cheaper as a texture made once.
3. **Many draw passes.** Group small images in an atlas. `SKEffectNode`, masks and
   blend modes each add a pass; use one for a moment, not for the background.
4. **Drawing what cannot be seen.** Keep nodes only for what is on screen plus a
   margin, whatever the size of the world.
5. **State observed too widely.** A SwiftUI view that reads state changing every
   frame is redrawn every frame. Read it where play is paused, or pass the one
   value needed.
6. **Work on the main thread during play.** Saving, decoding and loading happen at
   a pause, or off the main actor with values handed over.
7. **Loading at first use.** Load sounds and textures before the moment they are
   needed; the first explosion is a common hitch.

`ignoresSiblingOrder = true` lets SpriteKit reorder drawing, but nodes sharing a
`zPosition` are then drawn in arbitrary order. Give overlapping nodes distinct
values first and look at every scenario image afterwards.
([Apple](https://developer.apple.com/documentation/spritekit/skview/ignoressiblingorder),
checked 2026-12-23)

An idle game should be idle. Pause the scene when a panel covers it, and lower
`preferredFramesPerSecond` on a screen where nothing moves if heat is the
complaint.

## Fix one thing

Change one cause, measure the same scene the same way, keep the change only if the
number moved. Never let an optimization change a rule or the order of random
draws: the same seed and commands must still end in the same state.

## Self-check

Report the scene, the device or Mac, the build configuration, and the number before
and after. Keep a count that would catch the return of the problem as a test or
scenario. Say plainly which part waits for the owner's device.
