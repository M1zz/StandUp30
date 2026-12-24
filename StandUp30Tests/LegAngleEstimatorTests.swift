import CoreGraphics
import Testing
@testable import StandUp30

struct LegAngleEstimatorTests {
    private func joint(_ x: Double, _ y: Double, _ confidence: Float = 0.9) -> JointSample {
        JointSample(point: CGPoint(x: x, y: y), confidence: confidence)
    }

    @Test func angleBasics() {
        let origin = CGPoint.zero
        #expect(abs(LegAngleEstimator.angle(CGPoint(x: 1, y: 0), vertex: origin, CGPoint(x: 0, y: 1)) - 90) < 0.001)
        #expect(abs(LegAngleEstimator.angle(CGPoint(x: 1, y: 0), vertex: origin, CGPoint(x: -1, y: 0)) - 180) < 0.001)
        #expect(abs(LegAngleEstimator.angle(CGPoint(x: 1, y: 0), vertex: origin, CGPoint(x: 1, y: 1)) - 45) < 0.001)
        #expect(LegAngleEstimator.angle(origin, vertex: origin, CGPoint(x: 1, y: 1)) == 0)
    }

    @Test func seatedKneeIsAboutARightAngle() throws {
        // Side view, y up: thigh horizontal, shin vertical.
        let estimate = try #require(LegAngleEstimator.estimate(from: [
            .leftHip: joint(100, 300), .leftKnee: joint(200, 300), .leftAnkle: joint(200, 100),
        ]))
        #expect(estimate.source == .knee)
        #expect(abs(estimate.degrees - 90) < 0.001)
    }

    @Test func standingKneeIsStraight() throws {
        let estimate = try #require(LegAngleEstimator.estimate(from: [
            .rightHip: joint(100, 500), .rightKnee: joint(100, 300), .rightAnkle: joint(100, 100),
        ]))
        #expect(abs(estimate.degrees - 180) < 0.001)
    }

    @Test func prefersTheSideSeenMoreConfidently() throws {
        let estimate = try #require(LegAngleEstimator.estimate(from: [
            // Left leg: bent, weakly detected.
            .leftHip: joint(100, 300, 0.4), .leftKnee: joint(200, 300, 0.4), .leftAnkle: joint(200, 100, 0.4),
            // Right leg: straight, strongly detected.
            .rightHip: joint(100, 500), .rightKnee: joint(100, 300), .rightAnkle: joint(100, 100),
        ]))
        #expect(abs(estimate.degrees - 180) < 0.001)
    }

    @Test func fallsBackToHipAngleWhenAnklesAreHidden() throws {
        // Seated: torso vertical, thigh horizontal. Ankle below the confidence floor.
        let estimate = try #require(LegAngleEstimator.estimate(from: [
            .leftShoulder: joint(100, 500), .leftHip: joint(100, 300), .leftKnee: joint(200, 300),
            .leftAnkle: joint(200, 100, 0.2),
        ]))
        #expect(estimate.source == .hip)
        #expect(abs(estimate.degrees - 90) < 0.001)
    }

    @Test func kneeAngleWinsOverHipAngleWhenBothExist() throws {
        let estimate = try #require(LegAngleEstimator.estimate(from: [
            .leftShoulder: joint(100, 500), .leftHip: joint(100, 300),
            .leftKnee: joint(200, 300), .leftAnkle: joint(300, 300),
        ]))
        #expect(estimate.source == .knee)
        #expect(abs(estimate.degrees - 180) < 0.001)
    }

    @Test func noAngleWithoutEnoughJoints() {
        #expect(LegAngleEstimator.estimate(from: [:]) == nil)
        #expect(LegAngleEstimator.estimate(from: [.leftHip: joint(0, 0), .leftKnee: joint(1, 1)]) == nil)
        #expect(LegAngleEstimator.estimate(from: [
            .leftHip: joint(100, 300, 0.2), .leftKnee: joint(200, 300), .leftAnkle: joint(200, 100),
        ]) == nil)
    }

    // MARK: - PoseFrame

    @Test func poseFrameMeasuresAnglesInPixelsNotNormalizedUnits() throws {
        let size = CGSize(width: 720, height: 1280)
        let frame = PoseFrame(timestamp: 0, imageSize: size, joints: [
            .leftHip: joint(0.4, 0.6), .leftKnee: joint(0.6, 0.5), .leftAnkle: joint(0.6, 0.2),
        ])
        let expected = LegAngleEstimator.angle(CGPoint(x: 288, y: 768), vertex: CGPoint(x: 432, y: 640),
                                               CGPoint(x: 432, y: 256))
        let angle = try #require(frame.legAngle)
        #expect(abs(angle.degrees - expected) < 0.001)
        #expect(abs(angle.degrees - 131.6) < 0.1)
    }

    @Test func emptyFrameHasNoPerson() {
        let frame = PoseFrame(timestamp: 0, imageSize: CGSize(width: 720, height: 1280), joints: [:])
        #expect(!frame.hasPerson)
        #expect(frame.legAngle == nil)
    }

    // MARK: - FrameRateMeter

    @Test func frameRateOverASlidingWindow() {
        var meter = FrameRateMeter()
        #expect(meter.add(0) == 0)
        var rate = 0.0
        for index in 1...90 { rate = meter.add(Double(index) / 30) }
        #expect(abs(rate - 30) < 0.5)
        // Slows down to 10 fps: the window forgets the fast frames.
        for index in 1...30 { rate = meter.add(3 + Double(index) / 10) }
        #expect(abs(rate - 10) < 0.5)
    }
}
