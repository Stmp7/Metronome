import SwiftUI
import MetronomeCore

/// Everything beyond "pick a tempo and press start". Opened from the main screen.
struct MoreView: View {
    @EnvironmentObject var model: MetronomeViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @State private var advancedOpen = false
    @State private var showPresetList = false

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    presetsSection
                    rhythmSection
                    practiceSection
                    advancedSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 32)
            }
        }
        .foregroundStyle(theme.text)
        .background(AppBackground())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(theme.bgMid)
    }

    private var header: some View {
        HStack {
            Text("More")
                .font(AppFont.body(22, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button("Done") { dismiss() }
                .font(AppFont.body(16))
                .foregroundStyle(AppTheme.accent)
                .frame(minWidth: 44, minHeight: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
    }

    // MARK: Presets

    private var presetsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("Presets")
            Card {
                SavePresetRow()
                if !model.presets.presets.isEmpty {
                    Divider2()
                    Button { showPresetList = true } label: {
                        HStack {
                            RowLabel("Your presets")
                            Spacer()
                            Text("\(model.presets.presets.count)")
                                .font(AppFont.body(15))
                                .foregroundStyle(theme.label)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(theme.label)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens your saved presets")
                }
            }
        }
        .sheet(isPresented: $showPresetList) {
            PresetPickerView().environmentObject(model).themed()
        }
    }

    // MARK: Rhythm

    private var rhythmSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("Rhythm")
            Card {
                StepperRow(
                    title: "Beats per bar",
                    value: "\(model.settings.beatsPerBar)",
                    canDecrease: model.settings.beatsPerBar > 1,
                    canIncrease: model.settings.beatsPerBar < 12,
                    onMinus: { model.setBeatsPerBar(model.settings.beatsPerBar - 1) },
                    onPlus: { model.setBeatsPerBar(model.settings.beatsPerBar + 1) })
                Divider2()
                VStack(alignment: .leading, spacing: 10) {
                    RowLabel("Clicks per beat")
                    SegmentedChoice(
                        options: Subdivision.allCases,
                        selection: model.settings.subdivision,
                        title: { String($0.rawValue) },
                        accessibilityTitle: Self.subdivisionName,
                        onSelect: { model.setSubdivision($0) })
                }
                Divider2()
                VStack(alignment: .leading, spacing: 10) {
                    RowLabel("Accents")
                    AccentStrip(
                        strengths: model.settings.effectiveAccents,
                        activeBeat: model.isPlaying ? model.activeBeat : nil,
                        onTap: { model.cycleStrength(beat: $0) })
                    Text("Tap a beat to change it: accent, normal, muted.")
                        .font(AppFont.body(12, weight: .regular))
                        .foregroundStyle(theme.label)
                }
                Divider2()
                VStack(alignment: .leading, spacing: 10) {
                    RowLabel("Sound")
                    SegmentedChoice(
                        options: ClickSound.allCases,
                        selection: model.settings.sound,
                        title: { Self.soundName($0) },
                        accessibilityTitle: { Self.soundName($0) },
                        onSelect: { model.setSound($0) })
                }
                Divider2()
                VStack(alignment: .leading, spacing: 6) {
                    RowLabel("Volume")
                    HStack(spacing: 10) {
                        Image(systemName: "speaker.fill").foregroundStyle(theme.label)
                        Slider(value: Binding(get: { model.settings.volume }, set: { model.setVolume($0) }), in: 0...1)
                            .tint(AppTheme.accent)
                            .accessibilityLabel("Volume")
                        Image(systemName: "speaker.wave.3.fill").foregroundStyle(theme.label)
                    }
                }
                Divider2()
                ToggleRow(title: "Feel the beat",
                          subtitle: "A tap on every beat. Handy with the phone in a pocket or on a stand",
                          isOn: Binding(get: { model.settings.beatHaptics }, set: { model.setBeatHaptics($0) }))
            }
        }
    }

    // MARK: Practice

    private var practiceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("Practice")
            Card {
                StepperRow(
                    title: "Count-in",
                    value: model.settings.practice.countInBars == 0 ? "Off" : "\(model.settings.practice.countInBars) bar\(model.settings.practice.countInBars == 1 ? "" : "s")",
                    canDecrease: model.settings.practice.countInBars > 0,
                    canIncrease: model.settings.practice.countInBars < 4,
                    onMinus: { model.setCountIn(model.settings.practice.countInBars - 1) },
                    onPlus: { model.setCountIn(model.settings.practice.countInBars + 1) })
                Divider2()
                speedTrainerRows
                Divider2()
                silentBarsRows
            }
        }
    }

    @ViewBuilder private var speedTrainerRows: some View {
        let trainer = model.settings.practice.speedTrainer
        ToggleRow(title: "Speed trainer", subtitle: "Change tempo every few bars",
                  isOn: Binding(get: { model.settings.practice.speedTrainer != nil },
                                set: { model.setSpeedTrainerEnabled($0) }))
        if let t = trainer {
            StepperRow(
                title: "Change by",
                value: "\(t.incrementBPM >= 0 ? "+" : "")\(Int(t.incrementBPM)) BPM",
                canDecrease: t.incrementBPM > -50, canIncrease: t.incrementBPM < 50,
                onMinus: { model.updateSpeedTrainer(increment: t.incrementBPM - (t.incrementBPM == 1 ? 2 : 1)) },
                onPlus: { model.updateSpeedTrainer(increment: t.incrementBPM + (t.incrementBPM == -1 ? 2 : 1)) })
            StepperRow(
                title: "Every",
                value: "\(t.everyBars) bar\(t.everyBars == 1 ? "" : "s")",
                canDecrease: t.everyBars > 1, canIncrease: t.everyBars < 64,
                onMinus: { model.updateSpeedTrainer(everyBars: t.everyBars - 1) },
                onPlus: { model.updateSpeedTrainer(everyBars: t.everyBars + 1) })
            StepperRow(
                title: "Stop at",
                value: "\(Int(t.limitBPM)) BPM",
                canDecrease: t.limitBPM > Tempo.range.lowerBound,
                canIncrease: t.limitBPM < Tempo.range.upperBound,
                onMinus: { model.updateSpeedTrainer(limit: t.limitBPM - 5) },
                onPlus: { model.updateSpeedTrainer(limit: t.limitBPM + 5) })
        }
    }

    @ViewBuilder private var silentBarsRows: some View {
        let silent = model.settings.practice.silentBars
        ToggleRow(title: "Silent bars", subtitle: "Play some bars, then mute some",
                  isOn: Binding(get: { model.settings.practice.silentBars != nil },
                                set: { model.setSilentBarsEnabled($0) }))
        if let s = silent {
            StepperRow(
                title: "Play",
                value: "\(s.playBars) bar\(s.playBars == 1 ? "" : "s")",
                canDecrease: s.playBars > 1, canIncrease: s.playBars < 64,
                onMinus: { model.updateSilentBars(play: s.playBars - 1) },
                onPlus: { model.updateSilentBars(play: s.playBars + 1) })
            StepperRow(
                title: "Silent",
                value: "\(s.silentBars) bar\(s.silentBars == 1 ? "" : "s")",
                canDecrease: s.silentBars > 1, canIncrease: s.silentBars < 64,
                onMinus: { model.updateSilentBars(silent: s.silentBars - 1) },
                onPlus: { model.updateSilentBars(silent: s.silentBars + 1) })
        }
    }

    // MARK: Advanced

    private var advancedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Card {
                DisclosureGroup(isExpanded: $advancedOpen) {
                    VStack(alignment: .leading, spacing: 12) {
                        ToggleRow(title: "Polyrhythm",
                                  subtitle: "Two beats against each other, like 3 against 4",
                                  isOn: Binding(get: { model.settings.polyrhythm != nil },
                                                set: { model.setPolyrhythmEnabled($0) }))
                        if let p = model.settings.polyrhythm {
                            StepperRow(
                                title: "Low layer",
                                value: "\(p.a)",
                                canDecrease: p.a > 1, canIncrease: p.a < 16,
                                onMinus: { model.updatePolyrhythm(a: p.a - 1) },
                                onPlus: { model.updatePolyrhythm(a: p.a + 1) })
                            StepperRow(
                                title: "Against",
                                value: "\(p.b)",
                                canDecrease: p.b > 1, canIncrease: p.b < 16,
                                onMinus: { model.updatePolyrhythm(b: p.b - 1) },
                                onPlus: { model.updatePolyrhythm(b: p.b + 1) })
                            Text("Plays \(p.a) against \(p.b). Time signature, subdivisions and practice tools are paused while this is on.")
                                .font(AppFont.body(12, weight: .regular))
                                .foregroundStyle(theme.label)
                        }
                    }
                    .padding(.top, 12)
                } label: {
                    Text("ADVANCED")
                        .capsLabel(size: 11, tracking: 3)
                        .foregroundStyle(theme.label)
                }
                .tint(theme.label)
            }
        }
    }

    // MARK: Names

    static func subdivisionName(_ s: Subdivision) -> String {
        switch s {
        case .quarter: return "1 click per beat"
        case .eighth: return "2 clicks per beat, eighths"
        case .triplet: return "3 clicks per beat, triplets"
        case .sixteenth: return "4 clicks per beat, sixteenths"
        }
    }

    static func soundName(_ s: ClickSound) -> String {
        switch s {
        case .classic: return "Classic"
        case .woodBlock: return "Wood"
        case .hiHat: return "Hi-hat"
        case .cowbell: return "Cowbell"
        }
    }
}

