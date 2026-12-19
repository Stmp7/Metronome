import XCTest
import Foundation
@testable import MetronomeCore

final class PresetTests: XCTestCase {
    private func s(_ bpm: Double = 100) -> MetronomeSettings { MetronomeSettings(bpm: bpm) }

    func testAddUsesSuggestedNameWhenBlank() {
        var lib = PresetLibrary()
        XCTAssertEqual(lib.add(name: "   ", settings: s(100))?.name, "100 BPM · 4/4")
        XCTAssertEqual(lib.add(name: nil, settings: MetronomeSettings(bpm: 90, polyrhythm: PolyrhythmSettings(a: 3, b: 4)))?.name, "3:4 · 90 BPM")
    }

    func testNamesAreTrimmedLimitedAndUnique() {
        var lib = PresetLibrary()
        XCTAssertEqual(lib.add(name: "  Warm-up \n", settings: s())?.name, "Warm-up")
        XCTAssertEqual(lib.add(name: "warm-up", settings: s())?.name, "warm-up 2")
        XCTAssertEqual(lib.add(name: "Warm-up", settings: s())?.name, "Warm-up 3")
        let long = lib.add(name: String(repeating: "x", count: 100), settings: s())!
        XCTAssertEqual(long.name.count, Preset.maxNameLength)
        let long2 = lib.add(name: String(repeating: "x", count: 100), settings: s())!
        XCTAssertEqual(long2.name.count, Preset.maxNameLength)
        XCTAssertNotEqual(long.name, long2.name)
    }

    func testVolumeIsNotStoredAndNotChangedOnLoad() {
        var lib = PresetLibrary()
        var loud = s(); loud.setVolume(0.1)
        let p = lib.add(name: "A", settings: loud)!
        XCTAssertEqual(p.settings.volume, MetronomeSettings.default.volume)
        var current = s(60); current.setVolume(0.33)
        let loaded = current.replacingAllButVolume(with: p.settings)
        XCTAssertEqual(loaded.bpm, 100)
        XCTAssertEqual(loaded.volume, 0.33)
    }

    func testLoadReplacesEverythingElse() {
        var saved = MetronomeSettings(bpm: 72, beatsPerBar: 3, subdivision: .eighth, sound: .cowbell)
        saved.setStrength(.muted, forBeat: 2)
        saved.practice = PracticeSettings(countInBars: 1, speedTrainer: SpeedTrainer())
        var lib = PresetLibrary()
        let p = lib.add(name: "X", settings: saved)!
        let result = MetronomeSettings(bpm: 150, polyrhythm: PolyrhythmSettings()).replacingAllButVolume(with: p.settings)
        XCTAssertNil(result.polyrhythm)
        XCTAssertTrue(result.hasSameSettingsIgnoringVolume(as: saved))
    }

    func testRenameRules() {
        var lib = PresetLibrary()
        let a = lib.add(name: "A", settings: s())!
        let b = lib.add(name: "B", settings: s())!
        XCTAssertFalse(lib.rename(a.id, to: "   "))
        XCTAssertFalse(lib.rename(UUID(), to: "Z"))
        XCTAssertTrue(lib.rename(a.id, to: "A"))              // own name is fine
        XCTAssertTrue(lib.rename(b.id, to: "a"))              // clashes with A
        XCTAssertEqual(lib.preset(withID: b.id)?.name, "a 2")
    }

    func testUpdateAndDelete() {
        var lib = PresetLibrary()
        let p = lib.add(name: "A", settings: s(80))!
        XCTAssertTrue(lib.update(p.id, with: s(140)))
        XCTAssertEqual(lib.preset(withID: p.id)?.settings.bpm, 140)
        XCTAssertFalse(lib.update(UUID(), with: s()))
        XCTAssertTrue(lib.delete(p.id))
        XCTAssertFalse(lib.delete(p.id))
        XCTAssertTrue(lib.presets.isEmpty)
    }

