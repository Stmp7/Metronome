import XCTest
@testable import MetronomeCore

final class OfflineRenderTests: XCTestCase {
    private func gap(_ sr: Double) -> Int { OfflineRenderer.clickLength(sampleRate: sr) }

    private func ticks(_ s: BeatScheduler, seconds: Double) -> [Tick] {
        var s = s
        return s.ticks(before: Int64(seconds * s.sampleRate))
    }

    private func onsets(_ buf: [Float], _ sr: Double) -> [Int] {
        detectOnsets(in: buf, threshold: 0.1, minGap: gap(sr))
    }

    private func assertOnsets(_ found: [Int], match ticks: [Tick], tolerance: Int = 1,
                              file: StaticString = #filePath, line: UInt = #line) {
        let expected = Array(Set(ticks.filter(\.audible).map { Int($0.samplePosition) })).sorted()
        XCTAssertEqual(found.count, expected.count, "onset count", file: file, line: line)
        for (f, e) in zip(found, expected) {
            XCTAssertLessThanOrEqual(abs(f - e), tolerance, "onset \(f) vs tick \(e)", file: file, line: line)
        }
    }

    // MARK: Renderer basics

    func testClickStartsAtFullAmplitudeAndDecays() {
        let w = OfflineRenderer.clickWaveform(sampleRate: 48_000)
        XCTAssertEqual(w[0], 1.0, accuracy: 1e-6)
        XCTAssertLessThan(abs(w.last!), 0.1)
    }

    func testAccentIsLouderThanBeatAndSubdivision() {
        XCTAssertGreaterThan(OfflineRenderer.amplitude(of: .accent), OfflineRenderer.amplitude(of: .beat))
        XCTAssertGreaterThan(OfflineRenderer.amplitude(of: .beat), OfflineRenderer.amplitude(of: .subdivision))
    }

    func testRenderIsDeterministic() {
        let s = BeatScheduler(sampleRate: 44_100, tempo: Tempo(100))
        XCTAssertEqual(OfflineRenderer.render(s, seconds: 3), OfflineRenderer.render(s, seconds: 3))
    }

    func testAccentPeaksHigherThanBeats() {
        let buf = OfflineRenderer.render(BeatScheduler(sampleRate: 48_000, tempo: Tempo(120)), seconds: 2)
        let on = onsets(buf, 48_000)
        XCTAssertEqual(buf[on[0]], 1.0, accuracy: 1e-5)
        XCTAssertEqual(buf[on[1]], 0.6, accuracy: 1e-5)
    }

    // MARK: Round trips

    func testPlainFourFourRoundTrip() {
        for sr in [44_100.0, 48_000, 96_000] {
            for bpm in [40.0, 60, 90, 120, 187.5, 240] {
                let s = BeatScheduler(sampleRate: sr, tempo: Tempo(bpm))
                let buf = OfflineRenderer.render(s, seconds: 12)
                let t = ticks(s, seconds: 12).filter { Int($0.samplePosition) + gap(sr) <= buf.count || true }
                assertOnsets(onsets(buf, sr), match: t)
                XCTAssertGreaterThan(t.count, 3)
            }
        }
    }

    func testSubdivisionsRoundTrip() {
        for sub in Subdivision.allCases {
            let s = BeatScheduler(sampleRate: 48_000, tempo: Tempo(110), subdivision: sub)
            let buf = OfflineRenderer.render(s, seconds: 8)
            assertOnsets(onsets(buf, 48_000), match: ticks(s, seconds: 8))
        }
    }

    func testMutedBeatsProduceNoOnset() {
        let s = BeatScheduler(sampleRate: 48_000, tempo: Tempo(120), accents: [.accent, .muted, .normal, .muted])
        let buf = OfflineRenderer.render(s, seconds: 8)
        let t = ticks(s, seconds: 8)
        let found = onsets(buf, 48_000)
        assertOnsets(found, match: t)
        for m in t where !m.audible {
            XCTAssertFalse(found.contains { abs($0 - Int(m.samplePosition)) < 100 })
        }
        XCTAssertEqual(found.count, t.count / 2)
    }

