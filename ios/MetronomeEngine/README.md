# MetronomeEngine

Swift package holding the metronome's timing engine.

| Target | Contents | Builds on |
|---|---|---|
| `MetronomeCore` | `BeatScheduler` (sample-accurate click positions), `Tempo`, `TimeSignature`, `Subdivision`, `TapTempo` | macOS, iOS, Linux |
| `MetronomeAudio` | `MetronomeAudioEngine` (AVAudioEngine playback, lookahead scheduling, synthesized clicks) | macOS, iOS |

```
swift test    # run from this directory
```

Timing rule: clicks are positioned in audio sample frames. Nothing time-critical runs on `Timer` or the UI thread.
