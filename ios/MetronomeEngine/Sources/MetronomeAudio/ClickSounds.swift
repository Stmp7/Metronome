#if canImport(AVFoundation)
import AVFoundation
import MetronomeCore

/// Synthesized click buffers, so the engine needs no audio assets.
struct ClickSounds {
    let accent: AVAudioPCMBuffer
    let beat: AVAudioPCMBuffer
    let subdivision: AVAudioPCMBuffer

    init(format: AVAudioFormat) {
        accent = ClickSounds.makeClick(format: format, frequency: 1_760, gain: 0.9)
        beat = ClickSounds.makeClick(format: format, frequency: 1_320, gain: 0.7)
        subdivision = ClickSounds.makeClick(format: format, frequency: 990, gain: 0.4)
    }

    func buffer(for kind: ClickKind) -> AVAudioPCMBuffer {
        switch kind {
        case .accent: return accent
        case .beat: return beat
        case .subdivision: return subdivision
        }
    }

    /// A short sine burst with an exponential decay.
    private static func makeClick(format: AVAudioFormat, frequency: Double, gain: Float) -> AVAudioPCMBuffer {
        let duration = 0.03
        let frames = AVAudioFrameCount(format.sampleRate * duration)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        for channel in 0..<Int(format.channelCount) {
            let data = buffer.floatChannelData![channel]
            for i in 0..<Int(frames) {
                let t = Double(i) / format.sampleRate
                let envelope = exp(-t * 200)
                data[i] = gain * Float(envelope * sin(2 * .pi * frequency * t))
            }
        }
        return buffer
    }
}
#endif
