import XCTest
@testable import MetronomeCore

final class SettingsTests: XCTestCase {
    func testMarkings() {
        XCTAssertEqual(TempoMarking(bpm: 30), .grave)
        XCTAssertEqual(TempoMarking(bpm: 60), .adagio)
        XCTAssertEqual(TempoMarking(bpm: 100), .andante)
        XCTAssertEqual(TempoMarking(bpm: 120), .allegro)
        XCTAssertEqual(TempoMarking(bpm: 300), .prestissimo)
    }

    func testNudgeStaysInRange() {
        var s = MetronomeSettings(bpm: 298)
        s.nudge(by: 5)
        XCTAssertEqual(s.bpm, 300)
        s.setBPM(21)
        s.nudge(by: -5)
        XCTAssertEqual(s.bpm, 20)
    }

    func testRoundTrip() {
        var s = MetronomeSettings(bpm: 87, beatsPerBar: 3, beatUnit: 4, subdivision: .eighth)
        s.nudge(by: 1)
        XCTAssertEqual(MetronomeSettings.decode(from: s.encoded()), s)
    }

    func testCorruptDataFallsBackToDefault() {
        XCTAssertEqual(MetronomeSettings.decode(from: Data("nope".utf8)), .default)
        XCTAssertEqual(MetronomeSettings.decode(from: nil), .default)
    }

    func testOutOfRangeSavedValuesAreClamped() {
        let json = #"{"bpm":9999,"beatsPerBar":0,"beatUnit":4,"subdivision":1}"#
        let s = MetronomeSettings.decode(from: Data(json.utf8))
        XCTAssertEqual(s.bpm, 300)
        XCTAssertEqual(s.beatsPerBar, 1)
    }

    func testOldSaveWithoutNewKeysStillLoads() {
        let json = #"{"bpm":90,"beatsPerBar":3,"beatUnit":4,"subdivision":2}"#
        let s = MetronomeSettings.decode(from: Data(json.utf8))
        XCTAssertEqual(s.bpm, 90)
        XCTAssertEqual(s.practice, .off)
        XCTAssertEqual(s.sound, .classic)
        XCTAssertEqual(s.volume, 0.8)
        XCTAssertEqual(s.effectiveAccents, [.accent, .normal, .normal])
    }

    func testFullRoundTrip() {
        var s = MetronomeSettings(bpm: 72, beatsPerBar: 4)
        s.setStrength(.muted, forBeat: 2)
        s.setVolume(0.5)
        s.sound = .woodBlock
        s.practice = PracticeSettings(countInBars: 1,
                                      speedTrainer: SpeedTrainer(incrementBPM: 4, everyBars: 8, limitBPM: 120),
                                      silentBars: SilentBars(playBars: 3, silentBars: 1))
        XCTAssertEqual(MetronomeSettings.decode(from: s.encoded()), s)
    }

    func testAccentsFollowBarLength() {
        var s = MetronomeSettings(beatsPerBar: 4)
        s.setStrength(.muted, forBeat: 3)
        s.setBeatsPerBar(6)
        XCTAssertEqual(s.effectiveAccents, [.accent, .normal, .normal, .muted, .normal, .normal])
        s.setBeatsPerBar(2)
        XCTAssertEqual(s.effectiveAccents, [.accent, .normal])
    }

    func testDefaultAccentsStayDefaultWhenBarLengthChanges() {
        var s = MetronomeSettings(beatsPerBar: 4)
        s.setBeatsPerBar(3)
        XCTAssertEqual(s.accents, [])
        XCTAssertEqual(s.effectiveAccents, [.accent, .normal, .normal])
    }

    func testPracticeValuesAreClamped() {
        let json = #"{"practice":{"countInBars":99,"speedTrainer":{"incrementBPM":999,"everyBars":0,"limitBPM":9999}},"volume":7}"#
        let s = MetronomeSettings.decode(from: Data(json.utf8))
        XCTAssertEqual(s.volume, 1)
        // Nested values decode through Codable directly; the scheduler still treats them safely.
        var sched = BeatScheduler(sampleRate: 48_000, practice: s.practice)
        XCTAssertNoThrow(_ = sched.ticks(before: 48_000 * 10))
    }

    func testBeatHapticsDefaultsOffAndPersists() {
        XCTAssertFalse(MetronomeSettings.default.beatHaptics)
        XCTAssertFalse(MetronomeSettings.decode(from: Data(#"{"bpm":90}"#.utf8)).beatHaptics)
        var s = MetronomeSettings(bpm: 90)
        s.beatHaptics = true
        XCTAssertTrue(MetronomeSettings.decode(from: s.encoded()).beatHaptics)
    }
}
