import Foundation

/// Renders ticks into a mono sample buffer, the way the real audio engine
/// places click buffers on the timeline. Pure Swift and deterministic, so tests
/// can check the audio itself rather than just tick positions.
///
/// Each audible tick adds a short decaying cosine burst that starts at full
/// amplitude exactly on `samplePosition`, so the first non-zero sample of a
/// click is the tick position.
public enum OfflineRenderer {
    public static let clickDuration = 0.010      // seconds
    public static let clickFrequency = 1_000.0   // Hz

    public static func amplitude(of kind: ClickKind) -> Float {
        switch kind {
        case .accent: return 1.0
        case .beat: return 0.6
        case .subdivision: return 0.35
        }
    }

    /// Length in frames of one click at `sampleRate`.
    public static func clickLength(sampleRate: Double) -> Int {
        max(Int((clickDuration * sampleRate).rounded()), 1)
    }

    /// The click waveform at unit amplitude. Starts at exactly 1.0.
    public static func clickWaveform(sampleRate: Double) -> [Float] {
        let n = clickLength(sampleRate: sampleRate)
        let tau = clickDuration / 4
        return (0..<n).map { i in
            let t = Double(i) / sampleRate
            return Float(exp(-t / tau) * cos(2 * Double.pi * clickFrequency * t))
        }
    }

    /// Mixes the audible ticks into a buffer of `frameCount` frames. Clicks that
    /// would run past the end are clipped. Inaudible ticks add nothing.
    public static func render(ticks: [Tick], sampleRate: Double, frameCount: Int) -> [Float] {
        var buffer = [Float](repeating: 0, count: max(frameCount, 0))
        let wave = clickWaveform(sampleRate: sampleRate)
        for tick in ticks where tick.audible {
            let start = Int(tick.samplePosition)
            guard start >= 0 else { continue }
            let gain = amplitude(of: tick.kind)
            var i = 0
            while i < wave.count && start + i < buffer.count {
                buffer[start + i] += gain * wave[i]
                i += 1
            }
        }
        return buffer
    }

    /// Renders `seconds` of audio from a scheduler, pumping it like the engine does.
    public static func render(_ scheduler: BeatScheduler, seconds: Double, pumpFrames: Int = 1_200) -> [Float] {
        var s = scheduler
        let frames = Int((seconds * s.sampleRate).rounded())
        let ticks = pump(frames: frames, step: pumpFrames) { s.ticks(before: $0) }
        return render(ticks: ticks, sampleRate: s.sampleRate, frameCount: frames)
    }

    public static func render(_ scheduler: PolyrhythmScheduler, seconds: Double, pumpFrames: Int = 1_200) -> [Float] {
        var s = scheduler
        let frames = Int((seconds * s.sampleRate).rounded())
        let ticks = pump(frames: frames, step: pumpFrames) { s.ticks(before: $0) }
        return render(ticks: ticks, sampleRate: s.sampleRate, frameCount: frames)
    }

    private static func pump(frames: Int, step: Int, _ next: (Int64) -> [Tick]) -> [Tick] {
        var all: [Tick] = []
        var horizon = 0
        let step = max(step, 1)
        while horizon < frames {
            horizon = min(horizon + step, frames)
            all += next(Int64(horizon))
        }
        return all
    }

    /// Finds click onsets: the first sample at or above `threshold` (absolute
    /// value), then ignores `minGap` frames so a click's own tail is not counted.
    /// Pass `minGap` of at least one click length; the default suits 48 kHz audio
    /// and callers at other rates should pass `clickLength(sampleRate:)`.
    public static func detectOnsets(in buffer: [Float], threshold: Float = 0.1, minGap: Int = 480) -> [Int] {
        var onsets: [Int] = []
        var i = 0
        while i < buffer.count {
            if abs(buffer[i]) >= threshold {
                onsets.append(i)
                i += max(minGap, 1)
            } else {
                i += 1
            }
        }
        return onsets
    }
}

/// Free-function form of ``OfflineRenderer/detectOnsets(in:threshold:minGap:)``.
public func detectOnsets(in buffer: [Float], threshold: Float = 0.1, minGap: Int = 480) -> [Int] {
    OfflineRenderer.detectOnsets(in: buffer, threshold: threshold, minGap: minGap)
}
