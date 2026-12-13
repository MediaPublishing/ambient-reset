---
name: Ambient Reset
description: A quiet native instrument made from ambient light.
register: product
colors:
  arctic: "#33C7E0"
  pearl: "#99B8BF"
  sage: "#4FAE91"
  dawn: "#E87852"
  dusk: "#6E7ADC"
  luminous-surface: "#F5FBFB"
  dynamic-ink: "#1F2B30"
typography:
  title:
    fontFamily: "SF Pro Rounded, SF Pro, system-ui"
    fontSize: "24px"
    fontWeight: 500
    lineHeight: 1.2
  body:
    fontFamily: "SF Pro, system-ui"
    fontSize: "11px"
    fontWeight: 400
    lineHeight: 1.35
  label:
    fontFamily: "SF Pro, system-ui"
    fontSize: "9px"
    fontWeight: 600
    lineHeight: 1.2
---

# Design System: Ambient Reset

## 1. North Star

**Creative North Star: Luminous Air**

Ambient Reset should feel like the light around the user's work briefly changed, not like another application demanded attention. The center of every display stays untouched. A cue first arrives as soft peripheral light. Opening the menu condenses the same light into a compact, readable macOS surface.

**Physical scene:** A person is writing, reading, presenting or coding and may not be looking at the menu bar. The room can be bright or dim. The cue must register in peripheral vision without obscuring work, stealing focus or creating alarm.

### Structural fingerprint

- One continuous popover surface, never cards inside cards.
- A large, diffuse light field carries the active state.
- Typography floats directly in the light field.
- Three text-only mode commands sit at the bottom.
- Settings are a single scrolling plane with native controls.
- Screen presence is created by broad corner blooms and edge mist, never a visible frame.

### Approved reference ledger

| Reference | Layer | Keep | Reject | Fit |
|---|---|---|---|---|
| Luminous Air mock, approved 2026-08-30 | Visual language | Pale aqua atmosphere, soft menu glow, no nested containers | Oversized desktop wallpaper as product UI | Direct user approval |
| Apple popovers | Structure | Transient, compact, menu-bar anchored surface | Multi-panel preference architecture | Native shell and expected behavior |
| LookAway | State behavior | Gentle timing and easy deferral | Blocking break screens | Confirms the non-intrusive interaction model |
| Previous dark dashboard | Anti-reference | Core actions and local-only status | Graphite cards, rings, dividers, detached action bar | Directly rejected as hard and AI-generated |

## 2. Light palettes

The user chooses one of five curated atmospheres. The selected palette controls the menu field, screen glow and active menu-bar symbol together.

- **Arctic:** clear aqua and cool white. Default.
- **Pearl:** nearly neutral opal with champagne highlights.
- **Sage:** muted botanical green.
- **Dawn:** restrained coral and warm cream.
- **Dusk:** soft indigo and smoky lavender.

Palettes are not themes. Layout, typography and contrast do not change. There is no unrestricted color picker because arbitrary colors would weaken consistency and may reduce legibility.

Color never carries meaning alone. Active states also use labels, weight and cue text.

## 3. Surface and depth

The popover uses one purposeful ultra-thin native material layer because translucency connects it to the desktop and to the approved reference. This exception is limited to the root surface.

- No nested glass surfaces.
- No visible panel border.
- No internal cards, dividers or progress rings.
- No hard elevation edges.
- Depth comes from broad, low-opacity radial light and background blur.

## 4. Typography

- Product name: 13px semibold SF Pro Rounded.
- Cue title: 24px medium SF Pro Rounded.
- Time: 13px medium with monospaced digits.
- Modes and controls: 9–11px SF Pro.
- All active instructions remain on one line at 350px width.

The cue title is the primary object. Supporting metadata stays quiet. Uppercase tracking is reserved for settings section labels.

## 5. Motion

Motion exists only to communicate breathing phase, arrival and dismissal.

- Inhale: the diffuse field expands over the phase duration.
- Top-up: a smaller additional expansion.
- Exhale: the field contracts and loses intensity.
- Pause: the field rests at low opacity.
- Appearance changes cross-fade in 550–700ms.
- Reduced Motion keeps phase states static and only changes opacity.

No bounce, elastic easing, looping idle spectacle or animated layout properties.

## 6. Components

### Header

Product name, today's completions and one plain settings symbol. No logo lockup, gear container or header divider.

### Active moment

One irregular, blurred light field behind the phase title and remaining time. Skip is always visible as quiet text. There is no ring, gauge, icon or progress bar.

### Idle moment

The same field at lower intensity with the next cue summary and a small pause control.

### Modes

Breathe, Focus and Move are text-only commands. The active mode changes weight and color. There are no icons, boxes, pills or separators.

### Palette selector

Five luminous swatches with labels. Selection uses a checkmark and stronger label weight, not color alone.

### Settings

Native toggles and compact text controls on one scrolling plane. Related rows use space instead of separator lines.

### Screen presence

One transparent, nonactivating and click-through panel per display. Four large irregular corner blooms plus broad edge mist create peripheral awareness. The center remains clear. There is no rectangular stroke or bright frame.

## 7. Accessibility and safety

- Respect Reduced Motion.
- VoiceOver reads cue title, duration and every control.
- All exercises remain skippable.
- Screen panels never accept input or become key.
- Palette choice does not change text contrast.
- Breathing guidance prioritizes comfort and stopping on dizziness or discomfort.

## 8. Absolute rejects

- Dark dashboard cards, nested surfaces and detached tiles.
- Visible rings, rulers, gauges, progress strokes or edge frames.
- Neon, gamer RGB and generic purple wellness gradients.
- Center-screen overlays, dimming, blockers and notifications.
- Fake health metrics, streak pressure and gamification.
- Decorative material stacks, gradient text and ornamental motion.