// MARK: - Building blocks

private struct SectionTitle: View {
    @Environment(\.theme) private var theme
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .capsLabel(size: 11, tracking: 3)
            .foregroundStyle(theme.label)
            .padding(.leading, 6)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct RowLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(AppFont.body(16, weight: .medium))
    }
}

private struct Divider2: View {
    @Environment(\.theme) private var theme
    var body: some View {
        Rectangle().fill(theme.label.opacity(0.18)).frame(height: 1)
    }
}

private struct Card<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 14) { content }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SoftRaised(shape: RoundedRectangle(cornerRadius: 22, style: .continuous)))
    }
}

private struct SmallRoundButton: View {
    @Environment(\.theme) private var theme
    let systemImage: String
    let label: String
    let enabled: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                SoftRaised(shape: Circle())
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(enabled ? theme.icon : theme.dimDot)
            }
            .frame(width: 38, height: 38)
            .frame(width: 44, height: 44)
            .contentShape(Circle())
        }
        .buttonStyle(SoftPressStyle())
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}

private struct StepperRow: View {
    @Environment(\.theme) private var theme
    let title: String
    let value: String
    let canDecrease: Bool
    let canIncrease: Bool
    let onMinus: () -> Void
    let onPlus: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            RowLabel(title)
            Spacer(minLength: 8)
            SmallRoundButton(systemImage: "minus", label: "Decrease \(title)", enabled: canDecrease, action: onMinus)
            Text(value)
                .font(AppFont.body(15))
                .monospacedDigit()
                .frame(minWidth: 64)
                .accessibilityLabel("\(title): \(value)")
            SmallRoundButton(systemImage: "plus", label: "Increase \(title)", enabled: canIncrease, action: onPlus)
        }
    }
}

