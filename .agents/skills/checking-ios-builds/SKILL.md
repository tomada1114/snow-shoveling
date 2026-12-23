---
name: checking-ios-builds
description: Build the game for iOS, check it in Simulator and prepare it for the owner's iPhone. Use when GameRendering or the App changes, when a change touches safe areas, SwiftUI overlays, tap targets or suspend and resume, or when handing a build to the owner.
---

# Check the game on iOS

`just build` regenerates the Xcode project with xcodegen and builds
for the iOS Simulator without signing. The project is generated and untracked;
edit `project.yml` instead. Run `just build` after changing GameRendering or
`App/`, because a passing `swift build` on the Mac does not prove the iOS
build: `SKColor` is `NSColor` on macOS and `UIColor` on iOS, and other
platform types differ the same way.

## Use Simulator for iOS-only behavior

Open Simulator only when a change affects safe areas, SwiftUI drawn over the
scene, tap hit areas, or suspend and resume. The Mac preview images include
none of these. For suspend and resume, send the app to the background, return
and confirm it continues from the saved state. Panels open slowly on a busy
Mac, so wait for the screen to settle before the next tap or before calling
it a hang.

Before judging anything, make sure the app on screen is this checkout's: build,
install and launch in one go, and look for the change itself. An older build that
still runs looks like a fix that did not work.

- Reach the state under test through play, a saved game made for it, or a launch
  setting that already exists. Do not add a cheat to the shipped code for it.
- Read the log while acting (`xcrun simctl spawn booted log stream`) with the app's
  subsystem as the filter; use `log show` for what already happened.
- `xcrun simctl ui booted` switches appearance, contrast and text size. Put back
  what was changed, because the owner uses the same simulators.
- Stop investigating a flaky step after the same action failed twice in the same
  way. Say what was seen instead of trying variations.

Boot a single simulator, because the owner is working on the same Mac.
Drive builds and Simulator from the command line and leave the Xcode window
closed. Run `open -b com.apple.dt.Xcode` on its own only when the owner asks
to see it.

## Hand off to the iPhone

Ask the owner before signing, choosing a team or installing on a device.
Leave touch feel, haptics, frame rate and heat to the owner. Ask once, with
everything in one list: what to do, how long it takes, what to look at, and what
each answer would change. Remove other apps' notifications and personal details
from any screenshot before it goes into a pull request.

## Self-check

Report the environment for each claim: Mac tests and scenarios, Simulator
interaction, or launch on a device. Name the actions tried and what was seen.
A successful build or launch alone leaves gameplay unverified.
