# Metronome: Build Plan

Goal: the ultimate metronome for iOS and Android. **iOS ships first**, Android follows.

## 1. Guiding principle

A metronome lives or dies on timing accuracy. A UI thread cannot keep time; the audio engine must. Every architectural decision follows from this:

- Beats are scheduled on the **audio clock**, never with `Timer` or `DispatchQueue`.
- The UI only *displays* beats; it never triggers them.
- The audio engine sits behind a clean interface so it can be tested alone and ported to Android later.

## 1b. Product principles (from `docs/product/RESEARCH.md`)

The main job is **pick a tempo, press start**. That gets the hero treatment: giant start button, big BPM, tap tempo nearby. Advanced features (time signature, subdivisions, later speed trainer, silent bars, polyrhythm) exist but live one tap away under "More". No ads, no accounts, settings persist between sessions.

## 2. Platform strategy

| Phase | Platform | Stack |
|---|---|---|
| 1 | iOS | Swift, SwiftUI, AVAudioEngine |
| 2 | Android | Kotlin, Jetpack Compose, Oboe (C++) |
| Optional | Both | Shared Rust/C++ timing core, once iOS is proven |

Why iOS first: more predictable audio latency across devices, and the previous repo was iOS. Android latency varies a lot by device, so it benefits from a proven design first.

Note: development happens in a Linux cloud container, which cannot compile Swift for iOS or run Xcode. Plan for pure-logic code to be tested on Linux where possible (Swift package, no UIKit), and for builds and device testing to happen on a Mac.

## 3. Audio architecture (iOS)

- `AVAudioEngine` with pre-rendered click buffers (`AVAudioPCMBuffer`).
- Lookahead scheduler: queue beats a short time ahead using `AVAudioTime` and sample-accurate positions. Compute beat positions from a running sample counter to avoid cumulative drift.
- Audio session: `.playback` category, background audio mode, handle interruptions (calls, Siri), route changes (headphones, Bluetooth), and Bluetooth latency compensation.
- Engine API (draft): `start()`, `stop()`, `setTempo(_:)`, `setTimeSignature(_:)`, `setSubdivision(_:)`, `setSound(_:)`, and a beat event stream for the UI.
- Tempo changes mid-play must take effect on the next beat boundary without glitches.

## 4. Feature tiers

1. **MVP**: BPM 20-300, tap tempo, time signatures, accent on beat 1, start/stop, visual beat indicator, 2-3 click sounds, background playback.
2. **Differentiators**: subdivisions (8ths, triplets, 16ths), polyrhythms, tempo ramps / speed trainer, silent-bar practice mode, haptic and flash beats, Bluetooth latency compensation.
3. **Practice tools**: setlists and presets, practice log, count-in, pendulum visual, Apple Watch companion.
4. **Polish**: widgets, lock-screen controls, Siri/Shortcuts, VoiceOver, Dynamic Type, localization.

## 5. Roadmap

| # | Step | Output |
|---|---|---|
| 1 | Product definition | Target user, differentiator, monetization decision |
| 2 | Design | Wireframes, design system, app icon (one-handed use, large tap targets) |
| 3 | Project setup | Repo layout, Swift package for engine, CI, lint, test strategy |
| 4 | Audio engine | Scheduler with unit tests, drift and jitter measurement |
| 5 | Core UI | MVP features on the engine |
| 6 | Advanced features | Tiers 2 and 3 |
| 7 | Hardening | Interruptions, battery, accessibility, real-device testing |
| 8 | Launch | Privacy policy, store listing, TestFlight beta, App Store submission |
| 9 | Android | Port using Oboe, same feature set |

## 6. Proposed repo layout

```
Metronome/
  docs/                  plans, decisions, design notes
  ios/
    MetronomeEngine/     Swift package: scheduler, tempo math (testable without UIKit)
    MetronomeApp/        SwiftUI app target
  android/               later
```

## 7. Testing strategy

- Unit tests for tempo math, tap-tempo averaging, time-signature and subdivision patterns.
- Engine tests that render offline and assert beat sample positions (no drift over thousands of beats).
- Manual device checks: lock screen, interruptions, Bluetooth, low battery.
- UI tests for core flows.

## 8. Open decisions

- [x] Target user and differentiator: beginner-friendly, best-of-breed features, one dominant action (see `docs/product/RESEARCH.md`)
- [x] Monetization: none at launch (no ads, no accounts). Revisit after traction, without breaking the free core.
- [ ] Minimum iOS version (suggest iOS 17)
- [ ] App name and bundle ID
- [ ] Apple Developer account for TestFlight and release
- [ ] Mac and Xcode access for builds

## 9. Next step

Resolve the open decisions in section 8, then start **Step 2 (Design)** and **Step 3 (Project setup)**.
