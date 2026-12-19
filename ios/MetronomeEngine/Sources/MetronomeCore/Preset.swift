import Foundation

extension ClickSound {
    public var displayName: String {
        switch self {
        case .classic: return "Classic"
        case .woodBlock: return "Wood block"
        case .hiHat: return "Hi-hat"
        case .cowbell: return "Cowbell"
        }
    }
}

extension MetronomeSettings {
    /// A default name for a new preset, for example "100 BPM · 4/4" or "3:4 · 100 BPM".
    public var suggestedPresetName: String {
        let bpmText = "\(Int(bpm)) BPM"
        if let p = polyrhythm { return "\(p.a):\(p.b) · \(bpmText)" }
        return "\(bpmText) · \(beatsPerBar)/\(beatUnit)"
    }

    /// Returns these settings with everything replaced by `other` except volume,
    /// which belongs to the device and is not part of a preset.
    public func replacingAllButVolume(with other: MetronomeSettings) -> MetronomeSettings {
        var result = other
        result.setVolume(volume)
        return result
    }

    /// Same settings, ignoring volume. Used to tell whether a loaded preset has been changed.
    public func hasSameSettingsIgnoringVolume(as other: MetronomeSettings) -> Bool {
        var a = self, b = other
        a.setVolume(0)
        b.setVolume(0)
        return a == b
    }
}

/// A named snapshot of the settings. Volume is not stored.
public struct Preset: Codable, Equatable, Identifiable, Sendable {
    public static let maxNameLength = 40

    public let id: UUID
    public fileprivate(set) var name: String
    public fileprivate(set) var settings: MetronomeSettings
    public let createdAt: Date
    public fileprivate(set) var updatedAt: Date

    fileprivate init(id: UUID, name: String, settings: MetronomeSettings, now: Date) {
        self.id = id
        self.name = name
        self.settings = Preset.normalized(settings)
        self.createdAt = now
        self.updatedAt = now
    }

    fileprivate static func normalized(_ s: MetronomeSettings) -> MetronomeSettings {
        var n = s
        n.setVolume(MetronomeSettings.default.volume)
        return n
    }

    /// One line describing what the preset does, for lists.
    public var summary: String {
        let s = settings
        var parts: [String] = []
        if let p = s.polyrhythm {
            parts.append("\(p.a):\(p.b)")
            parts.append("\(Int(s.bpm)) BPM")
        } else {
            parts.append("\(Int(s.bpm)) BPM")
            parts.append("\(s.beatsPerBar)/\(s.beatUnit)")
            switch s.subdivision {
            case .quarter: break
            case .eighth: parts.append("eighths")
            case .triplet: parts.append("triplets")
            case .sixteenth: parts.append("sixteenths")
            }
        }
        parts.append(s.sound.displayName)
        if s.practice.speedTrainer != nil { parts.append("trainer") }
        if s.practice.silentBars != nil { parts.append("silent bars") }
        if s.practice.countInBars > 0 { parts.append("count-in") }
        return parts.joined(separator: " · ")
    }
}

/// The user's presets: naming rules, limits, ordering and safe loading.
public struct PresetLibrary: Codable, Equatable, Sendable {
    public static let maxPresets = 50

    public private(set) var presets: [Preset]

    public init(presets: [Preset] = []) { self.presets = Array(presets.prefix(Self.maxPresets)) }

    public var isFull: Bool { presets.count >= Self.maxPresets }

    public func preset(withID id: UUID) -> Preset? { presets.first { $0.id == id } }

    /// Trims, limits the length, and returns nil if nothing is left.
    public static func cleaned(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(Preset.maxNameLength))
    }

    /// Saves a new preset. A blank name gets a suggested one; a name already in use
    /// gets " 2", " 3" and so on. Returns nil when the library is full.
    @discardableResult
    public mutating func add(name: String?, settings: MetronomeSettings, now: Date = Date(), id: UUID = UUID()) -> Preset? {
        guard !isFull else { return nil }
        let base = name.flatMap(Self.cleaned) ?? settings.suggestedPresetName
        let preset = Preset(id: id, name: uniqueName(base, excluding: nil), settings: settings, now: now)
        presets.append(preset)
        return preset
    }

    /// Returns false if the preset does not exist or the name is blank.
    @discardableResult
    public mutating func rename(_ id: UUID, to name: String, now: Date = Date()) -> Bool {
        guard let i = presets.firstIndex(where: { $0.id == id }), let cleaned = Self.cleaned(name) else { return false }
        presets[i].name = uniqueName(cleaned, excluding: id)
        presets[i].updatedAt = now
        return true
    }

    /// Overwrites a preset's settings with new ones.
    @discardableResult
    public mutating func update(_ id: UUID, with settings: MetronomeSettings, now: Date = Date()) -> Bool {
        guard let i = presets.firstIndex(where: { $0.id == id }) else { return false }
        presets[i].settings = Preset.normalized(settings)
        presets[i].updatedAt = now
        return true
    }

    @discardableResult
    public mutating func delete(_ id: UUID) -> Bool {
        guard let i = presets.firstIndex(where: { $0.id == id }) else { return false }
        presets.remove(at: i)
        return true
    }

    /// Same behavior as SwiftUI's `move(fromOffsets:toOffset:)`.
    public mutating func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moving = source.filter { presets.indices.contains($0) }.map { presets[$0] }
        guard !moving.isEmpty else { return }
        let before = source.filter { $0 < destination }.count
        for i in source.sorted(by: >) where presets.indices.contains(i) { presets.remove(at: i) }
        let target = min(max(destination - before, 0), presets.count)
        presets.insert(contentsOf: moving, at: target)
    }

    private func uniqueName(_ base: String, excluding id: UUID?) -> String {
        let taken = Set(presets.filter { $0.id != id }.map { $0.name.lowercased() })
        guard taken.contains(base.lowercased()) else { return base }
        var n = 2
        while true {
            let suffix = " \(n)"
            let candidate = String(base.prefix(Preset.maxNameLength - suffix.count)) + suffix
            if !taken.contains(candidate.lowercased()) { return candidate }
            n += 1
        }
    }

    // MARK: - Persistence

    /// Decodes saved presets, skipping any entry that is damaged and falling back to
    /// an empty library if the data is missing or unreadable.
    public static func decode(from data: Data?) -> PresetLibrary {
        guard let data, let lossy = try? JSONDecoder().decode(Lossy.self, from: data) else { return PresetLibrary() }
        var seen = Set<UUID>()
        let valid = lossy.items.compactMap { $0 }.filter { p in
            guard seen.insert(p.id).inserted else { return false }
            return Self.cleaned(p.name) != nil
        }
        return PresetLibrary(presets: valid)
    }

    public func encoded() -> Data? { try? JSONEncoder().encode(Lossy(items: presets)) }

    private struct Lossy: Codable {
        let items: [Preset?]
        init(items: [Preset]) { self.items = items }
        private struct Box: Decodable {
            let value: Preset?
            init(from decoder: Decoder) throws { value = try? Preset(from: decoder) }
        }
        init(from decoder: Decoder) throws {
            var c = try decoder.unkeyedContainer()
            var out: [Preset?] = []
            while !c.isAtEnd { out.append((try c.decode(Box.self)).value) }
            items = out
        }
        func encode(to encoder: Encoder) throws {
            var c = encoder.unkeyedContainer()
            for p in items { if let p { try c.encode(p) } }
        }
    }
}
