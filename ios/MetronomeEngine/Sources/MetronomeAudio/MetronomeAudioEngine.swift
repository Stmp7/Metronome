#if canImport(AVFoundation)
import AVFoundation
import MetronomeCore

/// Plays clicks from a `BeatScheduler` on the audio clock.
///
/// A timer on a private queue wakes every `pumpInterval` and schedules every
/// click due within `lookahead` as a buffer at an exact sample time. The timer
/// can jitter without affecting timing, because clicks are placed by the audio
/// hardware clock, not by when the timer fires.
///
/// NOTE: written without access to a Swift toolchain; verify on a Mac and on a
/// real device before relying on it.
public final class MetronomeAudioEngine {
    /// Called on a background queue for every scheduled click, with the seconds
    /// until it becomes audible. UI should wait that long before reacting.
    public var onTick: ((Tick, TimeInterval) -> Void)?

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let queue = DispatchQueue(label: "metronome.audio", qos: .userInteractive)
    private var timer: DispatchSourceTimer?
    private var scheduler: BeatScheduler
    private var sounds: ClickSounds
    private var settings = MetronomeSettings.default
    private let format: AVAudioFormat

    private let lookahead = 0.2
    private let pumpInterval = 0.025
    private let startDelay = 0.1

    public private(set) var isRunning = false

    public init(sampleRate: Double = 48_000) {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2)!
        sounds = ClickSounds(format: format, sound: .classic)
        scheduler = BeatScheduler(sampleRate: sampleRate)
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
    }

    /// Applies every setting. Safe to call while playing: tempo changes on the
    /// next click, beat changes on the next beat, practice changes on the next bar.
    public func apply(_ new: MetronomeSettings) {
        player.volume = Float(new.volume)
        queue.async {
            let soundChanged = new.sound != self.settings.sound
            self.settings = new
            if soundChanged { self.sounds = ClickSounds(format: self.format, sound: new.sound) }
            self.scheduler.setTempo(new.tempo)
            self.scheduler.setSignature(new.signature)
            self.scheduler.setSubdivision(new.subdivision)
            self.scheduler.setAccents(new.effectiveAccents)
            self.scheduler.setPractice(new.practice)
        }
    }

    public func start() throws {
        guard !isRunning else { return }
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default)
        try session.setActive(true)
        #endif
        try engine.start()
        player.play()

        queue.async {
            let now = self.currentSampleTime()
            let startSample = now + Int64(self.format.sampleRate * self.startDelay)
            let cfg = self.settings
            self.scheduler = BeatScheduler(
                sampleRate: self.format.sampleRate,
                tempo: cfg.tempo,
                signature: cfg.signature,
                subdivision: cfg.subdivision,
                accents: cfg.effectiveAccents,
                practice: cfg.practice,
                startSample: startSample
            )
            let t = DispatchSource.makeTimerSource(queue: self.queue)
            t.schedule(deadline: .now(), repeating: self.pumpInterval)
            t.setEventHandler { [weak self] in self?.pump() }
            self.timer = t
            t.resume()
        }
        isRunning = true
    }

    public func stop() {
        guard isRunning else { return }
        queue.sync {
            timer?.cancel()
            timer = nil
        }
        player.stop()
        engine.stop()
        isRunning = false
    }

    // MARK: - Private (queue-confined)

    private func currentSampleTime() -> Int64 {
        guard let node = player.lastRenderTime, let time = player.playerTime(forNodeTime: node) else { return 0 }
        return time.sampleTime
    }

    private func pump() {
        let now = currentSampleTime()
        let horizon = now + Int64(format.sampleRate * lookahead)
        for tick in scheduler.ticks(before: horizon) {
            let when = AVAudioTime(sampleTime: tick.samplePosition, atRate: format.sampleRate)
            if tick.audible {
                player.scheduleBuffer(sounds.buffer(for: tick.kind), at: when, options: [], completionHandler: nil)
            }
            onTick?(tick, max(0, Double(tick.samplePosition - now) / format.sampleRate))
        }
    }
}
#endif
