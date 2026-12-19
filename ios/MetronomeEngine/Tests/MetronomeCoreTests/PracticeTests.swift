import XCTest
@testable import MetronomeCore

final class PracticeTests: XCTestCase {
    private func bars(_ s: inout BeatScheduler, _ n: Int, beats: Int = 4) -> [[Tick]] {
        (0..<n).map { _ in (0..<beats).map { _ in s.nextTick() } }
    }

    // MARK: Accents

    func testMutedBeatIsInaudibleButStillTicks() {
        var s = BeatScheduler(sampleRate: 48_000, accents: [.accent, .muted, .normal, .normal])
        let bar = bars(&s, 1)[0]
        XCTAssertEqual(bar.map(\.audible), [true, false, true, true])
        XCTAssertEqual(bar.map(\.kind), [.accent, .beat, .beat, .beat])
    }

    func testCustomAccentPattern() {
        var s = BeatScheduler(sampleRate: 48_000, accents: [.normal, .accent, .normal, .accent])
        XCTAssertEqual(bars(&s, 1)[0].map(\.kind), [.beat, .accent, .beat, .accent])
    }

    func testWrongLengthAccentsFallBackToDefault() {
        var s = BeatScheduler(sampleRate: 48_000, accents: [.muted, .muted])
        XCTAssertEqual(bars(&s, 1)[0].map(\.kind), [.accent, .beat, .beat, .beat])
    }

    func testMutedBeatKeepsItsSubdivisionsAudible() {
        var s = BeatScheduler(sampleRate: 48_000, subdivision: .eighth, accents: [.accent, .muted, .normal, .normal])
        let ticks = (0..<4).map { _ in s.nextTick() }
        XCTAssertEqual(ticks.map(\.audible), [true, true, false, true])
    }

    // MARK: Count-in

    func testCountInBarsComeFirst() {
        var s = BeatScheduler(sampleRate: 48_000, practice: PracticeSettings(countInBars: 2))
        let all = bars(&s, 4)
        XCTAssertEqual(all.map { $0[0].phase }, [.countIn, .countIn, .playing, .playing])
        XCTAssertEqual(all.map { $0[0].bar }, [-2, -1, 0, 1])
        XCTAssertTrue(all.flatMap { $0 }.allSatisfy(\.audible))
    }

    // MARK: Silent bars

    func testSilentBarsCycle() {
        let p = PracticeSettings(silentBars: SilentBars(playBars: 2, silentBars: 1))
        var s = BeatScheduler(sampleRate: 48_000, practice: p)
        let audible = bars(&s, 6).map { $0.allSatisfy(\.audible) }
        XCTAssertEqual(audible, [true, true, false, true, true, false])
    }

    func testSilentBarsDoNotCountTheCountIn() {
        let p = PracticeSettings(countInBars: 1, silentBars: SilentBars(playBars: 1, silentBars: 1))
        var s = BeatScheduler(sampleRate: 48_000, practice: p)
        let audible = bars(&s, 4).map { $0.allSatisfy(\.audible) }
        XCTAssertEqual(audible, [true, true, false, true])   // count-in, play, silent, play
    }

    // MARK: Speed trainer

    func testSpeedTrainerClimbsAndStopsAtLimit() {
        let p = PracticeSettings(speedTrainer: SpeedTrainer(incrementBPM: 5, everyBars: 2, limitBPM: 110))
        var s = BeatScheduler(sampleRate: 48_000, tempo: Tempo(100), practice: p)
        let bpms = bars(&s, 8).map { $0[0].bpm }
        XCTAssertEqual(bpms, [100, 100, 105, 105, 110, 110, 110, 110])
    }

    func testSpeedTrainerCanSlowDown() {
        let p = PracticeSettings(speedTrainer: SpeedTrainer(incrementBPM: -10, everyBars: 1, limitBPM: 80))
        var s = BeatScheduler(sampleRate: 48_000, tempo: Tempo(100), practice: p)
        XCTAssertEqual(bars(&s, 4).map { $0[0].bpm }, [100, 90, 80, 80])
    }

