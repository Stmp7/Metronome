import SwiftUI
import UIKit

/// The big matte tempo knob. Drag the ring to change tempo; tap the orange cap to start or stop.
struct KnobView: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let bpm: Double                    // value shown (live tempo while playing)
    let isPlaying: Bool
    let onBPMChange: (Double) -> Void  // user turned the ring
    let onNudge: (Double) -> Void      // accessibility increment/decrement
    let onToggle: () -> Void
    let pulse: Int                     // increments on every beat while playing
    let pulseIsAccent: Bool

    static let size = CGSize(width: 350, height: 318)
    private let center = CGPoint(x: 175, y: 159)
    private let bodyDiameter: CGFloat = 244
    private let wellDiameter: CGFloat = 168
    private let capDiameter: CGFloat = 128
    private let dotCount = 31
    private let dotRadius: CGFloat = 148

    @State private var dragActive = false
    @State private var lastAngle: Double?
    @State private var lastHapticBucket = 0
    @State private var pulseOn = false
    @State private var introDone = false
    private let haptics = UISelectionFeedbackGenerator()

    private var knobAngle: Double { KnobMath.angle(forBPM: bpm) }

    /// What is drawn. At launch the knob starts at the bottom of the scale and sweeps up to the
    /// real tempo once, which is the "power-on" moment.
    private var shownAngle: Double { introDone ? knobAngle : -135 }

    /// Settles with a tiny spring when the tempo changes without a finger on the knob
    /// (tap tempo, presets, the speed trainer). Follows the finger exactly while dragging.
    private var settle: Animation? {
        dragActive ? nil : motion(.spring(response: 0.28, dampingFraction: 0.82), reduceMotion: reduceMotion)
    }

    var body: some View {
        ZStack {
            ring
            cap
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .onAppear {
            if reduceMotion || !AppFlags.animationsEnabled {
                introDone = true
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { introDone = true }
            }
        }
    }

    // MARK: Ring (scale, body, pointer, well)

    private var ring: some View {
        ZStack {
            scaleDots
            knobBody
            pointer
            well
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .contentShape(Rectangle())
        .gesture(dragGesture)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tempo")
        .accessibilityValue("\(Int(bpm)) beats per minute")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onNudge(1)
            case .decrement: onNudge(-1)
            @unknown default: break
            }
        }
    }

    private var scaleDots: some View {
        ZStack {
            ForEach(0..<dotCount, id: \.self) { i in
                let a = KnobMath.dotAngle(index: i, count: dotCount)
                let lit = a <= shownAngle + 0.5
                let rad = a * .pi / 180
                Circle()
                    .fill(lit ? AppTheme.accent : theme.dimDot)
                    .frame(width: lit ? 6 : 4, height: lit ? 6 : 4)
                    .shadow(color: lit ? AppTheme.accent.opacity(0.7) : .clear, radius: lit ? 3 : 0)
                    .offset(x: dotRadius * CGFloat(sin(rad)), y: -dotRadius * CGFloat(cos(rad)))
                    // A quick left-to-right sweep when several dots change at once.
                    .animation(dragActive ? nil : motion(.easeOut(duration: 0.15).delay(Double(i) * 0.003), reduceMotion: reduceMotion),
                               value: lit)
            }
        }
    }

    private var knobBody: some View {
        Circle()
            .fill(RadialGradient(stops: theme.knobStops, center: theme.knobCenter,
                                 startRadius: 0, endRadius: bodyDiameter * 0.96)
                .shadow(.inner(color: theme.knobInnerTop.color, radius: theme.knobInnerTop.radius, x: 0, y: theme.knobInnerTop.y))
                .shadow(.inner(color: theme.knobInnerBottom.color, radius: theme.knobInnerBottom.radius, x: 0, y: theme.knobInnerBottom.y)))
            .frame(width: bodyDiameter, height: bodyDiameter)
            .shadow(color: theme.knobDrop1.color, radius: theme.knobDrop1.radius, x: theme.knobDrop1.x, y: theme.knobDrop1.y)
            .shadow(color: theme.knobDrop2.color, radius: theme.knobDrop2.radius, x: theme.knobDrop2.x, y: theme.knobDrop2.y)
    }

    private var pointer: some View {
        ZStack(alignment: .top) {
            Color.clear
            Capsule()
                .fill(AppTheme.accent)
                .frame(width: 6, height: 22)
                .shadow(color: AppTheme.accent.opacity(0.6), radius: 4)
                .padding(.top, 12)
        }
        .frame(width: bodyDiameter, height: bodyDiameter)
        .rotationEffect(.degrees(shownAngle))
        .animation(settle, value: shownAngle)
        .allowsHitTesting(false)
    }

    private var well: some View {
        Circle()
            .fill(RadialGradient(colors: [theme.wellTop, theme.wellBottom], center: theme.wellCenter,
                                 startRadius: 0, endRadius: wellDiameter * 0.9)
                .shadow(.inner(color: theme.wellInnerA.color, radius: theme.wellInnerA.radius, x: theme.wellInnerA.x, y: theme.wellInnerA.y))
                .shadow(.inner(color: theme.wellInnerB.color, radius: max(theme.wellInnerB.radius, 0.5), x: theme.wellInnerB.x, y: theme.wellInnerB.y)))
            .frame(width: wellDiameter, height: wellDiameter)
            .allowsHitTesting(false)
    }

    // MARK: Cap (Start / Stop)

    private var cap: some View {
        let glow = isPlaying ? theme.capGlowPlaying : theme.capGlowIdle
        return Circle()
            .fill(RadialGradient(colors: [AppTheme.accentLight, AppTheme.accent, AppTheme.accentDeep],
                                 center: UnitPoint(x: 0.4, y: 0.24), startRadius: 0, endRadius: capDiameter * 1.05)
                .shadow(.inner(color: isPlaying ? Color(hex: 0x8C2800, opacity: 0.5) : theme.capHighlight,
                               radius: isPlaying ? 5 : 1, x: 0, y: isPlaying ? 4 : 2))
                .shadow(.inner(color: isPlaying ? .clear : Color(hex: 0xA03200, opacity: 0.45),
                               radius: 5, x: 0, y: -6)))
            .frame(width: capDiameter, height: capDiameter)
            .overlay(capGlyph)
            .shadow(color: glow, radius: (isPlaying ? 17 : 13) + (pulseOn ? 9 : 0), x: 0, y: isPlaying ? 0 : 14)
            .shadow(color: theme.capContact.color, radius: theme.capContact.radius, x: 0, y: isPlaying ? 2 : theme.capContact.y)
            .scaleEffect((isPlaying ? 0.96 : 1) + (pulseOn ? (pulseIsAccent ? 0.04 : 0.02) : 0))
            .animation(motion(.easeOut(duration: 0.1), reduceMotion: reduceMotion), value: isPlaying)
            .animation(motion(.easeOut(duration: 0.08), reduceMotion: reduceMotion), value: pulseOn)
            .onChange(of: pulse) { _, _ in
                guard isPlaying else { return }
                pulseOn = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) { pulseOn = false }
            }
            .contentShape(Circle())
            .onTapGesture { onToggle() }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(isPlaying ? "Stop" : "Start")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onToggle() }
    }

    @ViewBuilder private var capGlyph: some View {
        if isPlaying {
            RoundedRectangle(cornerRadius: 5).fill(Color.white).frame(width: 34, height: 34)
        } else {
            Image(systemName: "play.fill")
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(Color.white)
                .offset(x: 3)
        }
    }

    // MARK: Drag on the ring

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if !dragActive && lastAngle == nil {
                    // Decide once, at touch-down: only touches on the ring turn the knob.
                    let dx = Double(value.startLocation.x - center.x)
                    let dy = Double(value.startLocation.y - center.y)
                    let dist = (dx * dx + dy * dy).squareRoot()
                    guard dist > Double(capDiameter) / 2 + 4 else { return }
                    dragActive = true
                    lastAngle = knobAngle
                    lastHapticBucket = Int(bpm) / 3
                    haptics.prepare()
                }
                guard dragActive else { return }
                let dx = Double(value.location.x - center.x)
                let dy = Double(value.location.y - center.y)
                guard (dx * dx + dy * dy).squareRoot() > 12 else { return }   // too close to centre to read an angle
                let pointer = KnobMath.pointerAngle(dx: dx, dy: dy)
                guard let resolved = KnobMath.resolve(pointer: pointer, previous: lastAngle) else { return }
                lastAngle = resolved
                let new = KnobMath.bpm(forAngle: resolved)
                if new != bpm {
                    onBPMChange(new)
                    let bucket = Int(new) / 3
                    if bucket != lastHapticBucket {
                        lastHapticBucket = bucket
                        haptics.selectionChanged()
                    }
                }
            }
            .onEnded { _ in
                dragActive = false
                lastAngle = nil
            }
    }
}
