import SwiftData
import SwiftUI

@main
struct StandUp30App: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if let scene = ScreenshotScene.requested {
                ScreenshotRoot(scene: scene)
            } else {
                HomeView()
            }
            #else
            HomeView()
            #endif
        }
        .modelContainer(for: StandTestRecord.self)
    }
}
