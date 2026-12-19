import Foundation
import XCTest
@testable import MetronomeCore

final class ClickSourceTests: XCTestCase {
    private func settings(poly: PolyrhythmSettings? = nil, bpm: Double = 120) -> MetronomeSettings {
        MetronomeSettings(bpm: bpm, polyrhythm: poly)
    }

    func testMakePicksSourceFromSettings() {
        if case .metronome = ClickSource.make(settings: settings(), sampleRate: 48_000, startSample: 0, isStart: true) {} else { XCTFail() }
        if case .polyrhythm = ClickSource.make(settings: settings(poly: PolyrhythmSettings(a: 3, b: 4)), sampleRate: 48_000, startSample: 0, isStart: true) {} else { XCTFail() }
    }

    func testPolyrhythmSourceMatchesDirectScheduler() {
        var src = ClickSource.make(settings: settings(poly: PolyrhythmSettings(a: 3, b: 4)), sampleRate: 48_000, startSample: 1_000, isStart: true)
        var direct = PolyrhythmScheduler(sampleRate: 48_000, tempo: Tempo(120), a: 3, b: 4, startSample: 1_000)
        XCTAssertEqual(src.ticks(before: 200_000), direct.ticks(before: 200_000))
    }

    func testSwitchingToPolyrhythmContinuesTimelineWithoutOverlap() {
        var src = ClickSource.make(settings: settings(), sampleRate: 48_000, startSample: 0, isStart: true)
        let before = src.ticks(before: 60_000)
        let boundary = src.nextSamplePosition
        src.apply(settings(poly: PolyrhythmSettings(a: 3, b: 4)))
        let after = src.ticks(before: boundary + 200_000)
        XCTAssertEqual(after.first?.samplePosition, boundary)
        XCTAssertGreaterThan(boundary, before.last!.samplePosition)
        XCTAssertTrue(after.contains { $0.layer == 1 })
        XCTAssertEqual(after.map(\.samplePosition), after.map(\.samplePosition).sorted())
    }

    func testSwitchingBackToMetronomeDoesNotReplayCountIn() {
        var s = settings()
        s.practice = PracticeSettings(countInBars: 2)
        var src = ClickSource.make(settings: settings(poly: PolyrhythmSettings(a: 2, b: 3)), sampleRate: 48_000, startSample: 0, isStart: true)
        _ = src.ticks(before: 100_000)
        src.apply(s)   // polyrhythm off, count-in configured
        let ticks = src.ticks(before: src.nextSamplePosition + 200_000)
        XCTAssertTrue(ticks.allSatisfy { $0.phase == .playing })
    }

    func testChangingRatioSwapsSource() {
        var src = ClickSource.make(settings: settings(poly: PolyrhythmSettings(a: 3, b: 4)), sampleRate: 48_000, startSample: 0, isStart: true)
        _ = src.ticks(before: 30_000)
        src.apply(settings(poly: PolyrhythmSettings(a: 5, b: 7)))
        let t = src.ticks(before: src.nextSamplePosition + 400_000)
        XCTAssertEqual(Set(t.filter { $0.layer == 0 }.map(\.beatInBar)).max(), 4)
        XCTAssertEqual(Set(t.filter { $0.layer == 1 }.map(\.beatInBar)).max(), 6)
    }

    func testTempoChangeInsidePolyrhythmKeepsSource() {
        var src = ClickSource.make(settings: settings(poly: PolyrhythmSettings(a: 2, b: 3), bpm: 120), sampleRate: 48_000, startSample: 0, isStart: true)
        _ = src.ticks(before: 10)
        src.apply(settings(poly: PolyrhythmSettings(a: 2, b: 3), bpm: 60))
        let t = src.ticks(before: 48_000 * 4)
        XCTAssertTrue(t.contains { $0.bpm == 60 })
        if case .polyrhythm = src {} else { XCTFail("mode should not change") }
    }

    func testNormalChangesStillApplyInMetronomeMode() {
        var src = ClickSource.make(settings: settings(bpm: 120), sampleRate: 48_000, startSample: 0, isStart: true)
        _ = src.ticks(before: 1)
        src.apply(settings(bpm: 60))
        let t = src.ticks(before: 48_000 * 4)
        XCTAssertTrue(t.contains { $0.bpm == 60 })
    }

    func testNextSamplePositionOfPolyrhythmIsExactBeforeAnyTicks() {
        let src = ClickSource.make(settings: settings(poly: PolyrhythmSettings(a: 3, b: 4)), sampleRate: 48_000, startSample: 5_000, isStart: true)
        XCTAssertEqual(src.nextSamplePosition, 5_000)
    }

    func testPolyrhythmSettingsRoundTripAndOldSaves() {
        var s = MetronomeSettings(bpm: 90)
        s.polyrhythm = PolyrhythmSettings(a: 5, b: 7)
        XCTAssertEqual(MetronomeSettings.decode(from: s.encoded()), s)
        let old = MetronomeSettings.decode(from: Data(#"{"bpm":80}"#.utf8))
        XCTAssertNil(old.polyrhythm)
        XCTAssertEqual(PolyrhythmSettings(a: 99, b: 0).a, 16)
        XCTAssertEqual(PolyrhythmSettings(a: 99, b: 0).b, 1)
    }
}