    func testSpeedTrainerStartsAfterCountIn() {
        let p = PracticeSettings(countInBars: 1, speedTrainer: SpeedTrainer(incrementBPM: 10, everyBars: 1, limitBPM: 200))
        var s = BeatScheduler(sampleRate: 48_000, tempo: Tempo(100), practice: p)
        XCTAssertEqual(bars(&s, 3).map { $0[0].bpm }, [100, 100, 110])  // count-in, bar 0, bar 1
    }

    func testSpeedTrainerKeepsSpacingContinuousAndMonotonic() {
        let p = PracticeSettings(speedTrainer: SpeedTrainer(incrementBPM: 7, everyBars: 3, limitBPM: 200))
        var s = BeatScheduler(sampleRate: 44_100, tempo: Tempo(63), practice: p)
        let ticks = bars(&s, 60).flatMap { $0 }
        for (prev, next) in zip(ticks, ticks.dropFirst()) {
            XCTAssertGreaterThan(next.samplePosition, prev.samplePosition)
            // The gap before a tick is the previous tick's interval at the previous tick's tempo.
            let expected = 44_100.0 * 60 / prev.bpm
            XCTAssertEqual(Double(next.samplePosition - prev.samplePosition), expected, accuracy: 1.0)
        }
    }

    func testPracticeChangeWaitsForNextBar() {
        var s = BeatScheduler(sampleRate: 48_000)
        _ = s.nextTick(); _ = s.nextTick()                       // mid-bar
        s.setPractice(PracticeSettings(silentBars: SilentBars(playBars: 1, silentBars: 1)))
        let rest = (0..<2).map { _ in s.nextTick() }
        XCTAssertTrue(rest.allSatisfy(\.audible))                // rest of bar 0 unaffected
        let next = (0..<4).map { _ in s.nextTick() }             // bar 1 is the silent one
        XCTAssertTrue(next.allSatisfy { !$0.audible })
    }

    // MARK: Polyrhythm

    func testThreeAgainstFour() {
        var p = PolyrhythmScheduler(sampleRate: 48_000, tempo: Tempo(120), a: 3, b: 4)
        let t = p.ticks(before: 72_000)   // exactly one cycle
        XCTAssertEqual(t.filter { $0.layer == 0 }.map(\.samplePosition), [0, 24_000, 48_000])
        XCTAssertEqual(t.filter { $0.layer == 1 }.map(\.samplePosition), [0, 18_000, 36_000, 54_000])
        XCTAssertEqual(t.map(\.samplePosition), t.map(\.samplePosition).sorted())
        XCTAssertEqual(t.first?.layer, 0)   // first layer wins the shared downbeat
    }

    func testPolyrhythmTempoChangeWaitsForCycle() {
        var p = PolyrhythmScheduler(sampleRate: 48_000, tempo: Tempo(120), a: 2, b: 3)
        _ = p.ticks(before: 10)           // cycle 0 queued
        p.setTempo(Tempo(60))
        let rest = p.ticks(before: 48_000 * 3)
        // Cycle 0 (2 beats at 120 = 48_000 samples), then cycle 1 at 60 BPM = 96_000 samples long.
        XCTAssertTrue(rest.contains { $0.samplePosition == 48_000 && $0.layer == 0 })
        XCTAssertTrue(rest.contains { $0.samplePosition == 48_000 + 48_000 && $0.layer == 0 })
    }

    func testPolyrhythmNoDrift() {
        var p = PolyrhythmScheduler(sampleRate: 44_100, tempo: Tempo(133.3), a: 3, b: 5)
        let cycle = 3 * 44_100.0 * 60 / 133.3
        let ticks = p.ticks(before: Int64(cycle * 10_000))
        for t in ticks where t.layer == 1 && t.beatInBar == 0 {
            let ideal = Double(t.bar) * cycle
            XCTAssertLessThanOrEqual(abs(Double(t.samplePosition) - ideal), 0.5 + 1e-6)
        }
    }
}
