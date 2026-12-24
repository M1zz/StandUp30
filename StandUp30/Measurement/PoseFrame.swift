import CoreGraphics
import Vision

/// One processed camera frame: joint positions for drawing plus the leg angle for counting.
struct PoseFrame {
    /// Joints in Vision normalized coordinates (0...1, origin at bottom-left).
    let normalizedPoints: [BodyJoint: CGPoint]
    /// Pixel size of the (already rotated) camera image.
    let imageSize: CGSize
    /// Leg angle in degrees, or nil when the legs are not visible enough.
    let legAngle: Double?

    private static let visionNames: [BodyJoint: VNHumanBodyPoseObservation.JointName] = [
        .nose: .nose,
        .neck: .neck,
        .leftShoulder: .leftShoulder,
        .rightShoulder: .rightShoulder,
        .leftHip: .leftHip,
        .rightHip: .rightHip,
        .leftKnee: .leftKnee,
        .rightKnee: .rightKnee,
        .leftAnkle: .leftAnkle,
        .rightAnkle: .rightAnkle,
    ]

    init?(observation: VNHumanBodyPoseObservation, imageSize: CGSize) {
        guard let recognized = try? observation.recognizedPoints(.all) else { return nil }

        var normalized: [BodyJoint: CGPoint] = [:]
        var pixelSamples: [BodyJoint: JointSample] = [:]

        for (joint, name) in Self.visionNames {
            guard let point = recognized[name], point.confidence > 0.1 else { continue }
            normalized[joint] = point.location
            pixelSamples[joint] = JointSample(
                point: CGPoint(x: point.location.x * imageSize.width,
                               y: point.location.y * imageSize.height),
                confidence: point.confidence
            )
        }

        guard !normalized.isEmpty else { return nil }
        self.normalizedPoints = normalized
        self.imageSize = imageSize
        self.legAngle = LegAngleEstimator.estimate(from: pixelSamples)
    }
}