private struct ToggleRow: View {
    @Environment(\.theme) private var theme
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                RowLabel(title)
                Text(subtitle)
                    .font(AppFont.body(12, weight: .regular))
                    .foregroundStyle(theme.label)
            }
        }
        .tint(AppTheme.accent)
    }
}

/// A row of soft pill choices; the selected one is pressed in and tinted orange.
private struct SegmentedChoice<T: Hashable>: View {
    @Environment(\.theme) private var theme
    let options: [T]
    let selection: T
    let title: (T) -> String
    let accessibilityTitle: (T) -> String
    let onSelect: (T) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(options, id: \.self) { option in
                let selected = option == selection
                Button { onSelect(option) } label: {
                    ZStack {
                        if selected {
                            SoftInset(shape: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        } else {
                            SoftRaised(shape: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        Text(title(option))
                            .font(AppFont.body(14))
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)
                            .foregroundStyle(selected ? AppTheme.accent : theme.text)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(SoftPressStyle())
                .accessibilityLabel(accessibilityTitle(option))
                .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            }
        }
    }
}

/// One pad per beat. Tap cycles accent -> normal -> muted.
private struct AccentStrip: View {
    @Environment(\.theme) private var theme
    let strengths: [BeatStrength]
    let activeBeat: Int?
    let onTap: (Int) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 38, maximum: 56), spacing: 8)], spacing: 8) {
            ForEach(Array(strengths.enumerated()), id: \.offset) { index, strength in
                Button { onTap(index) } label: {
                    pad(index: index, strength: strength)
                }
                .buttonStyle(SoftPressStyle())
                .accessibilityLabel("Beat \(index + 1), \(Self.name(strength))")
                .accessibilityHint("Double tap to change")
            }
        }
    }

    @ViewBuilder private func pad(index: Int, strength: BeatStrength) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        ZStack {
            switch strength {
            case .accent:
                shape.fill(LinearGradient(colors: [AppTheme.accentLight, AppTheme.accent],
                                          startPoint: .top, endPoint: .bottom))
                    .shadow(color: AppTheme.accent.opacity(0.4), radius: 6, y: 3)
                Text("\(index + 1)").font(AppFont.body(14, weight: .bold)).foregroundStyle(Color.white)
            case .normal:
                SoftRaised(shape: shape)
                Text("\(index + 1)").font(AppFont.body(14)).foregroundStyle(theme.text)
            case .muted:
                SoftInset(shape: shape)
                Text("\(index + 1)")
                    .strikethrough(true, color: theme.dimDot)
                    .font(AppFont.body(14, weight: .regular))
                    .foregroundStyle(theme.dimDot)
            }
            if activeBeat == index {
                shape.stroke(AppTheme.accent, lineWidth: 2)
            }
        }
        .frame(height: 44)
        .frame(minWidth: 38)
    }

    static func name(_ s: BeatStrength) -> String {
        switch s {
        case .accent: return "accent"
        case .normal: return "normal"
        case .muted: return "muted"
        }
    }
}
