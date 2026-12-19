/// Estimates tempo from a series of taps.
public struct TapTempo: Sendable {
    public let maxTaps: Int
    /// A gap longer than this starts a new measurement.
    public let resetInterval: Double

    private var taps: [Double] = []

    public init(maxTaps: Int = 8, resetInterval: Double = 2.0) {
        self.maxTaps = max(maxTaps, 2)
        self.resetInterval = resetInterval
    }

    /// Registers a tap at `time` (seconds, monotonic). Returns a tempo once
    /// at least two taps are in the current measurement.
    public mutating func tap(at time: Double) -> Tempo? {
        if let last = taps.last, time <= last || time - last > resetInterval {
            taps.removeAll()
        }
        taps.append(time)
        if taps.count > maxTaps { taps.removeFirst(taps.count - maxTaps) }
        guard taps.count >= 2 else { return nil }
        let mean = (taps.last! - taps.first!) / Double(taps.count - 1)
        return Tempo(60.0 / mean)
    }

    public mutating func reset() { taps.removeAll() }
}
