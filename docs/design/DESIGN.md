# Design direction

**Soft matte 3D, in dark and light.** Controls look like real, soft-touch hardware: a matte knob in a recessed well, round rubber-feel buttons, a thin oversized tempo number, a dotted scale that lights up in orange. Orange (`#ff6a1a`) is the only accent. The app follows the phone's appearance setting.

Live interactive prototypes (private link): https://claude.ai/artifact/JDq1NeyL4NhpHgcassi63W
Source files for every prototype screen are in [`prototypes/`](prototypes/) (`*.dc.html`; they are designed to be opened in the design canvas, not a browser).

## Approved

- Round 2 main screens: `MainDark.dc.html`, `MainLight.dc.html`
- Layout: header (More, wordmark, time signature), beat dots, thin BPM number with -/+ buttons, large knob with the Start/Stop button as its centre, TAP TEMPO pill.

## Motion and haptics

Small and steady. Every animation is under 0.25 s, moves only position, size or brightness, never runs while idle, never touches the audio thread, and switches off with Reduce Motion (and with one flag, `AppFlags.animationsEnabled`).

| Where | Effect |
|---|---|
| Launch | Dot ring sweeps up from zero to the current tempo, once |
| BPM number | Digits roll when the value changes |
| Knob (non-touch tempo changes) | Short spring settle; dots sweep |
| Start button (playing) | Swells and glows on each beat, a little more on the accent |
| Start / Stop | Medium haptic on start, light on stop |
| "Feel the beat" (off by default) | Haptic tap on every audible beat |

No UI sound effects: they would compete with the click.

## Presets (approved approach)

Presets add nothing to the main screen until the first one is saved. Saving lives at the top of More ("Save current settings as preset", name pre-filled). Once a preset exists, the quiet METRONOME wordmark in the top bar becomes a small chip with the active preset's name; tapping it opens a short list where one tap loads a preset. Each row has a "..." menu (Rename, Update with current settings, Delete). Prototypes: `PresetsDark.dc.html`, `PresetsLight.dc.html`.

## Superseded

Round 1 (shiny chrome hardware, amber LCD): `Main.dc.html`, `More.dc.html`, `Components.dc.html`. Kept for comparison only.

## Palette

| Role | Dark | Light |
|---|---|---|
| Background | `#27282c` to `#101113` gradient | `#f3f2f0` to `#e8e7e4` |
| Text | `#f2f3f5` | `#262629` |
| Muted text | `#9a9ea6` | `#6c6b67` |
| Accent | `#ff6a1a` | `#ff6a1a` |
| Unlit dots | `#4a4c52` | `#c3c1bb` |

## Rules

1. One hero object: the knob. The Start button is its centre; dragging the ring changes tempo; a drag that starts on the centre never toggles playback.
2. Advanced features add at most a small status indicator to the main screen, never controls.
3. Text contrast at least 4.5:1, touch targets at least 44 pt, VoiceOver labels on every control, the knob supports the "adjustable" gesture, Reduce Motion respected.
4. No ads, popups or upsells anywhere.

## Reference screenshots

[`references/`](references/): MetroPulse (light matte knob, thin number, tiny beat dots, orange accent) and DevDock (dark matte knob in a recessed well, dotted scale). Taken from Dribbble by the project owner as inspiration only; do not copy them.
