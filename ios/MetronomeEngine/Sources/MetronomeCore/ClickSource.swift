/// The one thing the audio engine pulls clicks from: either the normal metronome
/// or a polyrhythm, chosen by the settings. Keeping the choice here (pure Swift)
/// means the audio layer stays thin and the switching logic is unit tested.
public enum ClickSource: Sendable {
    case metronome(BeatScheduler)
    case polyrhythm(PolyrhythmScheduler)

    /// Builds the right source for `settings`. Count-in only applies on a real start.
    public static func make(settings: MetronomeSettings, sampleRate: Double, startSample: Int64, isStart: Bool) -> ClickSource {
        if let poly = settings.polyrhythm {
            return .polyrhythm(PolyrhythmScheduler(
                sampleRate: sampleRate, tempo: settings.tempo, a: poly.a, b: poly.b, startSample: startSample))
        }
        var practice = settings.practice
        if !isStart { practice.setCountInBars(0) }
        return .metronome(BeatScheduler(
            sampleRate: sampleRate,
            tempo: settings.tempo,
            signature: settings.signature,
            subdivision: settings.subdivision,
            accents: settings.effectiveAccents,
            practice: practice,
            startSample: startSample))
    }

    public var sampleRate: Double {
        switch self {
        case .metronome(let s): return s.sampleRate
        case .polyrhythm(let s): return s.sampleRate
        }
    }

    public var nextSamplePosition: Int64 {
        switch self {
        case .metronome(let s): return s.nextSamplePosition
        case .polyrhythm(let s): return s.nextSamplePosition
        }
    }

    public mutating func ticks(before horizon: Int64) -> [Tick] {
        switch self {
        case .metronome(var s):
            let t = s.ticks(before: horizon)
            self = .metronome(s)
            return t
        case .polyrhythm(var s):
            let t = s.ticks(before: horizon)
            self = .polyrhythm(s)
            return t
        }
    }

    /// Applies changed settings while playing. If the mode changed (polyrhythm on,
    /// off, or a different ratio), the new source takes over at the next tick's
    /// position, so the click timeline never jumps or overlaps.
    public mutating func apply(_ settings: MetronomeSettings) {
        switch (self, settings.polyrhythm) {
        case (.metronome(var s), nil):
            s.setTempo(settings.tempo)
            s.setSignature(settings.signature)
            s.setSubdivision(settings.subdivision)
            s.setAccents(settings.effectiveAccents)
            s.setPractice(settings.practice)
            self = .metronome(s)
        case (.polyrhythm(var s), let cfg?) where s.a == cfg.a && s.b == cfg.b:
            s.setTempo(settings.tempo)
            self = .polyrhythm(s)
        default:
            self = ClickSource.make(settings: settings, sampleRate: sampleRate,
                                    startSample: nextSamplePosition, isStart: false)
        }
    }
}
