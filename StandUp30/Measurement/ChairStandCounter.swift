import Foundation

/// Counts full sit-to-stand repetitions from a stream of leg angles (degrees).
///
/// A rep is counted only on a seated -> standing transition, and the two
/// thresholds form a hysteresis band so a partial rise or jitter around a
/// single threshold never double counts.
struct ChairStandCounter: Sendable, Equatable {
    enum Posture: String, Sendable, Equatable {
        case unknown
        case seated
        case standing
    }

    /// Leg angle at or above this is treated as standing (knee nearly straight).
    var standThreshold: Double = 155
    /// Leg angle at or below this is treated as seated (knee clearly bent).
    var sitThreshold: Double = 115
    /// Exponential moving average factor for new samples (0...1, higher = more responsive).
    var smoothing: Double = 0.5

    private(set) var posture: Posture = .unknown
    private(set) var count = 0
    private(set) var smoothedAngle: Double?

    /// Angle above which a rise counts as "more than halfway up".
    var halfwayAngle: Double { (standThreshold + sitThreshold) / 2 }

    /// Feeds one angle sample. Returns `true` when this sample completed a new rep.
    @discardableResult
    mutating func ingest(angle: Double) -> Bool {
        let value: Double
        if let previous = smoothedAngle {
            value = previous + smoothing * (angle - previous)
        } else {
            value = angle
        }
        smoothedAngle = value

        switch posture {
        case .unknown:
            if value <= sitThreshold {
                posture = .seated
            } else if value >= standThreshold {
                posture = .standing
            }
        case .seated:
            if value >= standThreshold {
                posture = .standing
                count += 1
                return true
            }
        case .standing:
            if value <= sitThreshold {
                posture = .seated
            }
        }
        return false
    }

    /// Standard end-of-test rule for the 30-second chair stand: a person who is
    /// more than halfway up when time runs out gets that stand counted.
    ///
    /// `posture == .seated` means the last full sit has not been followed by a
    /// counted stand yet, so this can never double count a finished rep.
    /// Returns `true` when a rep was added.
    @discardableResult
    mutating func applyEndOfTestRule() -> Bool {
        guard posture == .seated, let angle = smoothedAngle, angle > halfwayAngle else { return false }
        posture = .standing
        count += 1
        return true
    }

    /// Resets the rep count but keeps the current posture,
    /// so a test can start while the person is already seated.
    mutating func resetCount() {
        count = 0
    }

    mutating func reset() {
        posture = .unknown
        count = 0
        smoothedAngle = nil
    }
}
