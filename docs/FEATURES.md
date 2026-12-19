# Feature list

Evidence: store listings, comparison articles and review snippets (see `docs/RESEARCH.md`). I could not reach Reddit or full review threads, so "praised by users" below means praised in reviews and comparisons. Validate in the beta.

## Rule that overrides everything

**The main screen does one thing: pick a tempo, press Start.** Nothing below may add a control, a mode, a popup or a step to that flow.

Guardrails for every feature:
1. Off by default. A new user never has to see or understand it.
2. Lives under **More**, never on the main screen (a small indicator on the main screen is allowed only when the feature is switched on).
3. Never interrupts: no popups, ads, tips or upsells while playing.
4. Settings persist, but turning a feature off returns the app to plain metronome behavior.
5. Advanced items sit in an "Advanced" section inside More, below the everyday options.

## Tier 0: Core (main screen, already designed)

| Feature | Status |
|---|---|
| Start / stop | in code |
| Tempo 20-300 via knob, +/-, typing | in code (knob is new in design) |
| Tap tempo | in code |
| Beat lights | in code |
| Tempo name (Andante, etc.) | in code |
| Remembers last settings | in code |
| Keeps playing with screen locked; screen stays on while playing | in code |

## Tier 1: Everyday options (More sheet, top section)

| Feature | Why | Status |
|---|---|---|
| Beats per bar (time signature) | Basic need across all apps | in code |
| Clicks per beat (subdivisions) | Eighths, triplets, sixteenths; commonly cited as a practice gap | in code |
| Accent on beat 1 on/off | Common request; simple | to do |
| Click sounds (classic, wood block, hi-hat, cowbell...) | Listed in many apps; helps hearing the click in a band | to do |
| Volume | Basic | to do |

## Tier 2: Praised practice tools (More sheet, "Practice" section)

| Feature | Why | Status |
|---|---|---|
| Speed trainer: raise tempo by N BPM every N bars | The most praised training tool (Metronome Beats) | to do |
| Silent bars: click drops out for N bars | Builds internal time; praised | to do |
| Count-in (1-2 bars) before the click starts | Common for playing along | to do |
| Haptic and flash beats | Useful when headphones aren't on or the room is loud | to do |

## Tier 3: Advanced (More sheet, "Advanced" section, collapsed)

| Feature | Notes |
|---|---|
| Per-beat accent pattern (accent, normal, mute for each beat) | Praised in Metronome EX |
| Polyrhythm (3 against 4, etc.) | Pro Metronome's headline feature |
| Presets / setlists | Save tempo + signature + settings; switch between songs |
| Practice log (time practiced, tempo reached) | Optional, local only |
| Tempo ramp graph | Visual version of speed trainer |

## Tier 4: Platform extras (later)

- Apple Watch haptic companion, Bluetooth latency compensation
- Lock screen controls, widgets, Siri/Shortcuts
- Built-in tuner (guitarists often ask; separate tab, never in the way)
- Android port

## Not doing (to keep it simple and trustworthy)

Ads, accounts, popups, streaks or gamification, upsell screens, tracking.

## Suggested build order

1. Visual design approved, rebuild main + More screens in SwiftUI
2. Accent toggle, sounds, volume (Tier 1 remainder)
3. Speed trainer and silent bars (Tier 2, engine logic is testable here)
4. Count-in, haptics
5. Presets, then the rest of Tier 3
