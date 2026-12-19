import XCTest
@testable import MetronomeCore

final class BeatSchedulerTests: XCTestCase {
    func testTempoClamps() {
        XCTAssertEqual(Tempo(5).bpm, 20)
        XCTAssertEqual(Tempo(999).bpm, 300)
        XCTAssertEqual(Tempo(.nan).bpm, 120)
    }

    func testExactSpacingAt120Bpm() {
        var s = BeatScheduler(sampleRate: 48_000, tempo: Tempo(120))
        let ticks = s.ticks(before: 48_000 * 2)
        XCTAssertEqual(ticks.map(\.samplePosition), [0, 24_000, 48_000, 72_000])
    }

    func testNoDriftOverLongRun() {
        // 133.3 BPM does not divide the sample rate evenly.
        let sr = 44_100.0
        var s = BeatScheduler(sampleRate: sr, tempo: Tempo(133.3))
        let spt = sr * 60 / 133.3
        let ticks = s.ticks(before: Int64(spt * 100_000))
        XCTAssertGreaterThanOrEqual(ticks.count, 100_000)
        for t in ticks {
            let ideal = Double(t.index) * spt
            XCTAssertLessThanOrEqual(abs(Double(t.samplePosition) - ideal), 0.5 + 1e-6)
        }
    }

    func testAccentPatternInSixFour() {
        var s = BeatScheduler(sampleRate: 48_000, signature: TimeSignature(beatsPerBar: 6, beatUnit: 4))
        let kinds = (0..<12).map { _ in s.nextTick().kind }
        let bar: [ClickKind] = [.accent, .beat, .beat, .beat, .beat, .beat]
        XCTAssertEqual(kinds, bar + bar)
    }

    func testSubdivisionKinds() {
        var s = BeatScheduler(sampleRate: 48_000, subdivision: .triplet)
        let first = (0..<6).map { _ in s.nextTick().kind }
        XCTAssertEqual(first, [.accent, .subdivision, .subdivision, .beat, .subdivision, .subdivision])
    }

    func testTempoChangeKeepsSpacingContinuous() {
        var s = BeatScheduler(sampleRate: 48_000, tempo: Tempo(120))
        _ = s.nextTick()                    // 0
        let second = s.nextTick()           // 24_000
        s.setTempo(Tempo(60))
        let third = s.nextTick()            // new tempo applies from here
        let fourth = s.nextTick()
        XCTAssertEqual(second.samplePosition, 24_000)
        XCTAssertEqual(third.samplePosition, 48_000)   // interval so far used old tempo
        XCTAssertEqual(fourth.samplePosition - third.samplePosition, 48_000)
    }

    func testSubdivisionChangeWaitsForBeatBoundary() {
        var s = BeatScheduler(sampleRate: 48_000, subdivision: .eighth)
        _ = s.nextTick()                    // beat, sub 0
        s.setSubdivision(.quarter)
        let mid = s.nextTick()              // still sub 1 of the old beat
        XCTAssertEqual(mid.kind, .subdivision)
        let next = s.nextTick()             // new beat, now quarter notes
        XCTAssertEqual(next.subdivisionIndex, 0)
        XCTAssertEqual(s.nextTick().subdivisionIndex, 0)
    }

    func testStartSampleOffset() {
        var s = BeatScheduler(sampleRate: 48_000, tempo: Tempo(120), startSample: 10_000)
        XCTAssertEqual(s.nextTick().samplePosition, 10_000)
    }
}
