import LeeoKit
import SwiftData
import SwiftUI

@main
struct StandUp30App: App {
    init() { LeeoKit.bootstrap(StandSpec.self) }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if let scene = ScreenshotScene.requested {
                ScreenshotRoot(scene: scene)
            } else {
                root
            }
            #else
            root
            #endif
        }
        .modelContainer(RecordStore.container)
    }

    private var root: some View {
        HomeView()
            .leeoCelebrations(appName: StandSpec.displayName)
            .leeoSatisfactionCheck(StandSpec.self)
            .leeoFeedbackReplyNotice(StandSpec.self)
    }
}
