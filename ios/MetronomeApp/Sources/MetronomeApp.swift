import SwiftUI

@main
struct MetronomeApp: App {
    @StateObject private var model = MetronomeViewModel()

    var body: some Scene {
        WindowGroup {
            // Follows the system light/dark appearance; `themed()` picks the matching palette.
            MainView()
                .environmentObject(model)
                .themed()
        }
    }
}
