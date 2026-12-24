import Foundation
@testable import StandUp30

/// Synthetic leg-angle signals at a fixed frame rate, for tests that need no camera.
enum Signal {
    static let fps = 30.0
    static let seated = 100.0
    static let standing = 172.0

    static func hold(_ angle: Double, seconds: Double) -> [Double] {
        Array(repeating: angle, count: Int(seconds * fps))
    }

    static func ramp(from start: Double, to end: Double, seconds: Double) -> [Double] {
        let steps = Int(seconds * fps)
        return (1...steps).map { start + (end - start) * Double($0) / Double(steps) }
    }

    /// One full stand and sit, starting and ending seated.
    static func rep(top: Double = standing) -> [Double] {
        ramp(from: seated, to: top, seconds: 0.7) + hold(top, seconds: 0.4)
            + ramp(from: top, to: seated, seconds: 0.8) + hold(seated, seconds: 0.5)
    }

    static func reps(_ count: Int) -> [Double] {
        (0..<count).flatMap { _ in rep() }
    }

    /// A trace laid out like a real session: waiting/countdown samples, the measured window, then leftovers.
    static func trace(before: [Double?] = hold(seated, seconds: 2),
                      measured: [Double?],
                      after: [Double?] = []) -> SessionTrace {
        var trace = SessionTrace(recordedAt: Date(timeIntervalSince1970: 0),
                                 standThreshold: 155, sitThreshold: 115, smoothing: 0.5)
        trace.samples = (before + measured + after).enumerated().map { index, angle in
            .init(t: Double(index) / fps, angle: angle, source: angle == nil ? nil : .knee, confidences: [:])
        }
        trace.measureStartIndex = before.count
        trace.measureEndIndex = before.count + measured.count
        return trace
    }
}

extension ChairStandCounter {
    mutating func ingest(_ angles: [Double]) {
        for angle in angles { ingest(angle: angle) }
    }
}
