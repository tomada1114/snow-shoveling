---
name: checking-ios-builds
description: Build Unread Zero for iOS, check it in Simulator and prepare it for the owner's iPhone. Use when GameRendering or the App changes, when a change touches safe areas, SwiftUI overlays, tap targets or suspend and resume, or when handing a build to the owner.
---

# Check Unread Zero on iOS

`just build` regenerates `UnreadZero.xcodeproj` with xcodegen and builds for
the iOS Simulator without signing. The project is generated and untracked;
edit `project.yml` instead. Run `just build` after changing GameRendering or
`App/`, because a passing `swift build` on the Mac does not prove the iOS
build: `SKColor` is `NSColor` on macOS and `UIColor` on iOS, and other
platform types differ the same way.

## Use Simulator for iOS-only behavior

Open Simulator only when a change affects safe areas, SwiftUI drawn over the
scene, tap hit areas, or suspend and resume. The Mac preview images include
none of these. For suspend and resume, send the app to the background, return
and confirm it continues from the saved state.

To reach the perk choice, the empty inbox and the second inbox in a minute,
launch a debug build with `-quickInbox YES`: inbox 1 shrinks to 20 mails worth
20 KB each, and the game saves to its own `quick-save.json`. Pacing and prices
seen this way mean nothing. Panels open slowly on a busy Mac, so wait for the
screen to settle before the next tap or before calling it a hang.

Boot a single simulator, because the owner is working on the same Mac.
Drive builds and Simulator from the command line and leave the Xcode window
closed. Run `open -b com.apple.dt.Xcode` on its own only when the owner asks
to see it.

## Hand off to the iPhone

Signing and transfer to a physical iPhone have no prepared procedure yet.
Ask the owner before signing, choosing a team or installing on a device.
Leave touch feel, haptics, frame rate and heat to the owner.

## Self-check

Report the environment for each claim: Mac tests and scenarios, Simulator
interaction, or launch on a device. Name the actions tried and what was seen.
A successful build or launch alone leaves gameplay unverified.