    func testSilentBarsAreSilentInAudio() {
        let practice = PracticeSettings(silentBars: SilentBars(playBars: 2, silentBars: 1))
        let s = BeatScheduler(sampleRate: 48_000, tempo: Tempo(120), practice: practice)
        let buf = OfflineRenderer.render(s, seconds: 12)
        let t = ticks(s, seconds: 12)
        assertOnsets(onsets(buf, 48_000), match: t)
        // Bar 2 spans samples [2*4*24000, 3*4*24000): nothing at all there.
        let lo = 2 * 4 * 24_000 + 100, hi = 3 * 4 * 24_000 - 1
        XCTAssertTrue(buf[lo..<hi].allSatisfy { $0 == 0 })
    }

    func testCountInIsAudibleAndThenPlayContinues() {
        let s = BeatScheduler(sampleRate: 44_100, tempo: Tempo(100), practice: PracticeSettings(countInBars: 2))
        let buf = OfflineRenderer.render(s, seconds: 10)
        let t = ticks(s, seconds: 10)
        assertOnsets(onsets(buf, 44_100), match: t)
        XCTAssertEqual(t.prefix(8).filter { $0.phase == .countIn }.count, 8)
        XCTAssertEqual(t[8].phase, .playing)
    }

    func testSpeedTrainerSpacingFollowsClimbingTempo() {
        let sr = 48_000.0
        let practice = PracticeSettings(speedTrainer: SpeedTrainer(incrementBPM: 10, everyBars: 2, limitBPM: 140))
        let s = BeatScheduler(sampleRate: sr, tempo: Tempo(80), practice: practice)
        let buf = OfflineRenderer.render(s, seconds: 40)
        let t = ticks(s, seconds: 40)
        let found = onsets(buf, sr)
        assertOnsets(found, match: t)
        for i in 0..<(found.count - 1) {
            let expected = sr * 60 / t[i].bpm
            XCTAssertEqual(Double(found[i + 1] - found[i]), expected, accuracy: 1.5, "interval \(i)")
        }
        XCTAssertEqual(t.map(\.bpm).max(), 140)
        XCTAssertEqual(t.first?.bpm, 80)
    }

    func testPolyrhythmThreeAgainstFour() {
        let s = PolyrhythmScheduler(sampleRate: 48_000, tempo: Tempo(90), a: 3, b: 4)
        let buf = OfflineRenderer.render(s, seconds: 10)
        var p = s
        let t = p.ticks(before: 480_000)
        assertOnsets(onsets(buf, 48_000), match: t)
        // 3 + 4 pulses per cycle, coinciding on the downbeat.
        let cycle = 3 * 48_000 * 60 / 90
        XCTAssertEqual(t.filter { $0.samplePosition < Int64(cycle) }.count, 7)
    }

    func testPolyrhythmFiveAgainstSeven() {
        let s = PolyrhythmScheduler(sampleRate: 44_100, tempo: Tempo(100), a: 5, b: 7)
        let buf = OfflineRenderer.render(s, seconds: 20)
        var p = s
        let t = p.ticks(before: Int64(20 * 44_100))
        // Layers can land within one click length of each other; require every
        // detected onset to be near a tick, and every isolated tick to be found.
        let found = onsets(buf, 44_100)
        let positions = t.map { Int($0.samplePosition) }
        for f in found { XCTAssertTrue(positions.contains { abs($0 - f) <= 1 } || positions.contains { f - $0 > 0 && f - $0 < gap(44_100) }) }
        let isolated = positions.filter { p0 in positions.filter { abs($0 - p0) < gap(44_100) }.count == 1 }
        for p0 in isolated { XCTAssertTrue(found.contains { abs($0 - p0) <= 1 }, "missing onset at \(p0)") }
        XCTAssertGreaterThan(isolated.count, 20)
    }

    func testTempoChangeMidPlay() {
        let sr = 48_000.0
        var s = BeatScheduler(sampleRate: sr, tempo: Tempo(60))
        var all = s.ticks(before: Int64(5 * sr))
        s.setTempo(Tempo(180))
        all += s.ticks(before: Int64(10 * sr))
        let buf = OfflineRenderer.render(ticks: all, sampleRate: sr, frameCount: Int(10 * sr))
        assertOnsets(onsets(buf, sr), match: all)
        let found = onsets(buf, sr)
        let fast = zip(found, found.dropFirst()).map { $1 - $0 }.last!
        XCTAssertEqual(Double(fast), sr / 3, accuracy: 1.5)
        // Spacing is continuous: no gap longer than the old tempo's interval.
        XCTAssertLessThanOrEqual(zip(found, found.dropFirst()).map { $1 - $0 }.max()!, Int(sr) + 1)
    }

