import Testing
@testable import StandUp30

struct ChairStandCounterTests {
    @Test func countsEachFullStand() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1) + Signal.reps(12))
        #expect(counter.count == 12)
        #expect(counter.posture == .seated)
    }

    @Test func reportsTheSampleThatCompletesARep() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1))
        let completions = Signal.rep().filter { counter.ingest(angle: $0) }
        #expect(completions.count == 1)
    }

    @Test func startingOnTheFeetDoesNotCountUntilSeatedFirst() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.standing, seconds: 1))
        #expect(counter.posture == .standing)
        #expect(counter.count == 0)
        counter.ingest(Signal.ramp(from: Signal.standing, to: Signal.seated, seconds: 0.8) + Signal.rep())
        #expect(counter.count == 1)
    }

    @Test func partialRiseIsNotCounted() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1) + Signal.rep(top: 145) + Signal.rep(top: 150))
        #expect(counter.count == 0)
    }

    @Test func partialSitDoesNotAllowASecondCount() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1) + Signal.rep())
        // Dips to 125 (not seated) and comes back up: still one rep.
        counter.ingest(Signal.ramp(from: Signal.seated, to: Signal.standing, seconds: 0.7))
        counter.ingest(Signal.ramp(from: Signal.standing, to: 125, seconds: 0.4))
        counter.ingest(Signal.ramp(from: 125, to: Signal.standing, seconds: 0.4))
        #expect(counter.count == 2)
    }

    @Test func jitterAroundAThresholdDoesNotDoubleCount() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1))
        counter.ingest(Signal.ramp(from: Signal.seated, to: 155, seconds: 0.7))
        for index in 0..<60 { counter.ingest(angle: index.isMultiple(of: 2) ? 150 : 160) }
        #expect(counter.count == 1)
    }

    @Test func singleFrameSpikeIsSmoothedAway() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1))
        counter.ingest(angle: 180)
        counter.ingest(Signal.hold(Signal.seated, seconds: 1))
        #expect(counter.count == 0)
    }

    @Test func firstSampleIsNotSmoothed() {
        var counter = ChairStandCounter()
        counter.ingest(angle: 170)
        #expect(counter.smoothedAngle == 170)
        #expect(counter.posture == .standing)
    }

    @Test func resetCountKeepsPosture() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1) + Signal.reps(3))
        counter.resetCount()
        #expect(counter.count == 0)
        #expect(counter.posture == .seated)
        counter.ingest(Signal.rep())
        #expect(counter.count == 1)
    }

    @Test func resetForgetsEverything() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1) + Signal.reps(3))
        counter.reset()
        #expect(counter == ChairStandCounter())
    }

    // MARK: - End-of-test rule

    @Test func moreThanHalfwayUpAtTheEndCounts() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1) + Signal.reps(5))
        counter.ingest(Signal.ramp(from: Signal.seated, to: 148, seconds: 0.5) + Signal.hold(148, seconds: 0.2))
        #expect(counter.count == 5)
        do { let added = counter.applyEndOfTestRule(); #expect(added == true) }
        #expect(counter.count == 6)
    }

    @Test func lessThanHalfwayUpAtTheEndDoesNotCount() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1) + Signal.reps(5))
        counter.ingest(Signal.ramp(from: Signal.seated, to: 128, seconds: 0.3) + Signal.hold(128, seconds: 0.2))
        do { let added = counter.applyEndOfTestRule(); #expect(added == false) }
        #expect(counter.count == 5)
    }

    @Test func endRuleNeverAddsToAStandAlreadyCounted() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1))
        counter.ingest(Signal.ramp(from: Signal.seated, to: Signal.standing, seconds: 0.7))
        #expect(counter.count == 1)
        // Standing, then on the way down but still above halfway.
        counter.ingest(Signal.ramp(from: Signal.standing, to: 140, seconds: 0.3))
        do { let added = counter.applyEndOfTestRule(); #expect(added == false) }
        #expect(counter.count == 1)
    }

    @Test func endRuleAppliesOnlyOnce() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(Signal.seated, seconds: 1))
        counter.ingest(Signal.ramp(from: Signal.seated, to: 148, seconds: 0.5) + Signal.hold(148, seconds: 0.2))
        do { let added = counter.applyEndOfTestRule(); #expect(added == true) }
        do { let added = counter.applyEndOfTestRule(); #expect(added == false) }
        #expect(counter.count == 1)
    }

    @Test func endRuleNeedsAKnownSeatedStart() {
        var counter = ChairStandCounter()
        counter.ingest(Signal.hold(140, seconds: 1))
        #expect(counter.posture == .unknown)
        do { let added = counter.applyEndOfTestRule(); #expect(added == false) }
    }
}
