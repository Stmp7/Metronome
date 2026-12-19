#if canImport(AVFoundation)
import AVFoundation
import MetronomeCore

/// Synthesized click buffers, so the engine needs no audio assets.
struct ClickSounds {
    let accent: AVAudioPCMBuffer
    let beat: AVAudioPCMBuffer
    let subdivision: AVAudioPCMBuffer
    /// The second layer of a polyrhythm: a clearly different pitch from the first.
    let secondLayer: AVAudioPCMBuffer

    init(format: AVAudioFormat, sound: ClickSound) {
        switch sound {
        case .classic:
            accent = Self.tone(format, freq: 1_760, decay: 200, gain: 0.9)
            beat = Self.tone(format, freq: 1_320, decay: 200, gain: 0.7)
            subdivision = Self.tone(format, freq: 990, decay: 200, gain: 0.4)
            secondLayer = Self.tone(format, freq: 660, decay: 160, gain: 0.8)
        case .woodBlock:
            accent = Self.tone(format, freq: 1_000, decay: 90, gain: 0.95, overtone: 2.4)
            beat = Self.tone(format, freq: 780, decay: 90, gain: 0.75, overtone: 2.4)
            subdivision = Self.tone(format, freq: 640, decay: 90, gain: 0.45, overtone: 2.4)
            secondLayer = Self.tone(format, freq: 480, decay: 80, gain: 0.85, overtone: 2.4)
        case .hiHat:
            accent = Self.noise(format, decay: 70, gain: 0.9)
            beat = Self.noise(format, decay: 90, gain: 0.65)
            subdivision = Self.noise(format, decay: 130, gain: 0.35)
            secondLayer = Self.tone(format, freq: 300, decay: 60, gain: 0.9)
        case .cowbell:
            accent = Self.cowbell(format, base: 587, gain: 0.9)
            beat = Self.cowbell(format, base: 540, gain: 0.7)
            subdivision = Self.cowbell(format, base: 480, gain: 0.4)
            secondLayer = Self.cowbell(format, base: 380, gain: 0.8)
        }
    }

    func buffer(for tick: Tick) -> AVAudioPCMBuffer {
        if tick.layer == 1 { return secondLayer }
        switch tick.kind {
        case .accent: return accent
        case .beat: return beat
        case .subdivision: return subdivision
        }
    }

    // MARK: - Synthesis

    private static func render(_ format: AVAudioFormat, duration: Double, _ sample: (Double) -> Double) -> AVAudioPCMBuffer {
        let frames = AVAudioFrameCount(format.sampleRate * duration)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        for i in 0..<Int(frames) {
            // Short fade-in avoids a click from the waveform starting mid-cycle.
            let t = Double(i) / format.sampleRate
            let fade = min(1, t / 0.0005)
            let value = Float(sample(t) * fade)
            for channel in 0..<Int(format.channelCount) {
                buffer.floatChannelData![channel][i] = value
            }
        }
        return buffer
    }

    private static func tone(_ f: AVAudioFormat, freq: Double, decay: Double, gain: Float, overtone: Double = 0) -> AVAudioPCMBuffer {
        render(f, duration: 0.06) { t in
            let env = exp(-t * decay)
            var v = sin(2 * .pi * freq * t)
            if overtone > 0 { v += 0.4 * sin(2 * .pi * freq * overtone * t) }
            return Double(gain) * env * v / (overtone > 0 ? 1.4 : 1)
        }
    }

    private static func noise(_ f: AVAudioFormat, decay: Double, gain: Float) -> AVAudioPCMBuffer {
        var seed: UInt32 = 12_345   // fixed seed: every hi-hat sounds the same
        var previous = 0.0
        return render(f, duration: 0.08) { t in
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let white = Double(seed >> 8) / Double(1 << 24) * 2 - 1
            let high = white - previous * 0.9     // crude high-pass for a bright "tss"
            previous = white
            return Double(gain) * exp(-t * decay) * high * 0.6
        }
    }

    private static func cowbell(_ f: AVAudioFormat, base: Double, gain: Float) -> AVAudioPCMBuffer {
        render(f, duration: 0.18) { t in
            let a = sin(2 * .pi * base * t) > 0 ? 1.0 : -1.0          // two square waves,
            let b = sin(2 * .pi * base * 1.504 * t) > 0 ? 1.0 : -1.0  // a fifth apart
            return Double(gain) * exp(-t * 28) * (a + b) * 0.25
        }
    }
}
#endif
