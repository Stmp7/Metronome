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
}