    func testLimit() {
        var lib = PresetLibrary()
        for i in 0..<PresetLibrary.maxPresets { XCTAssertNotNil(lib.add(name: "P\(i)", settings: s())) }
        XCTAssertTrue(lib.isFull)
        XCTAssertNil(lib.add(name: "one more", settings: s()))
        XCTAssertEqual(lib.presets.count, PresetLibrary.maxPresets)
    }

    func testMove() {
        var lib = PresetLibrary()
        for n in ["A", "B", "C", "D"] { lib.add(name: n, settings: s()) }
        lib.move(fromOffsets: IndexSet(integer: 0), toOffset: 3)      // A after C
        XCTAssertEqual(lib.presets.map(\.name), ["B", "C", "A", "D"])
        lib.move(fromOffsets: IndexSet(integer: 3), toOffset: 0)      // D to front
        XCTAssertEqual(lib.presets.map(\.name), ["D", "B", "C", "A"])
        lib.move(fromOffsets: IndexSet(integer: 99), toOffset: 0)     // ignored
        XCTAssertEqual(lib.presets.count, 4)
    }

    func testRoundTrip() {
        var lib = PresetLibrary()
        var set = MetronomeSettings(bpm: 88, beatsPerBar: 6, beatUnit: 8, sound: .woodBlock)
        set.practice = PracticeSettings(silentBars: SilentBars())
        lib.add(name: "Waltz-ish", settings: set)
        lib.add(name: "Poly", settings: MetronomeSettings(bpm: 70, polyrhythm: PolyrhythmSettings(a: 5, b: 7)))
        XCTAssertEqual(PresetLibrary.decode(from: lib.encoded()), lib)
    }

    func testCorruptDataGivesEmptyLibrary() {
        XCTAssertTrue(PresetLibrary.decode(from: nil).presets.isEmpty)
        XCTAssertTrue(PresetLibrary.decode(from: Data("not json".utf8)).presets.isEmpty)
        XCTAssertTrue(PresetLibrary.decode(from: Data(#"{"a":1}"#.utf8)).presets.isEmpty)
    }

    func testOneDamagedEntryDoesNotLoseTheOthers() {
        var lib = PresetLibrary()
        lib.add(name: "Keep 1", settings: s(70))
        lib.add(name: "Keep 2", settings: s(80))
        var array = try! JSONSerialization.jsonObject(with: lib.encoded()!) as! [Any]
        array.insert(["id": "not-a-uuid", "name": 5], at: 1)
        array.append("garbage")
        let data = try! JSONSerialization.data(withJSONObject: array)
        XCTAssertEqual(PresetLibrary.decode(from: data).presets.map(\.name), ["Keep 1", "Keep 2"])
    }

    func testDuplicateIDsAndBlankNamesAreDroppedOnLoad() {
        var lib = PresetLibrary()
        let p = lib.add(name: "A", settings: s())!
        var array = try! JSONSerialization.jsonObject(with: lib.encoded()!) as! [[String: Any]]
        array.append(array[0])                                // same id twice
        var blank = array[0]; blank["id"] = UUID().uuidString; blank["name"] = "   "
        array.append(blank)
        let data = try! JSONSerialization.data(withJSONObject: array)
        let loaded = PresetLibrary.decode(from: data)
        XCTAssertEqual(loaded.presets.map(\.id), [p.id])
    }

    func testSummaryAndChangedDetection() {
        var set = MetronomeSettings(bpm: 100, subdivision: .eighth, sound: .woodBlock)
        set.practice = PracticeSettings(countInBars: 2, speedTrainer: SpeedTrainer())
        var lib = PresetLibrary()
        let p = lib.add(name: "S", settings: set)!
        XCTAssertEqual(p.summary, "100 BPM · 4/4 · eighths · Wood block · trainer · count-in")
        XCTAssertTrue(set.hasSameSettingsIgnoringVolume(as: p.settings))
        var changed = set; changed.setBPM(101)
        XCTAssertFalse(changed.hasSameSettingsIgnoringVolume(as: p.settings))
        let poly = lib.add(name: "P", settings: MetronomeSettings(bpm: 60, polyrhythm: PolyrhythmSettings(a: 3, b: 4)))!
        XCTAssertEqual(poly.summary, "3:4 · 60 BPM · Classic")
    }
}
