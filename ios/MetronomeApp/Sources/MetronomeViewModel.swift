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
            engine.apply(settings)
            UserDefaults.standard.set(settings.encoded(), forKey: Self.key)
        }
    }
    @Published private(set) var isPlaying = false
    /// Zero-based beat currently sounding, for the beat lights.
    @Published private(set) var activeBeat: Int?
    /// The tempo currently sounding. Differs from `settings.bpm` while the speed trainer climbs.
    @Published private(set) var liveBPM: Double?
    @Published var errorMessage: String?
    /// Increments on every beat of the main layer, so views can pulse in time.
    @Published private(set) var beatPulse = 0
    @Published private(set) var pulseIsAccent = false
    @Published private(set) var presets: PresetLibrary
    @Published private(set) var activePresetID: UUID?

    var displayBPM: Double { (isPlaying ? liveBPM : nil) ?? settings.bpm }

    private static let key = "settings.v1"
    private static let presetsKey = "presets.v1"
    private static let activePresetKey = "presets.active.v1"
    private let engine = MetronomeAudioEngine()
    private var tapTempo = TapTempo()
    private let startHaptic = UIImpactFeedbackGenerator(style: .medium)
    private let stopHaptic = UIImpactFeedbackGenerator(style: .light)
    private let beatHaptic = UIImpactFeedbackGenerator(style: .rigid)

    init() {
        let saved = MetronomeSettings.decode(from: UserDefaults.standard.data(forKey: Self.key))
        settings = saved
        let library = PresetLibrary.decode(from: UserDefaults.standard.data(forKey: Self.presetsKey))
        presets = library
        activePresetID = UserDefaults.standard.string(forKey: Self.activePresetKey)
            .flatMap(UUID.init(uuidString:))
            .flatMap { library.preset(withID: $0) }?.id
        startHaptic.prepare()
        stopHaptic.prepare()
        engine.apply(saved)
        engine.onTick = { [weak self] tick, delay in
            // The engine schedules ahead; wait until the click is audible.
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                guard let self, self.isPlaying else { return }
                if tick.layer == 0 && tick.subdivisionIndex == 0 {
                    self.activeBeat = tick.beatInBar
                    self.pulseIsAccent = tick.kind == .accent
                    self.beatPulse &+= 1
                    // "Feel the beat": a tap on every audible beat, stronger on the accent.
                    if self.settings.beatHaptics && tick.audible {
                        self.beatHaptic.impactOccurred(intensity: tick.kind == .accent ? 1.0 : 0.6)
                        self.beatHaptic.prepare()
                    }
                }
                self.liveBPM = tick.bpm
            }
        }
    }

    func toggle() { isPlaying ? stop() : start() }

    func start() {
        do {
            try engine.start()
            isPlaying = true
            startHaptic.impactOccurred()
            UIApplication.shared.isIdleTimerDisabled = true   // keep the screen on while playing
        } catch {
            errorMessage = "Couldn't start audio. Check that nothing else is using the speaker."
        }
    }

    func stop() {
        engine.stop()
        isPlaying = false
        stopHaptic.impactOccurred()
        activeBeat = nil
        liveBPM = nil
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func nudge(_ delta: Double) { settings.nudge(by: delta) }

    /// Used by the knob. Ignores no-op writes so the engine is not re-applied needlessly.
    func setBPM(_ value: Double) {
        let v = value.rounded()
        guard v != settings.bpm else { return }
        settings.setBPM(v)
    }

    // MARK: Rhythm

    func setBeatsPerBar(_ n: Int) { settings.setBeatsPerBar(n) }
    func setSubdivision(_ s: Subdivision) { settings.subdivision = s }
    func setSound(_ s: ClickSound) { settings.sound = s }
    func setVolume(_ v: Double) { settings.setVolume(v) }
    func setBeatHaptics(_ on: Bool) { settings.beatHaptics = on }

    /// accent -> normal -> muted -> accent
    func cycleStrength(beat: Int) {
        let order: [BeatStrength] = [.accent, .normal, .muted]
        let current = settings.effectiveAccents
        guard beat >= 0, beat < current.count, let i = order.firstIndex(of: current[beat]) else { return }
        settings.setStrength(order[KnobMath.nextStrengthIndex(i)], forBeat: beat)
    }

    // MARK: Practice

    func setCountIn(_ bars: Int) { settings.practice.setCountInBars(bars) }

    func setSpeedTrainerEnabled(_ on: Bool) {
        if on {
            guard settings.practice.speedTrainer == nil else { return }
            let limit = min(settings.bpm + 30, Tempo.range.upperBound)
            settings.practice.speedTrainer = SpeedTrainer(incrementBPM: 5, everyBars: 4, limitBPM: limit)
        } else {
            settings.practice.speedTrainer = nil
        }
    }

    func updateSpeedTrainer(increment: Double? = nil, everyBars: Int? = nil, limit: Double? = nil) {
        guard let t = settings.practice.speedTrainer else { return }
        settings.practice.speedTrainer = SpeedTrainer(
            incrementBPM: increment ?? t.incrementBPM,
            everyBars: everyBars ?? t.everyBars,
            limitBPM: limit ?? t.limitBPM)
    }

    func setSilentBarsEnabled(_ on: Bool) {
        if on {
            guard settings.practice.silentBars == nil else { return }
            settings.practice.silentBars = SilentBars(playBars: 3, silentBars: 1)
        } else {
            settings.practice.silentBars = nil
        }
    }

    func updateSilentBars(play: Int? = nil, silent: Int? = nil) {
        guard let s = settings.practice.silentBars else { return }
        settings.practice.silentBars = SilentBars(playBars: play ?? s.playBars, silentBars: silent ?? s.silentBars)
    }

    // MARK: Presets

    var activePreset: Preset? { activePresetID.flatMap { presets.preset(withID: $0) } }

    /// True when a preset is loaded but the settings have since been changed.
    var activePresetIsModified: Bool {
        guard let p = activePreset else { return false }
        return !settings.hasSameSettingsIgnoringVolume(as: p.settings)
    }

    /// Saves the current settings as a new preset and makes it the active one.
    /// A blank name gets a suggested one. Returns false when the limit is reached.
    @discardableResult
    func savePreset(name: String?) -> Bool {
        var library = presets
        guard let preset = library.add(name: name, settings: settings) else { return false }
        presets = library
        activePresetID = preset.id
        persistPresets()
        return true
    }

    /// Loads a preset. Everything changes except volume. Takes effect like any other change
    /// (tempo on the next click, beat settings on the next beat, practice on the next bar).
    func loadPreset(_ preset: Preset) {
        settings = settings.replacingAllButVolume(with: preset.settings)
        activePresetID = preset.id
        persistPresets()
    }

    func renamePreset(_ id: UUID, to name: String) {
        var library = presets
        guard library.rename(id, to: name) else { return }
        presets = library
        persistPresets()
    }

    /// Overwrites a preset with the current settings.
    func updatePreset(_ id: UUID) {
        var library = presets
        guard library.update(id, with: settings) else { return }
        presets = library
        persistPresets()
    }

    func deletePreset(_ id: UUID) {
        var library = presets
        guard library.delete(id) else { return }
        presets = library
        if activePresetID == id { activePresetID = nil }
        persistPresets()
    }

    private func persistPresets() {
        let defaults = UserDefaults.standard
        defaults.set(presets.encoded(), forKey: Self.presetsKey)
        defaults.set(activePresetID?.uuidString, forKey: Self.activePresetKey)
    }

    // MARK: Polyrhythm

    /// How many beat dots the main screen shows.
    var dotCount: Int { settings.polyrhythm?.a ?? settings.beatsPerBar }

    func setPolyrhythmEnabled(_ on: Bool) {
        settings.polyrhythm = on ? (settings.polyrhythm ?? PolyrhythmSettings(a: 3, b: 4)) : nil
    }

    func updatePolyrhythm(a: Int? = nil, b: Int? = nil) {
        guard let p = settings.polyrhythm else { return }
        settings.polyrhythm = PolyrhythmSettings(a: a ?? p.a, b: b ?? p.b)
    }

    func tap() {
        if let tempo = tapTempo.tap(at: ProcessInfo.processInfo.systemUptime) {
            settings.setBPM(tempo.bpm.rounded())
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
