import SwiftUI
import MetronomeCore

/// The main screen: pick a tempo, press start. Everything else lives under More.
struct MainView: View {
    @EnvironmentObject var model: MetronomeViewModel
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showMore = false
    @State private var showPresets = false
    @State private var showTypeBPM = false
    @State private var typedBPM = ""

    var body: some View {
        GeometryReader { geo in
            // Shrink the knob a little on short screens so nothing is cut off.
            let scale = min(1, max(0.7, (geo.size.height - 330) / 400))
            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 8)
                BeatDots(count: model.dotCount, active: model.activeBeat, isPlaying: model.isPlaying)
                    .frame(height: 20)
                Spacer(minLength: 8)
                tempoRow
                Spacer(minLength: 8)
                KnobView(
                    bpm: model.displayBPM,
                    isPlaying: model.isPlaying,
                    onBPMChange: { model.setBPM($0) },
                    onNudge: { model.nudge($0) },
                    onToggle: { model.toggle() },
                    pulse: model.beatPulse,
                    pulseIsAccent: model.pulseIsAccent)
                    .scaleEffect(scale)
                    .frame(width: KnobView.size.width * scale, height: KnobView.size.height * scale)
                Spacer(minLength: 8)
                tapPill
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(AppBackground())
        .foregroundStyle(theme.text)
        .sheet(isPresented: $showPresets) {
            PresetPickerView().environmentObject(model).themed()
        }
        .sheet(isPresented: $showMore) {
            MoreView().environmentObject(model).themed()
        }
        .alert("Set tempo", isPresented: $showTypeBPM) {
            TextField("BPM", text: $typedBPM).keyboardType(.numberPad)
            Button("Set") { if let v = Double(typedBPM) { model.setBPM(v) } }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Enter a tempo from 20 to 300") }
        .alert("Audio problem", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(model.errorMessage ?? "") }
    }

    // MARK: Pieces

    private var topBar: some View {
        HStack {
            Button { showMore = true } label: {
                ZStack {
                    SoftRaised(shape: Circle())
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(theme.icon)
                }
                .frame(width: 44, height: 44)
            }
            .buttonStyle(SoftPressStyle())
            .accessibilityLabel("More options")

            Spacer()
            if model.presets.presets.isEmpty {
                Text("METRONOME")
                    .capsLabel(size: 11, tracking: 3.7)
                    .foregroundStyle(theme.label)
                    .accessibilityAddTraits(.isHeader)
            } else {
                PresetChip { showPresets = true }
                    .frame(maxWidth: 170)
            }
            Spacer()

            Button { showMore = true } label: {
                ZStack {
                    SoftRaised(shape: Capsule())
                    Text("\(model.settings.beatsPerBar)/\(model.settings.beatUnit)")
                        .font(AppFont.body(14))
                        .foregroundStyle(theme.text)
                        .padding(.horizontal, 12)
                }
                .frame(minWidth: 44, minHeight: 44)
                .fixedSize()
            }
            .buttonStyle(SoftPressStyle())
            .accessibilityLabel("Time signature \(model.settings.beatsPerBar) over \(model.settings.beatUnit). Opens more options.")
        }
        .frame(height: 48)
    }

    private var tempoRow: some View {
        HStack {
            RepeatButton(systemImage: "minus", accessibilityLabel: "Slower", size: 52) { model.nudge(-1) }
            Spacer(minLength: 4)
            VStack(spacing: 6) {
                Button {
                    typedBPM = String(Int(model.settings.bpm))
                    showTypeBPM = true
                } label: {
                    Text("\(Int(model.displayBPM))")
                        .font(AppFont.bpm(112))
                        .monospacedDigit()
                        .tracking(-3)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(theme.text)
                        .contentTransition(.numericText())
                        .animation(motion(.easeOut(duration: 0.18), reduceMotion: reduceMotion), value: Int(model.displayBPM))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Tempo \(Int(model.displayBPM)) beats per minute")
                .accessibilityHint("Double tap to type a value")

                Text("BPM · \(model.settings.marking.rawValue.uppercased())")
                    .capsLabel(size: 11, tracking: 3.3)
                    .foregroundStyle(theme.label)
                    .accessibilityHidden(true)
            }
            Spacer(minLength: 4)
            RepeatButton(systemImage: "plus", accessibilityLabel: "Faster", size: 52) { model.nudge(1) }
        }
    }

    private var tapPill: some View {
        Button { model.tap() } label: {
            ZStack {
                SoftRaised(shape: Capsule())
                Text("TAP TEMPO")
                    .capsLabel(size: 12, tracking: 3.4)
                    .foregroundStyle(theme.text)
                    .padding(.horizontal, 34)
            }
            .frame(height: 52)
            .fixedSize()
        }
        .buttonStyle(SoftPressStyle())
        .accessibilityLabel("Tap tempo")
        .accessibilityHint("Tap repeatedly in rhythm to set the tempo")
    }
}

/// One dot per beat. The active beat glows orange.
struct BeatDots: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let count: Int
    let active: Int?
    let isPlaying: Bool

    var body: some View {
        let big = count <= 8
        HStack(spacing: big ? 16 : 8) {
            ForEach(0..<count, id: \.self) { i in
                let on = isPlaying && active == i
                ZStack {
                    if on {
                        Circle()
                            .fill(AppTheme.accent)
                            .frame(width: big ? 12 : 9, height: big ? 12 : 9)
                            .shadow(color: AppTheme.accent.opacity(0.55), radius: 6)
                    } else {
                        Circle()
                            .fill(theme.dimDot)
                            .frame(width: big ? 8 : 6, height: big ? 8 : 6)
                    }
                }
                .frame(width: 14, height: 14)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.06), value: active)
        .accessibilityHidden(true)
    }
}
