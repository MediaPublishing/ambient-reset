# Ambient Reset

> Notice the pause. Keep your place.

Ambient Reset is a native macOS menu-bar app that turns breathing, distance-focus and movement reminders into soft peripheral light instead of blocking interruptions.

[Download Ambient Reset 0.2.0 for Mac](https://ambient-reset.pages.dev/downloads/Ambient-Reset-0.2.0.zip) · [Installation](https://ambient-reset.pages.dev/#install) · [GitHub release](https://github.com/MediaPublishing/ambient-reset/releases/tag/v0.2.0)

## Install

The universal ZIP runs on Apple silicon and Intel Macs with macOS 14 or later. The app is Developer ID signed and notarized by Apple.

1. Open the ZIP in Finder. If updating, quit the running copy first.
2. Drag **Ambient Reset** into **Applications**, then open it there.
3. Look in the menu bar for a small glow. A first launch shows a 33-second breathing preview after 15 seconds. Click the glow to skip it or open Settings. There is no Dock icon.

The default is **2 minutes every 2 active hours**. In **Settings → Rhythm**, choose 1, 2, 3 or 5 minutes and a reminder interval of 30 minutes or 1, 2, 3 or 4 hours. Changing the interval starts a fresh countdown. Session length applies to the next automatic or manual start. Turning reminders off still allows manual starts. In **Sound**, play one sample without enabling audio.

ZIP SHA-256 for v0.2.0

```text
6b83bdc11e1544b37213c9372cd449d2e396a9c19a0e926e9a76f9e0e6ec3b17
```

## See it in use

| Guided reset | Light and timing settings |
| --- | --- |
| ![An active breathing cue with a soft Arctic glow](site/assets/screenshots/ambient-reset-breathing.png) | ![Breathing duration, schedule and five glow colors](site/assets/screenshots/ambient-reset-settings.png) |

## The product idea

Conventional break reminders make a poor trade-off:

- Blocking overlays are visible, but interrupt the work they are supposed to support.
- Tiny menu-bar timers preserve flow, but are easy to miss when attention is elsewhere.
- Ambient Reset uses a click-through glow at the edges of every display as the middle ground.

The glow carries no instructions and never covers the center of the screen. The menu-bar app provides the exact phase, remaining time, skip control and settings when the user wants them.

## What works today

- Starting any reset or turning off breathing skips the automatic preview. Replays leave the schedule and count unchanged.
- Completing or skipping a regular breathing session starts a new active-time interval. Reminders can repeat on the same day.
- Twenty-second distance-focus cue after 30 active minutes.
- Two-minute walking cue after 60 active minutes.
- Active-time scheduling, natural-pause recognition and bounded busy deferral.
- Compatible cues can be grouped instead of stacking.
- Optional locally generated non-verbal audio, off by default.
- Five coordinated light palettes: Arctic, Pearl, Sage, Dawn and Dusk.
- Three glow intensities and Reduced Motion support.
- Click-through, nonactivating corner glow across attached displays.
- Local preferences and completion count, with no account or cloud.
- No blocking overlays, notifications, screen capture, camera or microphone access.

## Why each element exists

| Element | Benefit |
| --- | --- |
| Peripheral corner glow | Can be noticed outside the center of the gaze without obscuring work. |
| Menu-bar guidance | Gives specific instructions only when the user chooses to look. |
| Active-time scheduling | Avoids treating time away from the Mac as uninterrupted screen work. |
| Natural-pause recognition | Reduces redundant reminders after the user has already stepped away. |
| Busy deferral | Recent typing or dragging can delay a reminder by up to ten minutes. The app does not detect meetings. |
| Local-only data | Keeps the utility useful without accounts, analytics or behavioral profiles. |
| Adjustable atmosphere | Lets the visual signal fit the desktop instead of feeling like an alert. |

## Evidence boundary

Ambient Reset is a habit-support utility, not a medical device. Its defaults are informed by research without presenting preliminary or limited findings as medical certainty:

- [Daily five-minute exhale-focused breathwork](https://pubmed.ncbi.nlm.nih.gov/36630953/) showed promising mood and respiratory-rate outcomes in a one-month randomized study. That trial did not test the app’s two-minute routine or its reminder intervals.
- [20-20-20 distance-focus reminders](https://pubmed.ncbi.nlm.nih.gov/35963776/) reduced subjective digital-eye-strain symptoms in a small study, without clear objective ocular-surface improvements.
- [Interrupting prolonged sitting](https://pubmed.ncbi.nlm.nih.gov/35147898/) benefited some post-meal markers in a systematic review, with light walking generally outperforming standing.

The complete claims policy is documented in [docs/EVIDENCE.md](docs/EVIDENCE.md).

## Privacy model

All preferences and completion counters stay in `UserDefaults`. Ambient Reset reads only the elapsed time since recent keyboard and mouse events to estimate active work. It never records the events themselves and does not inspect key contents, apps, documents, URLs or screen pixels.

## Requirements

- macOS 14 or newer.
- Swift 6.2 or later for local builds.
- Full Xcode is not required for this SwiftPM build, but is recommended before App Store packaging.

## Build and run

```bash
./scripts/build-app.sh
open "dist/Ambient Reset.app"
```

Replay the first-run cue during development:

```bash
open -n "dist/Ambient Reset.app" --args --reset-onboarding --demo-now
```

## Verification

```bash
swift run AmbientResetCoreChecks
swift build -c release
./scripts/check-ambient-safety.sh
./scripts/check-screen-glow.sh
./scripts/check-screen-glow-runtime.sh
./scripts/smoke-app.sh
```

Run `swift test` for the app lifecycle checks with Swift Testing. If standalone Command Line Tools fail to resolve TestingMacros, use the bundled plugin path.

```bash
swift test --disable-index-store -Xswiftc -plugin-path -Xswiftc "$(xcode-select -p)/usr/lib/swift/host/plugins/testing"
```

`AmbientResetCoreChecks` covers scheduler contracts. The smoke test checks the running menu item and Skip. Demo launches, smoke tests and glow checks use separate preferences so they cannot reset normal onboarding.

## Landing page

The static Cloudflare Pages site lives in [`site/`](site/). Before preview or deployment, place the verified release ZIP in `site/downloads/`. Binary assets are distributed via GitHub Releases and Cloudflare Pages, outside the source tree.

```bash
mkdir -p site/downloads
gh release download v0.2.0 --pattern 'Ambient-Reset-0.2.0.zip' --dir site/downloads
shasum -a 256 site/downloads/Ambient-Reset-0.2.0.zip
npx wrangler pages dev site
```

The visual system is documented in [DESIGN.md](DESIGN.md).
