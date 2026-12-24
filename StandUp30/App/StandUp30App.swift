import SwiftData
import SwiftUI

@main
struct StandUp30App: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
        }
        .modelContainer(for: StandTestRecord.self)
    }
}
