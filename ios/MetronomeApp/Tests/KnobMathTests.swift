import XCTest
@testable import Metronome

final class KnobMathTests: XCTestCase {
    func testEndpoints() {
        XCTAssertEqual(KnobMath.bpm(forAngle: -135), 20)
        XCTAssertEqual(KnobMath.bpm(forAngle: 135), 300)
        XCTAssertEqual(KnobMath.angle(forBPM: 20), -135, accuracy: 0.001)
        XCTAssertEqual(KnobMath.angle(forBPM: 300), 135, accuracy: 0.001)
    }

    func testRoundTrip() {
        for bpm in stride(from: 20.0, through: 300.0, by: 1.0) {
            XCTAssertEqual(KnobMath.bpm(forAngle: KnobMath.angle(forBPM: bpm)), bpm)
        }
    }

    func testPointerAngle() {
        XCTAssertEqual(KnobMath.pointerAngle(dx: 0, dy: -10), 0, accuracy: 0.001)   // up
        XCTAssertEqual(KnobMath.pointerAngle(dx: 10, dy: 0), 90, accuracy: 0.001)   // right
        XCTAssertEqual(KnobMath.pointerAngle(dx: -10, dy: 0), -90, accuracy: 0.001) // left
    }

    func testDeadZoneDoesNotWrap() {
        XCTAssertEqual(KnobMath.resolve(pointer: 170, previous: 120), 135)
        XCTAssertEqual(KnobMath.resolve(pointer: -170, previous: 120), 135)   // crossed the bottom: stay at max
        XCTAssertEqual(KnobMath.resolve(pointer: 170, previous: -120), -135)
        XCTAssertNil(KnobMath.resolve(pointer: 130, previous: -130))          // impossible jump ignored
    }

    func testDots() {
        XCTAssertEqual(KnobMath.dotAngle(index: 0, count: 31), -135, accuracy: 0.001)
        XCTAssertEqual(KnobMath.dotAngle(index: 30, count: 31), 135, accuracy: 0.001)
        XCTAssertEqual(KnobMath.dotAngle(index: 1, count: 31), -126, accuracy: 0.001)
    }
}
