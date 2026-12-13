# Architecture

## Runtime shape

Ambient Reset is a menu-bar-first AppKit/SwiftUI application. `NSApplication` is bootstrapped by `AmbientResetMain`; `AppDelegate` owns one variable-length `NSStatusItem`, one `NSPopover` and a `ScreenGlowController`. The popover hosts the SwiftUI dashboard. `LSUIElement=true` and the accessory activation policy prevent a Dock icon.

The code is split into a platform-independent core and a macOS app target:

- `AmbientResetCore`: cue definitions, phase timing and active-time scheduling.
- `AmbientResetApp`: menu-bar rendering, local preferences, event-age sampling and optional audio.
- `AmbientResetCoreChecks`: executable contract suite without external dependencies.

## Data flow

1. `WorkContextMonitor` reads only seconds since the last keyboard/mouse event.
2. `AppModel` converts elapsed active time into a `WorkContext` and advances `CueScheduler`.
3. `CueScheduler` returns at most one `CueDefinition`, grouping eye and movement when compatible.
4. `AppModel` walks the cue phases and updates the native menu-bar label.
5. `ScreenGlowController` mirrors cue and phase state into transparent, nonactivating, click-through panels on all displays.
6. SwiftUI views observe the same model for the user-initiated popover. `SettingsView` replaces the dashboard inside that popover and returns inline without opening a second window or scene.

## Privacy and permissions

The MVP uses no Accessibility, Screen Recording, Calendar, Camera, Microphone or Notification permission. The glow panels never read screen pixels or input and ignore all mouse events. No network framework or analytics SDK is linked. Settings and small aggregate counters are stored locally in `UserDefaults`.

## Deliberate limitations

- Active intervals reset on restart. Session length and frequency persist. Breathing defaults to 120 seconds every 7,200 active seconds. The 33-second preview never advances the completion count or consumes an interval.
- Meeting and video detection are not attempted without a reliable public API and explicit opt-in.
- Screen-corner guidance is visual only: no text, buttons or center-screen dimming.
- Development builds use an ad hoc signature. Public builds use `UNIVERSAL=1 ./scripts/build-app.sh`, Developer ID signing with hardened runtime, Apple notarization and a stapled ticket before ZIP packaging.
