#if DEBUG
import SwiftData
import SwiftUI

/// Screens staged for App Store screenshots: launch with `-ScreenshotScene <name>`.
/// Uses an in-memory store with fixed dates, so real records are never touched.
enum ScreenshotScene: String {
    case home, measure, result, history, guide

    static var requested: ScreenshotScene? {
        UserDefaults.standard.string(forKey: "ScreenshotScene").flatMap(ScreenshotScene.init)
    }
}

struct ScreenshotRoot: View {
    let scene: ScreenshotScene
    private let container: ModelContainer = {
        let container = try! ModelContainer(for: StandTestRecord.self,
                                            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        for (month, count) in [(7, 10), (8, 11), (9, 11), (10, 12), (11, 13), (12, 14)] {
            let date = Calendar.current.date(from: DateComponents(year: 2026, month: month, day: 5, hour: 10))!
            container.mainContext.insert(StandTestRecord(date: date, count: count))
        }
        return container
    }()

    var body: some View {
        Group {
            switch scene {
            case .home:
                HomeView()
            case .measure:
                MeasureView(session: .staged(phase: .measuring, count: 8, remaining: 12, pose: Self.standingPose))
            case .result:
                MeasureView(session: .staged(phase: .finished, count: 14))
            case .history:
                NavigationStack { HistoryView() }
            case .guide:
                GuideView()
            }
        }
        .modelContainer(container)
    }

    /// Side view of someone most of the way up.
    private static let standingPose: PoseFrame = {
        let points: [BodyJoint: CGPoint] = [
            .nose: CGPoint(x: 0.60, y: 0.80), .neck: CGPoint(x: 0.52, y: 0.73),
            .leftShoulder: CGPoint(x: 0.51, y: 0.72), .rightShoulder: CGPoint(x: 0.53, y: 0.72),
            .leftHip: CGPoint(x: 0.45, y: 0.50), .rightHip: CGPoint(x: 0.47, y: 0.50),
            .leftKnee: CGPoint(x: 0.54, y: 0.33), .rightKnee: CGPoint(x: 0.56, y: 0.33),
            .leftAnkle: CGPoint(x: 0.50, y: 0.15), .rightAnkle: CGPoint(x: 0.52, y: 0.15),
        ]
        return PoseFrame(timestamp: 0, imageSize: CGSize(width: 720, height: 1280),
                         joints: points.mapValues { JointSample(point: $0, confidence: 0.9) })
    }()
}
#endif
