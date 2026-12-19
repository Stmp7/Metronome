import SwiftUI

@main
struct MetronomeApp: App {
    @StateObject private var model = MetronomeViewModel()

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
        }
    }
}
