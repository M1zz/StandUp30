import CoreGraphics
import Foundation

/// One processed camera frame: joint positions for drawing plus the leg angle for counting.
/// Pure data, so everything downstream of the camera can be tested without Vision.
struct PoseFrame: Sendable, Equatable {
    /// Capture time in seconds on a monotonic clock.
    let timestamp: TimeInterval
    /// Pixel size of the (already rotated) camera image.
    let imageSize: CGSize
    /// Joints in normalized coordinates (0...1, origin at bottom-left). Empty when no person was found.
    let joints: [BodyJoint: JointSample]
    /// Leg angle, or nil when the legs are not visible enough.
    let legAngle: LegAngle?

    init(timestamp: TimeInterval, imageSize: CGSize, joints: [BodyJoint: JointSample]) {
        self.timestamp = timestamp
        self.imageSize = imageSize
        self.joints = joints
        // Angles need real pixel distances; normalized coordinates would distort them
        // by the image aspect ratio.
        let pixels = joints.mapValues {
            JointSample(point: CGPoint(x: $0.point.x * imageSize.width, y: $0.point.y * imageSize.height),
                        confidence: $0.confidence)
        }
        self.legAngle = LegAngleEstimator.estimate(from: pixels)
    }

    var hasPerson: Bool { !joints.isEmpty }
}

/// Frames per second over a short sliding window of frame timestamps.
struct FrameRateMeter: Sendable {
    var window: TimeInterval = 1
    private var timestamps: [TimeInterval] = []

    init(window: TimeInterval = 1) {
        self.window = window
    }

    /// Adds a frame timestamp and returns the current rate (0 until two frames are in the window).
    mutating func add(_ timestamp: TimeInterval) -> Double {
        timestamps.append(timestamp)
        timestamps.removeAll { timestamp - $0 > window }
        return Self.rate(of: timestamps)
    }

    static func rate(of timestamps: [TimeInterval]) -> Double {
        guard let first = timestamps.first, let last = timestamps.last, last > first else { return 0 }
        return Double(timestamps.count - 1) / (last - first)
    }
}
