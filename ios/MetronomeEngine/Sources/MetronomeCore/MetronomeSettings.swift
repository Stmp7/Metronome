import Foundation

/// Everything the user can set, in a form that is easy to save and restore.
/// Values are always kept valid, so a corrupt or older save can never produce a bad state.
public struct MetronomeSettings: Codable, Equatable, Sendable {
    public private(set) var bpm: Double
    public private(set) var beatsPerBar: Int
    public private(set) var beatUnit: Int
    public var subdivision: Subdivision
    /// One strength per beat. Empty means the default (accent on beat 1).
    public private(set) var accents: [BeatStrength]
    public var practice: PracticeSettings
    public var sound: ClickSound
    public private(set) var volume: Double
    /// When set, plays this polyrhythm instead of the normal beat pattern.
    public var polyrhythm: PolyrhythmSettings?
    /// A tap on every audible beat, for phones in a pocket or on a stand.
    public var beatHaptics: Bool

    public static let `default` = MetronomeSettings()

    public init(
        bpm: Double = 100,
        beatsPerBar: Int = 4,
        beatUnit: Int = 4,
        subdivision: Subdivision = .quarter,
        accents: [BeatStrength] = [],
        practice: PracticeSettings = .off,
        sound: ClickSound = .classic,
        volume: Double = 0.8,
        polyrhythm: PolyrhythmSettings? = nil,
        beatHaptics: Bool = false
    ) {
        let beats = min(max(beatsPerBar, 1), 32)
        self.bpm = Tempo(bpm).bpm
        self.beatsPerBar = beats
        self.beatUnit = beatUnit
        self.subdivision = subdivision
        self.accents = accents.count == beats ? accents : []
        self.practice = practice
        self.sound = sound
        self.volume = volume.isFinite ? min(max(volume, 0), 1) : 0.8
        self.polyrhythm = polyrhythm
        self.beatHaptics = beatHaptics
    }

    // Older saves lack the newer keys, so every key is optional when loading.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            bpm: try c.decodeIfPresent(Double.self, forKey: .bpm) ?? 100,
            beatsPerBar: try c.decodeIfPresent(Int.self, forKey: .beatsPerBar) ?? 4,
            beatUnit: try c.decodeIfPresent(Int.self, forKey: .beatUnit) ?? 4,
            subdivision: try c.decodeIfPresent(Subdivision.self, forKey: .subdivision) ?? .quarter,
            accents: try c.decodeIfPresent([BeatStrength].self, forKey: .accents) ?? [],
            practice: try c.decodeIfPresent(PracticeSettings.self, forKey: .practice) ?? .off,
            sound: try c.decodeIfPresent(ClickSound.self, forKey: .sound) ?? .classic,
            volume: try c.decodeIfPresent(Double.self, forKey: .volume) ?? 0.8,
            polyrhythm: try c.decodeIfPresent(PolyrhythmSettings.self, forKey: .polyrhythm),
            beatHaptics: try c.decodeIfPresent(Bool.self, forKey: .beatHaptics) ?? false
        )
    }

    public var tempo: Tempo { Tempo(bpm) }
    public var signature: TimeSignature { TimeSignature(beatsPerBar: beatsPerBar, beatUnit: beatUnit) }
    public var marking: TempoMarking { TempoMarking(bpm: bpm) }

    /// The accent pattern with the default filled in, always `beatsPerBar` long.
    public var effectiveAccents: [BeatStrength] {
        accents.count == beatsPerBar ? accents : (0..<beatsPerBar).map { $0 == 0 ? .accent : .normal }
    }

    public mutating func setBPM(_ value: Double) { bpm = Tempo(value).bpm }

    /// Moves the tempo by whole BPM steps, staying in range.
    public mutating func nudge(by delta: Double) { setBPM((bpm + delta).rounded()) }

    /// Changing the bar length keeps accents where they still fit, otherwise resets to default.
    public mutating func setBeatsPerBar(_ value: Int) {
        let new = min(max(value, 1), 32)
        guard new != beatsPerBar else { return }
        if !accents.isEmpty {
            var resized = Array(accents.prefix(new))
            while resized.count < new { resized.append(.normal) }
            accents = resized
        }
        beatsPerBar = new
    }

    /// Sets one beat's strength (cycles are up to the UI).
    public mutating func setStrength(_ strength: BeatStrength, forBeat beat: Int) {
        guard beat >= 0, beat < beatsPerBar else { return }
        var pattern = effectiveAccents
        pattern[beat] = strength
        accents = pattern
    }

    public mutating func resetAccents() { accents = [] }

    public mutating func setVolume(_ value: Double) { volume = value.isFinite ? min(max(value, 0), 1) : volume }

    // MARK: - Persistence

    /// Decodes saved settings, falling back to defaults if the data is missing or corrupt.
    public static func decode(from data: Data?) -> MetronomeSettings {
        guard let data, let s = try? JSONDecoder().decode(MetronomeSettings.self, from: data) else { return .default }
        return s
    }

    public func encoded() -> Data? { try? JSONEncoder().encode(self) }
}
