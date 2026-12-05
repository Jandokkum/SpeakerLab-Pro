import SwiftUI

@main
struct SpeakerLabProApp: App {
    var body: some Scene {
        WindowGroup {
            MainView()
                .frame(minWidth: 980, minHeight: 680)
        }
        .windowStyle(.titleBar)
    }
}

