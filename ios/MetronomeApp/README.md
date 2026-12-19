# Metronome iOS app

Requires a Mac with Xcode 15+.

```
brew install xcodegen
cd ios/MetronomeApp
xcodegen            # creates Metronome.xcodeproj from project.yml
open Metronome.xcodeproj
```

Before running on a device: set your team under Signing & Capabilities, and replace `com.example` in `project.yml` with your bundle ID prefix.

The app code was written without access to Xcode and has never been compiled. Expect small fixes on first build.
