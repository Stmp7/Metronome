# Metronome docs

| Folder | What is in it |
|---|---|
| [`plan/`](plan/PLAN.md) | The roadmap: platform strategy, architecture principles, build steps, open decisions |
| [`product/`](product/) | [RESEARCH.md](product/RESEARCH.md) (how people use metronomes, complaints, design principles) and [FEATURES.md](product/FEATURES.md) (prioritized feature list and the core-flow rule) |
| [`design/`](design/DESIGN.md) | The approved visual direction, `references/` (inspiration screenshots) and `prototypes/` (source of the interactive design canvas) |
| [`engineering/`](engineering/ARCHITECTURE.md) | How the engine and app fit together, and how to build and run everything |
| [`testing/`](testing/TESTING.md) | What to test on a Mac and a real iPhone, step by step, with a results template |

## The one rule

The main screen is for **picking a tempo and pressing Start**. Every other feature lives under More, is off by default, and never interrupts playing. See [product/FEATURES.md](product/FEATURES.md).

## Code layout

```
ios/MetronomeEngine/   Swift package: timing engine (MetronomeCore, MetronomeAudio) + tests
ios/MetronomeApp/      SwiftUI app (generated into an Xcode project with XcodeGen)
.github/workflows/     CI: engine tests on Linux and macOS, app build on macOS
docs/                  everything else
```
