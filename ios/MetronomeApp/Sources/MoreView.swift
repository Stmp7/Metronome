import SwiftUI
import MetronomeCore

/// Advanced options. Kept out of the main screen so beginners never need to see them.
struct MoreView: View {
    @EnvironmentObject var model: MetronomeViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Rhythm") {
                    Stepper(
                        "Beats per bar: \(model.settings.beatsPerBar)",
                        value: Binding(
                            get: { model.settings.beatsPerBar },
                            set: { model.settings.setBeatsPerBar($0) }),
                        in: 1...12)
                    Picker("Clicks per beat", selection: $model.settings.subdivision) {
                        Text("1 (quarter)").tag(Subdivision.quarter)
                        Text("2 (eighths)").tag(Subdivision.eighth)
                        Text("3 (triplets)").tag(Subdivision.triplet)
                        Text("4 (sixteenths)").tag(Subdivision.sixteenth)
                    }
                }
                Section {
                    Text("Coming soon: speed trainer, silent bars, sounds.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("More")
            .toolbar { Button("Done") { dismiss() } }
        }
        .presentationDetents([.medium])
    }
}
