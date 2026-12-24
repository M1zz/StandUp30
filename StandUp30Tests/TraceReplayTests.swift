import Foundation
import Testing
@testable import StandUp30

struct TraceReplayTests {
    @Test func countsRepsInsideTheMeasuredWindow() {
        let trace = Signal.trace(measured: Signal.reps(12))
        #expect(TraceReplay.count(trace) == 12)
    }

    @Test func standsBeforeTheStartAreNotCounted() {
        let before = Signal.hold(Signal.seated, seconds: 1) + Signal.reps(2)
        let trace = Signal.trace(before: before, measured: Signal.reps(5))
        #expect(TraceReplay.count(trace) == 5)
    }

    @Test func startingPostureComesFromTheSamplesBeforeTheStart() {
        // Already standing when "시작" is said: sitting down first, then 3 stands.
        let before: [Double?] = Signal.hold(Signal.standing, seconds: 2)
        let measured = Signal.ramp(from: Signal.standing, to: Signal.seated, seconds: 0.8) + Signal.reps(3)
        #expect(TraceReplay.count(Signal.trace(before: before, measured: measured)) == 3)
    }

    @Test func samplesAfterTheEndAreIgnored() {
        let trace = Signal.trace(measured: Signal.reps(4), after: Signal.reps(3))
        #expect(TraceReplay.count(trace) == 4)
    }

    @Test func endOfTestRuleIsApplied() {
        let rising = Signal.ramp(from: Signal.seated, to: 148, seconds: 0.5) + Signal.hold(148, seconds: 0.2)
        #expect(TraceReplay.count(Signal.trace(measured: Signal.reps(4) + rising)) == 5)
    }

    @Test func framesWithoutLegsAreSkipped() {
        var measured: [Double?] = Signal.reps(3)
        measured.insert(contentsOf: Array(repeating: nil, count: 20), at: 40)
        #expect(TraceReplay.count(Signal.trace(measured: measured)) == 3)
    }

    @Test func usesTheGivenCounterSettings() {
        // Knees that only straighten to 150 degrees: missed by default, counted with a lower threshold.
        let trace = Signal.trace(measured: (0..<6).flatMap { _ in Signal.rep(top: 150) })
        #expect(TraceReplay.count(trace) == 0)
        var lenient = ChairStandCounter()
        lenient.standThreshold = 145
        #expect(TraceReplay.count(trace, counter: lenient) == 6)
    }

    @Test func emptyTraceCountsZero() {
        #expect(TraceReplay.count(Signal.trace(before: [], measured: [])) == 0)
    }

    @Test func jsonRoundTrip() throws {
        var trace = Signal.trace(measured: Signal.reps(2))
        trace.samples[0].confidences = ["leftKnee": 0.75]
        trace.samples[1].angle = nil
        trace.appCount = 2
        trace.humanCount = 2
        #expect(try SessionTrace(jsonData: trace.jsonData()) == trace)
    }

    @Test func measuredFrameRate() {
        let trace = Signal.trace(measured: Signal.reps(3))
        #expect(abs(trace.measuredFPS - Signal.fps) < 0.5)
    }
}

// MARK: - Recorded traces

/// A trace file from the test bundle (`StandUp30Tests/Traces/*.json`).
struct RecordedTrace: Sendable, CustomTestStringConvertible {
    let name: String
    let trace: SessionTrace

    var testDescription: String { name }

    private final class BundleToken {}

    static let all: [RecordedTrace] = {
        let urls = Bundle(for: BundleToken.self).urls(forResourcesWithExtension: "json", subdirectory: nil) ?? []
        return urls.sorted { $0.lastPathComponent < $1.lastPathComponent }.compactMap { url in
            guard let data = try? Data(contentsOf: url), let trace = try? SessionTrace(jsonData: data) else {
                Issue.record("Could not read trace \(url.lastPathComponent)")
                return nil
            }
            return RecordedTrace(name: url.lastPathComponent, trace: trace)
        }
    }()

    /// Traces someone has checked against a human count.
    static let checked = all.filter { $0.trace.humanCount != nil }
}

struct RecordedTraceTests {
    @Test func bundleContainsTraces() {
        #expect(RecordedTrace.all.contains { $0.name == "synthetic-13reps.json" })
    }

    /// The regression suite: the current counter must agree with the person who counted.
    @Test(arguments: RecordedTrace.checked)
    func replayMatchesHumanCount(recorded: RecordedTrace) {
        #expect(TraceReplay.count(recorded.trace) == recorded.trace.humanCount)
    }

    /// Performance floor from the product constraints: 20 FPS pose processing.
    @Test(arguments: RecordedTrace.all)
    func poseProcessingKeptUp(recorded: RecordedTrace) {
        #expect(recorded.trace.measuredFPS >= 20)
    }
}
