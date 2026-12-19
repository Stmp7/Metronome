import XCTest
@testable import MetronomeCore

final class TapTempoTests: XCTestCase {
    func testNeedsTwoTaps() {
        var t = TapTempo()
        XCTAssertNil(t.tap(at: 0))
        XCTAssertNotNil(t.tap(at: 0.5))
    }

    func testComputes120Bpm() {
        var t = TapTempo()
        var last: Tempo?
        for i in 0..<5 { last = t.tap(at: Double(i) * 0.5) }
        XCTAssertEqual(last!.bpm, 120, accuracy: 0.001)
    }

    func testLongGapResets() {
        var t = TapTempo()
        _ = t.tap(at: 0)
        _ = t.tap(at: 0.5)
        XCTAssertNil(t.tap(at: 10))         // new measurement
        XCTAssertEqual(t.tap(at: 10.6)!.bpm, 100, accuracy: 0.001)
    }

    func testOnlyRecentTapsCount() {
        var t = TapTempo(maxTaps: 4)
        // Slow start, then settle at 120 BPM.
        for time in [0.0, 1.5, 3.0, 3.5, 4.0, 4.5, 5.0] { _ = t.tap(at: time) }
        XCTAssertEqual(t.tap(at: 5.5)!.bpm, 120, accuracy: 0.001)
    }

    func testNonMonotonicTimeResets() {
        var t = TapTempo()
        _ = t.tap(at: 5)
        XCTAssertNil(t.tap(at: 4))
    }
}
