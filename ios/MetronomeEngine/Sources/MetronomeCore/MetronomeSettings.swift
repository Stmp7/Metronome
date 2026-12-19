import Foundation

/// Everything the user can set, in a form that is easy to save and restore.
/// Values are always kept valid, so a corrupt save can never produce a bad state.
public struct MetronomeSettings: Codable, Equatable, Sendable {
    public private(set) var bpm: Double
    public private(set) var beatsPerBar: Int
    public private(set) var beatUnit: Int
    public var subdivision: Subdivision

    public static let `default` = MetronomeSettings()

    public init(
        bpm: Double = 100,
        beatsPerBar: Int = 4,
        beatUnit: Int = 4,
        subdivision: Subdivision = .quarter
    ) {
        self.bpm = Tempo(bpm).bpm
        self.beatsPerBar = min(max(beatsPerBar, 1), 32)
        self.beatUnit = beatUnit
        self.subdivision = subdivision
    }

    public var tempo: Tempo { Tempo(bpm) }
    public var signature: TimeSignature { TimeSignature(beatsPerBar: beatsPerBar, beatUnit: beatUnit) }
    public var marking: TempoMarking { TempoMarking(bpm: bpm) }

    public mutating func setBPM(_ value: Double) { bpm = Tempo(value).bpm }

    /// Moves the tempo by whole BPM steps, staying in range.
    public mutating func nudge(by delta: Double) { setBPM((bpm + delta).rounded()) }

    public mutating func setBeatsPerBar(_ value: Int) { beatsPerBar = min(max(value, 1), 32) }

    // MARK: - Persistence

    /// Decodes saved settings, falling back to defaults if the data is missing or corrupt.
    public static func decode(from data: Data?) -> MetronomeSettings {
        guard let data, let s = try? JSONDecoder().decode(MetronomeSettings.self, from: data) else { return .default }
        // Re-run through the initializer so out-of-range values are clamped.
        return MetronomeSettings(bpm: s.bpm, beatsPerBar: s.beatsPerBar, beatUnit: s.beatUnit, subdivision: s.subdivision)
    }

    public func encoded() -> Data? { try? JSONEncoder().encode(self) }
}
