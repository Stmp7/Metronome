// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MetronomeEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MetronomeCore", targets: ["MetronomeCore"]),
        .library(name: "MetronomeAudio", targets: ["MetronomeAudio"]),
    ],
    targets: [
        // Pure Swift: tempo math, beat scheduling, tap tempo. No Apple frameworks,
        // so it builds and tests on Linux as well as macOS.
        .target(name: "MetronomeCore"),
        // AVAudioEngine playback. Compiles to nothing where AVFoundation is absent.
        .target(name: "MetronomeAudio", dependencies: ["MetronomeCore"]),
        .testTarget(name: "MetronomeCoreTests", dependencies: ["MetronomeCore"]),
    ]
)
