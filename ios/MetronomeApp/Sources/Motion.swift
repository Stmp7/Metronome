import SwiftUI

/// One place to switch every decorative animation off.
/// Set `animationsEnabled` to false if any animation misbehaves on a device.
enum AppFlags {
    static let animationsEnabled = true
}

/// Returns the animation, or nil (no animation) when Reduce Motion is on or animations are switched off.
func motion(_ animation: Animation, reduceMotion: Bool) -> Animation? {
    (reduceMotion || !AppFlags.animationsEnabled) ? nil : animation
}
