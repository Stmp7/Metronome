import SwiftUI
import MetronomeCore

/// The main screen. One dominant action (Start/Stop), then tempo, then everything else.
struct MainView: View {
    @EnvironmentObject var model: MetronomeViewModel
    @State private var showMore = false
    @State private var showTypeBPM = false
    @State private var typedBPM = ""

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Spacer(minLength: 8)
            tempoDisplay
            tempoControls
            Spacer(minLength: 8)
            BeatLights(count: model.settings.beatsPerBar, active: model.activeBeat)
                .frame(height: 28)
                .padding(.bottom, 24)
            startButton
            tapButton
                .padding(.top, 16)
                .padding(.bottom, 24)
        }
        .padding(.horizontal, 24)
        .background(Color.black.ignoresSafeArea())
        .sheet(isPresented: $showMore) { MoreView().environmentObject(model) }
        .alert("Set tempo", isPresented: $showTypeBPM) {
            TextField("BPM", text: $typedBPM).keyboardType(.numberPad)
            Button("Set") { if let v = Double(typedBPM) { model.settings.setBPM(v) } }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Enter a tempo from 20 to 300") }
        .alert("Audio problem", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(model.errorMessage ?? "") }
    }

    private var topBar: some View {
        HStack {
            Spacer()
            Button { showMore = true } label: {
                Label("More", systemImage: "slider.horizontal.3")
                    .labelStyle(.titleAndIcon)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(10)
            }
            .accessibilityLabel("More options")
        }
    }

    private var tempoDisplay: some View {
        VStack(spacing: 4) {
            Button {
                typedBPM = String(Int(model.settings.bpm))
                showTypeBPM = true
            } label: {
                Text("\(Int(model.settings.bpm))")
                    .font(.system(size: 96, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.6)
            }
            .accessibilityLabel("Tempo \(Int(model.settings.bpm)) beats per minute. Double tap to type a value.")
            Text("BPM · \(model.settings.marking.rawValue)")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
    }

    private var tempoControls: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                StepButton(symbol: "minus", label: "Slower") { model.nudge(-1) }
                Slider(
                    value: Binding(get: { model.settings.bpm }, set: { model.settings.setBPM($0.rounded()) }),
                    in: Tempo.range, step: 1
                )
                .tint(.orange)
                .accessibilityLabel("Tempo")
                StepButton(symbol: "plus", label: "Faster") { model.nudge(1) }
            }
        }
        .padding(.top, 8)
    }

    private var startButton: some View {
        Button { model.toggle() } label: {
            Image(systemName: model.isPlaying ? "stop.fill" : "play.fill")
                .font(.system(size: 56, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 168, height: 168)
                .background(Circle().fill(model.isPlaying ? Color.red : Color.orange))
        }
        .accessibilityLabel(model.isPlaying ? "Stop" : "Start")
    }

    private var tapButton: some View {
        Button { model.tap() } label: {
            Text("Tap tempo")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.12)))
        }
        .accessibilityHint("Tap repeatedly in rhythm to set the tempo")
    }
}

private struct StepButton: View {
    let symbol: String
    let label: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Circle().fill(Color.white.opacity(0.12)))
        }
        .accessibilityLabel(label)
    }
}

struct BeatLights: View {
    let count: Int
    let active: Int?

    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<count, id: \.self) { i in
                Circle()
                    .fill(active == i ? (i == 0 ? Color.orange : Color.white) : Color.white.opacity(0.18))
                    .frame(width: 18, height: 18)
            }
        }
        .accessibilityHidden(true)
    }
}
