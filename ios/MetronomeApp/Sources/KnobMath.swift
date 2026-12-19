import Foundation

/// Pure geometry for the tempo knob. No UI imports so it can be unit-tested anywhere.
/// Angles are in degrees, 0 = straight up, positive = clockwise.
enum KnobMath {
    static let minBPM = 20.0
    static let maxBPM = 300.0
    static let halfSweep = 135.0           // knob travels -135 ... +135 (270 degrees)

    /// Knob angle for a tempo (clamped to the travel).
    static func angle(forBPM bpm: Double) -> Double {
        let t = (min(max(bpm, minBPM), maxBPM) - minBPM) / (maxBPM - minBPM)
        return t * (2 * halfSweep) - halfSweep
    }

    /// Whole-number tempo for a knob angle (clamped to the travel).
    static func bpm(forAngle angle: Double) -> Double {
        let a = min(max(angle, -halfSweep), halfSweep)
        let t = (a + halfSweep) / (2 * halfSweep)
        return (minBPM + t * (maxBPM - minBPM)).rounded()
    }

    /// Angle of a touch relative to the knob centre, in (-180, 180].
    static func pointerAngle(dx: Double, dy: Double) -> Double {
        atan2(dx, -dy) * 180 / .pi
    }

    /// Turns a raw pointer angle into a knob angle, or nil if the movement should be ignored.
    /// The bottom 90 degrees is a dead zone: the knob sticks to whichever end it was nearest,
    /// so crossing the bottom can never jump from 20 to 300 BPM.
    static func resolve(pointer: Double, previous: Double?) -> Double? {
        if abs(pointer) <= halfSweep {
            if let p = previous, abs(pointer - p) > 180 { return nil }
            return pointer
        }
        guard let p = previous else { return pointer > 0 ? halfSweep : -halfSweep }
        if abs(p) < 45 { return nil }
        return p > 0 ? halfSweep : -halfSweep
    }

    /// Angle of the n-th scale dot out of `count` dots.
    static func dotAngle(index: Int, count: Int) -> Double {
        guard count > 1 else { return 0 }
        return -halfSweep + Double(index) * (2 * halfSweep) / Double(count - 1)
    }

    /// Next strength in the accent cycle: accent -> normal -> muted -> accent.
    static func nextStrengthIndex(_ i: Int) -> Int { (i + 1) % 3 }
}
