#if DEBUG
import SwiftUI

/// Live numbers behind the counter, for tuning thresholds on real people. Debug builds only.
struct DebugHUD: View {
    let pose: PoseFrame?
    let counter: ChairStandCounter
    let fps: Double

    private static let rows: [(label: String, left: BodyJoint, right: BodyJoint)] = [
        ("어깨", .leftShoulder, .rightShoulder),
        ("엉덩이", .leftHip, .rightHip),
        ("무릎", .leftKnee, .rightKnee),
        ("발목", .leftAnkle, .rightAnkle),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("각도 \(degrees(pose?.legAngle?.degrees)) (\(pose?.legAngle?.source.rawValue ?? "-"))  보정 \(degrees(counter.smoothedAngle))")
            Text("자세 \(counter.posture.rawValue)  \(counter.count)회  \(fps, format: .number.precision(.fractionLength(0))) FPS")
                .foregroundStyle(fps >= 20 ? .white : .red)
            ForEach(Self.rows, id: \.label) { row in
                Text("\(row.label) 왼 \(confidence(row.left))  오 \(confidence(row.right))")
            }
        }
        .font(.body.monospacedDigit())
        .foregroundStyle(.white)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityHidden(true)
    }

    private func degrees(_ value: Double?) -> String {
        value.map { "\(Int($0.rounded()))°" } ?? "-"
    }

    private func confidence(_ joint: BodyJoint) -> String {
        pose?.joints[joint].map { String(format: "%.2f", $0.confidence) } ?? "-"
    }
}

/// After a session: enter what a person counted and share the trace file.
struct TraceReviewBar: View {
    let recorder: TraceRecorder
    let appCount: Int
    @State private var humanCount: Int?

    var body: some View {
        VStack(spacing: 12) {
            Stepper(value: Binding(get: { humanCount ?? appCount },
                                   set: { humanCount = $0; recorder.setHumanCount($0) }),
                    in: 0...99) {
                Text(humanCount.map { "사람이 센 횟수 \($0)회" } ?? "사람이 센 횟수 입력")
            }
            HStack {
                Button("앱과 같아요") {
                    humanCount = appCount
                    recorder.setHumanCount(appCount)
                }
                .buttonStyle(.bordered)
                Spacer()
                if let url = recorder.fileURL {
                    ShareLink("기록 파일 보내기", item: url)
                }
            }
        }
        .font(.body)
        .foregroundStyle(.white)
        .tint(.white)
        .padding(16)
        .background(.black.opacity(0.6))
    }
}
#endif
