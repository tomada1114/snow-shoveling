---
name: integrating-system-apis
description: Connect a game to iOS - haptics, sound and interruptions, sharing, notifications, Game Center, in-app purchases, app lifecycle - behind a value or a port so that rules stay testable, with permissions, usage strings, the privacy manifest and a fallback for when the feature is refused or absent. Use when App/ calls a system framework, when adding a permission prompt or an Info.plist key, when sound or haptics misbehave, or when a device feature needs testing.
---

# Keep the device at the edge

GameCore decides, `App/` performs. A framework imported into the rules makes them
untestable on the Mac and lets a refused permission change the score.

## Choose the shape

| The game needs | Shape |
| --- | --- |
| To cause something and never hear back (a tap, a chime) | A value such as `FeedbackCue`, returned by GameCore and played in `App/` |
| An answer, stored data, or a result that arrives later | A small protocol in GameCore, implemented in `App/`, with one in-memory fake |

- Name the port after what the game wants (`SaveStoring`), not after the framework.
  Only the game's own values cross it, never a framework type or error.
- Do not write a protocol for something that has one implementation and needs no
  answer. A value is simpler and shows up in every replay.
- The adapter translates and nothing else. An `if` about game state inside it
  belongs in GameCore.

## The feature may be missing

Every call can be refused, interrupted or unsupported. Decide for each what the
player sees, and make play continue. Nothing is learned through sound or vibration
alone, because either may be off.

## Haptics and sound

- Keep generators alive and call `prepare()` ahead of the moment. Calling it
  immediately before firing does not help, and the prepared state lasts seconds.
  ([Apple](https://developer.apple.com/documentation/uikit/uifeedbackgenerator/prepare()),
  checked 2026-12-23)
- Limit how often a cue may fire during a continuous drag. Which event deserves
  which strength is [designing-game-feedback](../designing-game-feedback/SKILL.md).
- For effects over someone's own music, use the `.ambient` category: it mixes with
  other audio and obeys the silent switch.
  ([Apple](https://developer.apple.com/documentation/avfaudio/avaudiosession/category-swift.struct/ambient),
  checked 2026-12-23)
- A call, an alarm or unplugged headphones stops the engine. Restart it at the next
  sound, and skip a sound that cannot play instead of failing.
- Cap the number of voices, and load sounds before play.

## Leaving and returning

Save when the scene phase leaves active, because the system may end the app
without another call. On return, time that passed outside does not flow into
`advance(by:)` unless the rules define what absence is worth, and then it is one
capped amount computed in GameCore from a time `App/` passes in.

## Permissions

- Ask at the moment the player chooses the feature, never at launch. After a
  refusal, keep the feature's place and point to Settings; do not ask again.
- Model the answer as an enum with a case for "not asked yet".
- Add the usage string in `project.yml`, in the commit that adds the call. A
  missing string ends the app when the call runs, and nothing earlier notices.
- Prefer a system surface that needs no permission: the share sheet and the photo
  picker run outside the app.

## Privacy manifest

`UserDefaults`, file timestamps, free disk space and time since boot are among the
"required reason" APIs. An app using one without declaring the reason in
`PrivacyInfo.xcprivacy` is not accepted by App Store Connect.
([Apple](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api),
checked 2026-12-23) Add the entry with the first use, and choose the reason from
Apple's list instead of copying one from another app.

## Purchases, Game Center, notifications

These need the owner before any code: accounts, agreements, prices and store
records are theirs. For purchases, what the player owns comes from the store's
current entitlements, not from the save file, and there is a visible way to
restore. Never sell something the game can take away through a lost save. Read the
current documentation before writing the call; these interfaces change yearly.

## Where to test

| Part | Test |
| --- | --- |
| When a cue fires, what a refusal does | GameCore tests with the fake |
| A port's promises | One set of cases run against the fake and, where it runs on the Mac, the real one |
| A prompt, its refusal, a link, a pushed notification | Simulator, with `xcrun simctl privacy`, `openurl` and `push` |
| Vibration, silent switch, headphones, a real call | The owner's device |

## Self-check

Refuse, interrupt and switch off the feature, and confirm that play goes on.
Confirm that GameCore imports nothing new and `just build` passes. Report what was
exercised in Simulator and what the owner still has to feel or hear.
