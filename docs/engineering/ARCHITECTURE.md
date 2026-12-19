# Architecture

## Principle

Beats are placed on the **audio clock**, never by timers. The UI only displays beats.

## Packages

| Target | Role | Builds on |
|---|---|---|
| `MetronomeCore` | `BeatScheduler`, `PolyrhythmScheduler`, `TapTempo`, `MetronomeSettings`, practice tools. Pure Swift. | macOS, iOS, Linux |
| `MetronomeAudio` | `MetronomeAudioEngine`: `AVAudioEngine`, lookahead scheduling, synthesized click sounds, volume | macOS, iOS |
| App (`ios/MetronomeApp`) | SwiftUI screens, view model, persistence | iOS 17+ |

## How a click happens

1. A timer on a private queue wakes every 25 ms.
2. It asks `BeatScheduler.ticks(before:)` for every click due in the next 200 ms. Positions are sample frames: `anchor + round(k * samplesPerTick)`, so there is no cumulative drift.
3. Each audible tick becomes a buffer scheduled at an exact `AVAudioTime`. The hardware plays it at that sample.
4. The same tick is sent to the UI with "seconds until audible", so beat lights flash when the click sounds, not 200 ms early.

## Change timing

| Change | Takes effect |
|---|---|
| Tempo | next click |
| Time signature, clicks per beat | next beat |
| Practice settings (count-in, speed trainer, silent bars) | next bar |
| Accents, sound, volume | immediately |

## Settings and persistence

`MetronomeSettings` is `Codable`, always clamped to valid values, and tolerant of older or corrupt saves. Stored in `UserDefaults` under `settings.v1`.

## Build and test

```
cd ios/MetronomeEngine && swift test          # Linux or macOS
brew install xcodegen
cd ios/MetronomeApp && xcodegen && open Metronome.xcodeproj
```

CI (`.github/workflows`) runs the engine tests on Linux and macOS and builds the app for the iOS Simulator on macOS.
