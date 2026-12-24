#if DEBUG
import Foundation

/// Collects a `SessionTrace` during a session and writes it to Documents/Traces,
/// where it shows up in the Files app. Debug builds only.
@MainActor
final class TraceRecorder {
    private(set) var trace: SessionTrace?
    private(set) var fileURL: URL?
    private var firstTimestamp: TimeInterval?

    func begin(counter: ChairStandCounter) {
        trace = SessionTrace(recordedAt: .now,
                             standThreshold: counter.standThreshold,
                             sitThreshold: counter.sitThreshold,
                             smoothing: counter.smoothing)
        fileURL = nil
        firstTimestamp = nil
    }

    func append(_ frame: PoseFrame) {
        guard trace != nil, trace?.measureEndIndex == nil else { return }
        let first = firstTimestamp ?? frame.timestamp
        firstTimestamp = first
        var confidences: [String: Float] = [:]
        for (joint, sample) in frame.joints {
            confidences[joint.rawValue] = (sample.confidence * 100).rounded() / 100
        }
        trace?.samples.append(.init(t: ((frame.timestamp - first) * 1000).rounded() / 1000,
                                    angle: frame.legAngle?.degrees,
                                    source: frame.legAngle?.source,
                                    confidences: confidences))
    }

    func markMeasureStart() {
        let handled = trace?.samples.count
        trace?.measureStartIndex = handled
    }

    func finish(appCount: Int) {
        let handled = trace?.samples.count
        trace?.measureEndIndex = handled
        trace?.appCount = appCount
        save()
    }

    func setHumanCount(_ count: Int?) {
        trace?.humanCount = count
        save()
    }

    private func save() {
        guard let trace else { return }
        do {
            let url = try fileURL ?? Self.newFileURL(for: trace.recordedAt)
            try trace.jsonData().write(to: url, options: .atomic)
            fileURL = url
        } catch {
            print("TraceRecorder: could not save trace: \(error)")
        }
    }

    private static func newFileURL(for date: Date) throws -> URL {
        let folder = URL.documentsDirectory.appending(path: "Traces", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return folder.appending(path: "trace-\(formatter.string(from: date)).json")
    }
}
#endif
