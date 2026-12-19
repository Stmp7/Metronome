import SwiftUI
import UIKit
import MetronomeCore
import MetronomeAudio

/// Connects the UI to the audio engine and remembers the user's settings.
/// All published state is mutated on the main thread.
final class MetronomeViewModel: ObservableObject {
    @Published var settings: MetronomeSettings {
        didSet {
            guard settings != oldValue else { return }
            engine.setTempo(settings.tempo)
            engine.setSignature(settings.signature)
            engine.setSubdivision(settings.subdivision)
            UserDefaults.standard.set(settings.encoded(), forKey: Self.key)
        }
    }
    @Published private(set) var isPlaying = false
    /// Zero-based beat currently sounding, for the beat lights.
    @Published private(set) var activeBeat: Int?
    @Published var errorMessage: String?

    private static let key = "settings.v1"
    private let engine = MetronomeAudioEngine()
    private var tapTempo = TapTempo()

    init() {
        let saved = MetronomeSettings.decode(from: UserDefaults.standard.data(forKey: Self.key))
        settings = saved
        engine.setTempo(saved.tempo)
        engine.setSignature(saved.signature)
        engine.setSubdivision(saved.subdivision)
        engine.onTick = { [weak self] tick, delay in
            // The engine schedules ahead; wait until the click is audible.
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                guard let self, self.isPlaying else { return }
                if tick.subdivisionIndex == 0 { self.activeBeat = tick.beatInBar }
            }
        }
    }

    func toggle() { isPlaying ? stop() : start() }

    func start() {
        do {
            try engine.start()
            isPlaying = true
            UIApplication.shared.isIdleTimerDisabled = true   // keep the screen on while playing
        } catch {
            errorMessage = "Couldn't start audio. Check that nothing else is using the speaker."
        }
    }

    func stop() {
        engine.stop()
        isPlaying = false
        activeBeat = nil
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func nudge(_ delta: Double) { settings.nudge(by: delta) }

    func tap() {
        if let tempo = tapTempo.tap(at: ProcessInfo.processInfo.systemUptime) {
            settings.setBPM(tempo.bpm.rounded())
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
