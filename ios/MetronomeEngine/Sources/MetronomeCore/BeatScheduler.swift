/// Produces sample-accurate click positions.
///
/// Positions are computed as `anchor + round(k * samplesPerTick)` rather than by
/// accumulating a rounded interval, so there is no cumulative drift however long
/// it runs. A tempo change re-anchors at the next tick, so spacing stays
/// continuous. Time signature and subdivision changes apply at the next beat.
public struct BeatScheduler: Sendable {
    public let sampleRate: Double
    public private(set) var tempo: Tempo
    public private(set) var signature: TimeSignature
    public private(set) var subdivision: Subdivision

    private var pendingTempo: Tempo?
    private var pendingSignature: TimeSignature?
    private var pendingSubdivision: Subdivision?

    private var anchorSample: Int64
    private var ticksSinceAnchor: Int64 = 0
    private var tickIndex: Int64 = 0
    private var beatInBar = 0
    private var subIndex = 0

    public init(
        sampleRate: Double,
        tempo: Tempo = Tempo(Tempo.fallback),
        signature: TimeSignature = .fourFour,
        subdivision: Subdivision = .quarter,
        startSample: Int64 = 0
    ) {
        precondition(sampleRate > 0, "sampleRate must be positive")
        self.sampleRate = sampleRate
        self.tempo = tempo
        self.signature = signature
        self.subdivision = subdivision
        self.anchorSample = startSample
    }

    public mutating func setTempo(_ new: Tempo) { pendingTempo = new }
    public mutating func setSignature(_ new: TimeSignature) { pendingSignature = new }
    public mutating func setSubdivision(_ new: Subdivision) { pendingSubdivision = new }

    /// Sample position of the next tick, without consuming it.
    public var nextSamplePosition: Int64 { position(of: ticksSinceAnchor) }

    /// Consumes and returns every tick that starts before `horizon`.
    public mutating func ticks(before horizon: Int64) -> [Tick] {
        var result: [Tick] = []
        while nextSamplePosition < horizon {
            result.append(nextTick())
        }
        return result
    }

    public mutating func nextTick() -> Tick {
        let pos = nextSamplePosition
        applyPending(at: pos)

        let kind: ClickKind
        if subIndex != 0 { kind = .subdivision }
        else if beatInBar == 0 { kind = .accent }
        else { kind = .beat }

        let tick = Tick(
            index: tickIndex,
            samplePosition: pos,
            beatInBar: beatInBar,
            subdivisionIndex: subIndex,
            kind: kind
        )

        ticksSinceAnchor += 1
        tickIndex += 1
        subIndex += 1
        if subIndex == subdivision.ticksPerBeat {
            subIndex = 0
            beatInBar = (beatInBar + 1) % signature.beatsPerBar
        }
        return tick
    }

    // MARK: - Private

    private var samplesPerTick: Double {
        sampleRate * 60.0 / tempo.bpm / Double(subdivision.ticksPerBeat)
    }

    private func position(of k: Int64) -> Int64 {
        anchorSample + Int64((Double(k) * samplesPerTick).rounded())
    }

    private mutating func applyPending(at pos: Int64) {
        var changed = false
        if let t = pendingTempo {
            tempo = t
            pendingTempo = nil
            changed = true
        }
        if subIndex == 0 {
            if let s = pendingSubdivision {
                subdivision = s
                pendingSubdivision = nil
                changed = true
            }
            if let sig = pendingSignature {
                signature = sig
                pendingSignature = nil
                beatInBar %= sig.beatsPerBar
            }
        }
        if changed {
            anchorSample = pos
            ticksSinceAnchor = 0
        }
    }
}
