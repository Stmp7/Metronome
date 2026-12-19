/// Two evenly spaced pulse streams over the same cycle, for example 3 against 4.
///
/// `bpm` is the speed of the first layer's pulses. One cycle lasts `a` of those
/// pulses, and the second layer fits `b` equal pulses into the same time. Both
/// layers start together on the downbeat. Tempo changes apply at the next cycle.
public struct PolyrhythmScheduler: Sendable {
    public let sampleRate: Double
    public private(set) var tempo: Tempo
    public let a: Int
    public let b: Int

    private var pendingTempo: Tempo?
    private var anchorSample: Int64
    private var cycleIndex: Int64 = 0          // cycles since the anchor
    private var cycleNumber: Int64 = 0         // cycles since the start (for display)
    private var queue: [Tick] = []
    private var tickIndex: Int64 = 0

    public init(sampleRate: Double, tempo: Tempo = Tempo(Tempo.fallback), a: Int = 3, b: Int = 4, startSample: Int64 = 0) {
        precondition(sampleRate > 0, "sampleRate must be positive")
        self.sampleRate = sampleRate
        self.tempo = tempo
        self.a = min(max(a, 1), 16)
        self.b = min(max(b, 1), 16)
        self.anchorSample = startSample
    }

    public mutating func setTempo(_ new: Tempo) { pendingTempo = new }

    /// Sample position of the next tick, without consuming it.
    public var nextSamplePosition: Int64 {
        queue.first?.samplePosition ?? (anchorSample + Int64((Double(cycleIndex) * cycleLength).rounded()))
    }

    /// Consumes and returns every tick that starts before `horizon`, in time order.
    public mutating func ticks(before horizon: Int64) -> [Tick] {
        var result: [Tick] = []
        while true {
            if queue.isEmpty { fillNextCycle() }
            guard let first = queue.first, first.samplePosition < horizon else { break }
            result.append(first)
            queue.removeFirst()
        }
        return result
    }

    private var cycleLength: Double { Double(a) * sampleRate * 60.0 / tempo.bpm }

    private mutating func fillNextCycle() {
        if let t = pendingTempo {
            // Re-anchor at the start of this cycle so spacing stays continuous.
            anchorSample += Int64((Double(cycleIndex) * cycleLength).rounded())
            cycleIndex = 0
            tempo = t
            pendingTempo = nil
        }
        let start = anchorSample + Int64((Double(cycleIndex) * cycleLength).rounded())
        let length = cycleLength
        var cycle: [Tick] = []
        for k in 0..<a {
            cycle.append(makeTick(position: start + Int64((Double(k) * length / Double(a)).rounded()),
                                  pulse: k, layer: 0))
        }
        for k in 0..<b {
            cycle.append(makeTick(position: start + Int64((Double(k) * length / Double(b)).rounded()),
                                  pulse: k, layer: 1))
        }
        // Time order; on a tie the first layer comes first.
        cycle.sort { ($0.samplePosition, $0.layer) < ($1.samplePosition, $1.layer) }
        queue = cycle.map { retag($0) }
        cycleIndex += 1
        cycleNumber += 1
    }

    private func makeTick(position: Int64, pulse: Int, layer: Int) -> Tick {
        Tick(index: 0, samplePosition: position, beatInBar: pulse, subdivisionIndex: 0,
             kind: (layer == 0 && pulse == 0) ? .accent : .beat,
             audible: true, phase: .playing, bar: cycleNumber, bpm: tempo.bpm, layer: layer)
    }

    private mutating func retag(_ t: Tick) -> Tick {
        defer { tickIndex += 1 }
        return Tick(index: tickIndex, samplePosition: t.samplePosition, beatInBar: t.beatInBar,
                    subdivisionIndex: 0, kind: t.kind, audible: true, phase: .playing,
                    bar: t.bar, bpm: t.bpm, layer: t.layer)
    }
}
