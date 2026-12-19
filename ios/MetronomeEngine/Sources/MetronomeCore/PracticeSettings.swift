/// Raise (or lower) the tempo every few bars until a limit is reached.
public struct SpeedTrainer: Codable, Equatable, Sendable {
    public private(set) var incrementBPM: Double
    public private(set) var everyBars: Int
    public private(set) var limitBPM: Double

    public init(incrementBPM: Double = 5, everyBars: Int = 4, limitBPM: Double = 160) {
        self.incrementBPM = min(max(incrementBPM.isFinite ? incrementBPM : 5, -50), 50)
        self.everyBars = min(max(everyBars, 1), 64)
        self.limitBPM = Tempo(limitBPM).bpm
    }
}

/// Play some bars, then drop the click for some bars, and repeat.
public struct SilentBars: Codable, Equatable, Sendable {
    public private(set) var playBars: Int
    public private(set) var silentBars: Int

    public init(playBars: Int = 3, silentBars: Int = 1) {
        self.playBars = min(max(playBars, 1), 64)
        self.silentBars = min(max(silentBars, 1), 64)
    }

    func isSilent(bar: Int64) -> Bool {
        let cycle = Int64(playBars + silentBars)
        return bar % cycle >= Int64(playBars)
    }
}

/// Optional practice tools. Everything is off by default.
public struct PracticeSettings: Codable, Equatable, Sendable {
    public private(set) var countInBars: Int
    public var speedTrainer: SpeedTrainer?
    public var silentBars: SilentBars?

    public static let off = PracticeSettings()

    public init(countInBars: Int = 0, speedTrainer: SpeedTrainer? = nil, silentBars: SilentBars? = nil) {
        self.countInBars = min(max(countInBars, 0), 4)
        self.speedTrainer = speedTrainer
        self.silentBars = silentBars
    }

    public mutating func setCountInBars(_ n: Int) { countInBars = min(max(n, 0), 4) }
}

/// Two layers against each other, for example 3 against 4. Replaces the normal
/// beat pattern while on; time signature, subdivisions, accents and practice
/// tools are ignored until it is switched off.
public struct PolyrhythmSettings: Codable, Equatable, Sendable {
    public private(set) var a: Int
    public private(set) var b: Int

    public init(a: Int = 3, b: Int = 4) {
        self.a = min(max(a, 1), 16)
        self.b = min(max(b, 1), 16)
    }
}