    func testExtremeTempos() {
        for bpm in [20.0, 300.0] {
            for sr in [44_100.0, 96_000] {
                let s = BeatScheduler(sampleRate: sr, tempo: Tempo(bpm), subdivision: .sixteenth)
                let buf = OfflineRenderer.render(s, seconds: 15)
                assertOnsets(onsets(buf, sr), match: ticks(s, seconds: 15))
            }
        }
    }

    // MARK: Drift

    func testOneHourAt300BPMHasNoDrift() {
        for sr in [44_100.0, 48_000, 96_000] {
            let bpm = 300.0
            var s = BeatScheduler(sampleRate: sr, tempo: Tempo(bpm), subdivision: .sixteenth)
            let horizon = Int64(3600 * sr)
            var all: [Tick] = []
            var h: Int64 = 0
            while h < horizon { h += Int64(0.025 * sr); all += s.ticks(before: h) }
            let spt = sr * 60 / bpm / 4
            XCTAssertGreaterThan(all.count, 280_000)
            var worst = 0.0
            for (k, t) in all.enumerated() {
                worst = max(worst, abs(Double(t.samplePosition) - Double(k) * spt))
            }
            XCTAssertLessThanOrEqual(worst, 0.5 + 1e-6, "sr \(sr)")
        }
    }

    func testOneHourPolyrhythmHasNoDrift() {
        let sr = 48_000.0
        var s = PolyrhythmScheduler(sampleRate: sr, tempo: Tempo(133), a: 5, b: 7)
        var all: [Tick] = []
        var h: Int64 = 0
        while h < Int64(3600 * sr) { h += 1_200; all += s.ticks(before: h) }
        let cycle = 5 * sr * 60 / 133
        for t in all where t.layer == 1 && t.beatInBar == 0 {
            let n = (Double(t.samplePosition) / cycle).rounded()
            XCTAssertLessThanOrEqual(abs(Double(t.samplePosition) - n * cycle), 0.5 + 1e-6)
        }
        XCTAssertGreaterThan(all.count, 10_000)
    }

    // MARK: Pump boundaries

    func testIncrementalPumpEqualsOneBigCall() {
        let practice = PracticeSettings(countInBars: 1,
                                        speedTrainer: SpeedTrainer(incrementBPM: 7, everyBars: 3, limitBPM: 200),
                                        silentBars: SilentBars(playBars: 3, silentBars: 1))
        let make = { BeatScheduler(sampleRate: 48_000, tempo: Tempo(97.3), signature: TimeSignature(beatsPerBar: 7, beatUnit: 8),
                                   subdivision: .triplet, accents: [.accent, .normal, .muted, .normal, .normal, .normal, .normal],
                                   practice: practice) }
        var big = make()
        let expected = big.ticks(before: 48_000 * 120)
        for step in [1, 7, 480, 1_200, 4_799, 48_000] as [Int64] {
            var s = make()
            var got: [Tick] = []
            var h: Int64 = 0
            while h < 48_000 * 120 { h += step; got += s.ticks(before: h) }
            // Compare up to the common horizon.
            let n = min(got.count, expected.count)
            XCTAssertEqual(Array(got.prefix(n)), Array(expected.prefix(n)), "step \(step)")
            XCTAssertLessThanOrEqual(abs(got.count - expected.count), 1)
        }
    }

    func testPolyrhythmIncrementalPumpEqualsOneBigCall() {
        let make = { PolyrhythmScheduler(sampleRate: 44_100, tempo: Tempo(77), a: 3, b: 7) }
        var big = make()
        let expected = big.ticks(before: 44_100 * 90)
        for step in [1, 13, 1_102, 5_000] as [Int64] {
            var s = make()
            var got: [Tick] = []
            var h: Int64 = 0
            while h < 44_100 * 90 { h += step; got += s.ticks(before: h) }
            XCTAssertEqual(got, expected, "step \(step)")
        }
    }

