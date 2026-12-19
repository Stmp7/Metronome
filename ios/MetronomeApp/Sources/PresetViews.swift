import SwiftUI
import MetronomeCore

/// The small chip that replaces the wordmark in the top bar once at least one preset exists.
struct PresetChip: View {
    @EnvironmentObject var model: MetronomeViewModel
    @Environment(\.theme) private var theme
    let action: () -> Void

    private var title: String { model.activePreset?.name ?? "Presets" }

    var body: some View {
        Button(action: action) {
            ZStack {
                SoftRaised(shape: Capsule())
                HStack(spacing: 6) {
                    if model.activePresetIsModified {
                        Circle().fill(AppTheme.accent).frame(width: 6, height: 6)
                    }
                    Text(title)
                        .font(AppFont.body(13))
                        .foregroundStyle(theme.text)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(theme.label)
                }
                .padding(.horizontal, 14)
            }
            .frame(minHeight: 44)
            .fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(SoftPressStyle())
        .accessibilityLabel("Preset: \(title)\(model.activePresetIsModified ? ", changed" : ""). Opens your presets.")
    }
}

/// One row that saves the current settings as a preset. The name is pre-filled.
struct SavePresetRow: View {
    @EnvironmentObject var model: MetronomeViewModel
    @Environment(\.theme) private var theme
    var title = "Save current settings as preset"
    @State private var showAlert = false
    @State private var name = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                name = model.settings.suggestedPresetName
                showAlert = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(model.presets.isFull ? theme.dimDot : AppTheme.accent)
                    Text(title)
                        .font(AppFont.body(16, weight: .medium))
                        .foregroundStyle(theme.text)
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(model.presets.isFull)

            if model.presets.isFull {
                Text("You have \(PresetLibrary.maxPresets) presets, the most allowed. Delete one to save another.")
                    .font(AppFont.body(12, weight: .regular))
                    .foregroundStyle(theme.label)
            }
        }
        .alert("Save preset", isPresented: $showAlert) {
            TextField("Name", text: $name)
            Button("Save") { model.savePreset(name: name) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Saves tempo, time signature, sounds and practice settings. Volume is not included.")
        }
    }
}

/// The compact list of presets. One tap loads a preset.
struct PresetPickerView: View {
    @EnvironmentObject var model: MetronomeViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    @State private var renameTarget: Preset?
    @State private var renameText = ""
    @State private var deleteTarget: Preset?

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: 12) {
                    if model.presets.presets.isEmpty {
                        Text("No presets yet. Set the metronome up the way you like it, then save it here.")
                            .font(AppFont.body(14, weight: .regular))
                            .foregroundStyle(theme.label)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 6)
                    }
                    ForEach(model.presets.presets) { preset in
                        row(preset)
                    }
                    saveCard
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
        .alert("Rename preset", isPresented: Binding(
            get: { renameTarget != nil },
            set: { if !$0 { renameTarget = nil } })) {
            TextField("Name", text: $renameText)
            Button("Rename") {
                if let id = renameTarget?.id { model.renamePreset(id, to: renameText) }
                renameTarget = nil
            }
            Button("Cancel", role: .cancel) { renameTarget = nil }
        }
        .confirmationDialog(
            "Delete \"\(deleteTarget?.name ?? "")\"?",
            isPresented: Binding(get: { deleteTarget != nil }, set: { if !$0 { deleteTarget = nil } }),
            titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let id = deleteTarget?.id { model.deletePreset(id) }
                deleteTarget = nil
            }
            Button("Cancel", role: .cancel) { deleteTarget = nil }
        }
    }

    private var header: some View {
        HStack {
            Text("Presets")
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

    private func row(_ preset: Preset) -> some View {
        let isActive = model.activePresetID == preset.id
        return HStack(spacing: 4) {
            Button {
                model.loadPreset(preset)
                dismiss()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(AppTheme.accent)
                        .opacity(isActive ? 1 : 0)
                        .frame(width: 18)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(preset.name)
                            .font(AppFont.body(16, weight: .semibold))
                            .lineLimit(1)
                        Text(preset.summary)
                            .font(AppFont.body(12, weight: .regular))
                            .foregroundStyle(theme.label)
                            .lineLimit(2)
                        if isActive && model.activePresetIsModified {
                            Text("Settings changed since loading")
                                .font(AppFont.body(12, weight: .regular))
                                .foregroundStyle(AppTheme.accent)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(preset.name). \(preset.summary)\(isActive ? ". Current preset" : "")")
            .accessibilityHint("Loads this preset")

            Menu {
                Button("Rename", systemImage: "pencil") {
                    renameText = preset.name
                    renameTarget = preset
                }
                Button("Update with current settings", systemImage: "arrow.triangle.2.circlepath") {
                    model.updatePreset(preset.id)
                }
                Button("Delete", systemImage: "trash", role: .destructive) { deleteTarget = preset }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(theme.icon)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("More actions for \(preset.name)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(SoftRaised(shape: RoundedRectangle(cornerRadius: 20, style: .continuous)))
    }

    private var saveCard: some View {
        SavePresetRow(title: "Save current settings")
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(SoftRaised(shape: RoundedRectangle(cornerRadius: 20, style: .continuous)))
    }
}
