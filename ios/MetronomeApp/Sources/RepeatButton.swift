import SwiftUI

/// A round -/+ button: tap for one step, hold to repeat.
struct RepeatButton: View {
    @Environment(\.theme) private var theme
    let systemImage: String
    let accessibilityLabel: String
    let size: CGFloat
    let action: () -> Void

    @State private var pressed = false
    @State private var repeatTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            SoftRaised(shape: Circle())
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(theme.icon)
        }
        .frame(width: size, height: size)
        .scaleEffect(pressed ? 0.95 : 1)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !pressed else { return }
                    pressed = true
                    action()
                    repeatTask = Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 400_000_000)
                        var ticks = 0
                        while !Task.isCancelled {
                            action()
                            ticks += 1
                            // Speed up the longer it is held.
                            try? await Task.sleep(nanoseconds: ticks > 15 ? 40_000_000 : 90_000_000)
                        }
                    }
                }
                .onEnded { _ in stop() }
        )
        .onDisappear { stop() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { action() }
    }

    private func stop() {
        pressed = false
        repeatTask?.cancel()
        repeatTask = nil
    }
}
