/// Produces sample-accurate click positions.
///
/// Positions are computed as `anchor + round(k * samplesPerTick)` rather than by
/// accumulating a rounded interval, so there is no cumulative drift however long
/// it runs. A tempo change re-anchors at the next tick, so spacing stays
/// continuous. Time signature and subdivision changes apply at the next beat;
/// practice changes apply at the next bar.
public struct BeatScheduler: Sendable {
    public let sampleRate: Double
    public private(set) var tempo: Tempo
    public private(set) var signature: TimeSignature
    public private(set) var subdivision: Subdivision
    public private(set) var accents: [BeatStrength]
    public private(set) var practice: PracticeSettings

    private var pendingTempo: Tempo?
    private var pendingSignature: TimeSignature?
    private var pendingSubdivision: Subdivision?
    private var pendingPractice: PracticeSettings?

    private var anchorSample: Int64
    private var ticksSinceAnchor: Int64 = 0
    private var tickIndex: Int64 = 0
    private var beatInBar = 0
    private var subIndex = 0

    // Bar state
    private var countInRemaining: Int
    private var playingBar: Int64 = 0
    private var currentPhase: Phase = .playing
    private var currentBar: Int64 = 0
    private var barSilent = false

    /// `accents` is one strength per beat. Leave it empty (or the wrong length)
    /// for the default: accent on beat 1, normal elsewhere.
    public init(
        sampleRate: Double,
        tempo: Tempo = Tempo(Tempo.fallback),
        signature: TimeSignature = .fourFour,
        subdivision: Subdivision = .quarter,
        accents: [BeatStrength] = [],
        practice: PracticeSettings = .off,
        startSample: Int64 = 0
    ) {
        precondition(sampleRate > 0, "sampleRate must be positive")
        self.sampleRate = sampleRate
        self.tempo = tempo
        self.signature = signature
        self.subdivision = subdivision
        self.accents = accents
        self.practice = practice
        self.countInRemaining = practice.countInBars
        self.anchorSample = startSample
    }

    public mutating func setTempo(_ new: Tempo) { pendingTempo = new }
    public mutating func setSignature(_ new: TimeSignature) { pendingSignature = new }
    public mutating func setSubdivision(_ new: Subdivision) { pendingSubdivision = new }
    public mutating func setAccents(_ new: [BeatStrength]) { accents = new }
    public mutating func setPractice(_ new: PracticeSettings) { pendingPractice = new }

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
        if subIndex == 0 && beatInBar == 0 { beginBar(at: pos) }

        let strength = self.strength(ofBeat: beatInBar)
        let kind: ClickKind
        if subIndex != 0 { kind = .subdivision }
        else if strength == .accent { kind = .accent }
        else { kind = .beat }

        let mutedBeat = subIndex == 0 && strength == .muted && currentPhase == .playing
        let tick = Tick(
            index: tickIndex,
            samplePosition: pos,
            beatInBar: beatInBar,
            subdivisionIndex: subIndex,
            kind: kind,
            audible: !barSilent && !mutedBeat,
            phase: currentPhase,
            bar: currentBar,
            bpm: tempo.bpm,
            layer: 0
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

    private func strength(ofBeat beat: Int) -> BeatStrength {
        if accents.count == signature.beatsPerBar { return accents[beat] }
        return beat == 0 ? .accent : .normal
    }

    private var samplesPerTick: Double {
        sampleRate * 60.0 / tempo.bpm / Double(subdivision.ticksPerBeat)
    }

    private func position(of k: Int64) -> Int64 {
        anchorSample + Int64((Double(k) * samplesPerTick).rounded())
    }

    private mutating func rebase(at pos: Int64) {
        anchorSample = pos
        ticksSinceAnchor = 0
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
        if changed { rebase(at: pos) }
    }

    /// Runs at the first tick of every bar: count-in, speed trainer, silent bars.
    private mutating func beginBar(at pos: Int64) {
        if let p = pendingPractice {
            practice = p
            pendingPractice = nil
        }
        if countInRemaining > 0 {
            currentPhase = .countIn
            currentBar = -Int64(countInRemaining)
            countInRemaining -= 1
            barSilent = false
            return
        }
        currentPhase = .playing
        currentBar = playingBar

        if let trainer = practice.speedTrainer, playingBar > 0, playingBar % Int64(trainer.everyBars) == 0 {
            stepTempo(trainer, at: pos)
        }
        barSilent = practice.silentBars?.isSilent(bar: playingBar) ?? false
        playingBar += 1
    }

    private mutating func stepTempo(_ trainer: SpeedTrainer, at pos: Int64) {
        let current = tempo.bpm
        let next: Double
        if trainer.incrementBPM > 0 {
            guard current < trainer.limitBPM else { return }
            next = min(current + trainer.incrementBPM, trainer.limitBPM)
        } else if trainer.incrementBPM < 0 {
            guard current > trainer.limitBPM else { return }
            next = max(current + trainer.incrementBPM, trainer.limitBPM)
        } else {
            return
        }
        tempo = Tempo(next)
        rebase(at: pos)
    }
}
