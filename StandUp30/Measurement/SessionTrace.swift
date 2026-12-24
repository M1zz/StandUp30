import Foundation

/// The numbers behind one test session: what the counter saw, frame by frame.
/// No video and no joint positions, only angles and confidences.
///
/// Traces recorded on real people go into the test bundle, where
/// `TraceReplay` runs them through the current counter. Every real-world
/// miscount becomes a regression test that way.
struct SessionTrace: Codable, Equatable, Sendable {
    struct Sample: Codable, Equatable, Sendable {
        /// Seconds since the first sample.
        var t: Double
        /// Raw (unsmoothed) leg angle in degrees, nil when the legs were not visible.
        var angle: Double?
        var source: LegAngle.Source?
        /// Confidence per joint, keyed by `BodyJoint.rawValue`.
        var confidences: [String: Float]
    }

    var version = 1
    var recordedAt: Date
    /// Counter settings in effect while recording, for reference only.
    /// Replay deliberately uses the current settings instead.
    var standThreshold: Double
    var sitThreshold: Double
    var smoothing: Double

    var samples: [Sample] = []
    /// Index of the first sample handled after "시작". Samples before it are the
    /// waiting and countdown phases, which settle the starting posture.
    var measureStartIndex: Int?
    /// Number of samples handled before time ran out.
    var measureEndIndex: Int?

    /// What the app counted when this was recorded.
    var appCount = 0
    /// What a person watching counted. Filled in after the session.
    var humanCount: Int?
    var note: String?

    /// Average pose processing rate during the measured 30 seconds.
    var measuredFPS: Double {
        guard let start = measureStartIndex, let end = measureEndIndex, start < end, end <= samples.count
        else { return 0 }
        return FrameRateMeter.rate(of: samples[start..<end].map(\.t))
    }
}

extension SessionTrace {
    init(jsonData: Data) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self = try decoder.decode(SessionTrace.self, from: jsonData)
    }

    func jsonData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }
}

enum TraceReplay {
    /// Runs a trace through a counter the same way `MeasurementSession` does and returns the rep count.
    static func count(_ trace: SessionTrace, counter: ChairStandCounter = ChairStandCounter()) -> Int {
        var counter = counter
        counter.reset()
        let start = trace.measureStartIndex ?? 0
        let end = min(trace.measureEndIndex ?? trace.samples.count, trace.samples.count)

        for (index, sample) in trace.samples.prefix(end).enumerated() {
            if index == start { counter.resetCount() }
            if let angle = sample.angle { counter.ingest(angle: angle) }
        }
        if start >= end { counter.resetCount() }
        counter.applyEndOfTestRule()
        return counter.count
    }
}
