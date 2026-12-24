import CoreGraphics
import Foundation

/// Body joints this app cares about. Kept independent of Vision so the
/// geometry can be reasoned about (and tested) without a camera.
enum BodyJoint: CaseIterable, Hashable {
    case nose
    case neck
    case leftShoulder, rightShoulder
    case leftHip, rightHip
    case leftKnee, rightKnee
    case leftAnkle, rightAnkle
}

/// A detected joint in pixel space plus its confidence.
struct JointSample {
    var point: CGPoint
    var confidence: Float
}

enum LegAngleEstimator {
    static let minimumConfidence: Float = 0.3

    /// Interior angle at `vertex` formed by `a` and `c`, in degrees (0...180).
    static func angle(_ a: CGPoint, vertex b: CGPoint, _ c: CGPoint) -> Double {
        let v1 = CGVector(dx: a.x - b.x, dy: a.y - b.y)
        let v2 = CGVector(dx: c.x - b.x, dy: c.y - b.y)
        let dot = Double(v1.dx * v2.dx + v1.dy * v2.dy)
        let mag = Double(hypot(v1.dx, v1.dy) * hypot(v2.dx, v2.dy))
        guard mag > 0 else { return 0 }
        let cosine = max(-1, min(1, dot / mag))
        return acos(cosine) * 180 / .pi
    }

    /// Best available leg angle for a side-on chair stand.
    ///
    /// Prefers the knee angle (hip-knee-ankle) on whichever side is seen most
    /// confidently. Falls back to the hip angle (shoulder-hip-knee) when ankles
    /// are hidden, e.g. behind chair legs. Both are roughly 90-110 degrees when
    /// seated and 160-180 degrees when standing, so one threshold pair fits both.
    ///
    /// - Parameter joints: joints in **pixel** coordinates (aspect ratio matters for angles).
    static func estimate(from joints: [BodyJoint: JointSample]) -> Double? {
        let sides: [(shoulder: BodyJoint, hip: BodyJoint, knee: BodyJoint, ankle: BodyJoint)] = [
            (.leftShoulder, .leftHip, .leftKnee, .leftAnkle),
            (.rightShoulder, .rightHip, .rightKnee, .rightAnkle),
        ]

        func valid(_ joint: BodyJoint) -> JointSample? {
            guard let sample = joints[joint], sample.confidence >= minimumConfidence else { return nil }
            return sample
        }

        var bestKnee: (angle: Double, score: Float)?
        var bestHip: (angle: Double, score: Float)?

        for side in sides {
            if let hip = valid(side.hip), let knee = valid(side.knee), let ankle = valid(side.ankle) {
                let score = min(hip.confidence, knee.confidence, ankle.confidence)
                let value = angle(hip.point, vertex: knee.point, ankle.point)
                if score > (bestKnee?.score ?? 0) { bestKnee = (value, score) }
            }
            if let shoulder = valid(side.shoulder), let hip = valid(side.hip), let knee = valid(side.knee) {
                let score = min(shoulder.confidence, hip.confidence, knee.confidence)
                let value = angle(shoulder.point, vertex: hip.point, knee.point)
                if score > (bestHip?.score ?? 0) { bestHip = (value, score) }
            }
        }

        return bestKnee?.angle ?? bestHip?.angle
    }
}