    func testNoDuplicateOrSkippedTicksAcrossPumpBoundaries() {
        var s = BeatScheduler(sampleRate: 48_000, tempo: Tempo(240), subdivision: .sixteenth)
        var all: [Tick] = []
        var h: Int64 = 0
        while h < 48_000 * 30 { h += 1_200; all += s.ticks(before: h) }
        for (i, t) in all.enumerated() { XCTAssertEqual(t.index, Int64(i)) }
        for (a, b) in zip(all, all.dropFirst()) { XCTAssertLessThan(a.samplePosition, b.samplePosition) }
        // A pump never returns a tick at or beyond its horizon.
        var s2 = BeatScheduler(sampleRate: 48_000)
        for horizon in stride(from: Int64(100), to: 100_000, by: 997) {
            XCTAssertTrue(s2.ticks(before: horizon).allSatisfy { $0.samplePosition < horizon })
        }
    }

    func testSettingChangesBetweenPumpsStayOrdered() {
        var s = BeatScheduler(sampleRate: 48_000, tempo: Tempo(120))
        var all: [Tick] = []
        var h: Int64 = 0
        for i in 0..<2_000 {
            h += 1_200
            if i % 37 == 0 { s.setTempo(Tempo(Double(40 + (i * 13) % 200))) }
            if i % 91 == 0 { s.setSubdivision(Subdivision.allCases[i % 4]) }
            all += s.ticks(before: h)
        }
        for (a, b) in zip(all, all.dropFirst()) { XCTAssertLessThan(a.samplePosition, b.samplePosition) }
        for (i, t) in all.enumerated() { XCTAssertEqual(t.index, Int64(i)) }
    }

    // MARK: Tap tempo

    func testTapTempoTwoTapsOnly() {
        var t = TapTempo()
        XCTAssertNil(t.tap(at: 0))
        XCTAssertEqual(t.tap(at: 0.5)!.bpm, 120, accuracy: 1e-9)
    }

    func testTapTempoVeryFastTapsClampTo300() {
        var t = TapTempo()
        _ = t.tap(at: 0)
        XCTAssertEqual(t.tap(at: 0.01)!.bpm, 300)
        XCTAssertEqual(t.tap(at: 0.02)!.bpm, 300)
    }

    func testTapTempoVerySlowTapsResetThenClampTo20() {
        var t = TapTempo(resetInterval: 10)
        _ = t.tap(at: 0)
        XCTAssertEqual(t.tap(at: 5)!.bpm, 20)
        XCTAssertNil(TapTempoHelper.afterReset())
    }

    func testTapTempoJitteryTapsStayNearTrueTempo() {
        var t = TapTempo(maxTaps: 8)
        var seed: UInt64 = 42
        func rnd() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(seed >> 33) / Double(1 << 31) }
        var last: Tempo?
        for i in 0..<32 { last = t.tap(at: Double(i) * 0.5 + (rnd() - 0.5) * 0.04) }
        XCTAssertEqual(last!.bpm, 120, accuracy: 120 * 0.1)
    }

    func testTapTempoHundredTapsUsesOnlyRecentWindow() {
        var t = TapTempo(maxTaps: 8)
        var time = 0.0
        var last: Tempo?
        for _ in 0..<50 { last = t.tap(at: time); time += 0.6 }     // 100 BPM
        XCTAssertEqual(last!.bpm, 100, accuracy: 1e-6)
        for _ in 0..<50 { last = t.tap(at: time); time += 0.4 }     // 150 BPM
        XCTAssertEqual(last!.bpm, 150, accuracy: 1e-6)
    }

    func testTapTempoNonMonotonicTapRestarts() {
        var t = TapTempo()
        _ = t.tap(at: 10); _ = t.tap(at: 10.5)
        XCTAssertNil(t.tap(at: 9))   // time went backwards: new measurement
        XCTAssertEqual(t.tap(at: 9.25)!.bpm, 240, accuracy: 1e-9)
    }
}

private enum TapTempoHelper {
    static func afterReset() -> Tempo? {
        var t = TapTempo()
        _ = t.tap(at: 0); _ = t.tap(at: 0.5)
        t.reset()
        return t.tap(at: 1)
    }
}
