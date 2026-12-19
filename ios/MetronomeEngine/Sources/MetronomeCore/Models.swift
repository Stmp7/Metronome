/// Tempo in beats per minute, clamped to the supported range.
public struct Tempo: Equatable, Sendable {
    public static let range: ClosedRange<Double> = 20...300
    public static let fallback = 120.0

    public let bpm: Double

    public init(_ bpm: Double) {
        guard bpm.isFinite else { self.bpm = Tempo.fallback; return }
        self.bpm = min(max(bpm, Tempo.range.lowerBound), Tempo.range.upperBound)
    }
}

/// Time signature. `bpm` counts beats of the `beatUnit` note value.
public struct TimeSignature: Equatable, Sendable {
    public let beatsPerBar: Int
    public let beatUnit: Int

    public init(beatsPerBar: Int, beatUnit: Int) {
        self.beatsPerBar = min(max(beatsPerBar, 1), 32)
        self.beatUnit = beatUnit
    }

    public static let fourFour = TimeSignature(beatsPerBar: 4, beatUnit: 4)
}

/// How many clicks per beat.
public enum Subdivision: Int, CaseIterable, Codable, Sendable {
    case quarter = 1
    case eighth = 2
    case triplet = 3
    case sixteenth = 4

    public var ticksPerBeat: Int { rawValue }
}

/// The role of a click, used to pick its sound.
public enum ClickKind: Equatable, Sendable {
    case accent        // strong beat
    case beat          // normal beat
    case subdivision   // off-beat clicks
}

/// How strong a beat is. Muted beats are silent but still light up.
public enum BeatStrength: String, Codable, CaseIterable, Sendable {
    case accent, normal, muted
}

/// Click sounds. The audio layer synthesizes each one.
public enum ClickSound: String, Codable, CaseIterable, Sendable {
    case classic, woodBlock, hiHat, cowbell
}

/// Whether a bar is the count-in or the main exercise.
public enum Phase: Equatable, Sendable {
    case countIn, playing
}

/// One scheduled click.
public struct Tick: Equatable, Sendable {
    /// Running count of ticks since the scheduler started.
    public let index: Int64
    /// Position on the audio timeline, in sample frames.
    public let samplePosition: Int64
    /// Zero-based beat within the bar.
    public let beatInBar: Int
    /// Zero-based subdivision within the beat.
    public let subdivisionIndex: Int
    public let kind: ClickKind
    /// False for muted beats and silent bars: show the beat, play nothing.
    public let audible: Bool
    public let phase: Phase
    /// Bar number: 0 is the first bar after the count-in; count-in bars are negative.
    public let bar: Int64
    /// The tempo this tick plays at (changes as the speed trainer climbs).
    public let bpm: Double
    /// 0 for the main layer, 1 for the second layer of a polyrhythm.
    public let layer: Int
}
