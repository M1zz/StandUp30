import Foundation
import Observation

/// Drives one 30-second chair stand test: wait until seated, count down, count reps, finish.
@MainActor
@Observable
final class MeasurementSession {
    enum Phase: Equatable {
        case idle
        case permissionDenied
        case waitingForSeated
        case countdown(Int)
        case measuring
        case finished
    }

    nonisolated static let testDuration: TimeInterval = 30
    /// How long the person must be detected as seated before the test auto-starts.
    private static let seatedHoldDuration: TimeInterval = 1.5
    private static let guidanceInterval: TimeInterval = 7

    private(set) var phase: Phase = .idle
    private(set) var count = 0
    private(set) var remaining: TimeInterval = testDuration
    private(set) var statusText = ""
    private(set) var latestPose: PoseFrame?
    private(set) var legsVisible = false
    /// Pose frames handled per second. The target is 20 or more.
    private(set) var fps: Double = 0
    private(set) var counter = ChairStandCounter()

    @ObservationIgnored let camera = CameraController()
    @ObservationIgnored private let speech = SpeechCoach()
    @ObservationIgnored private var frameRate = FrameRateMeter()
    @ObservationIgnored private var poseTask: Task<Void, Never>?
    #if DEBUG
    @ObservationIgnored let recorder = TraceRecorder()
    @ObservationIgnored private(set) var isStaged = false
    #endif
    @ObservationIgnored private var seatedSince: Date?
    @ObservationIgnored private var legsLostSince: Date?
    @ObservationIgnored private var lastGuidanceAt: Date = .distantPast
    @ObservationIgnored private var runTask: Task<Void, Never>?

    func start() async {
        guard await CameraController.requestAccess() else {
            phase = .permissionDenied
            return
        }
        if poseTask == nil {
            let poses = camera.poses
            poseTask = Task { [weak self] in
                for await frame in poses {
                    self?.handle(frame)
                }
            }
        }
        camera.start()
        waitForSeated(announce: true)
    }

    func restart() {
        runTask?.cancel()
        camera.start()
        waitForSeated(announce: true)
    }

    /// Manual fallback when auto-detection of the seated posture doesn't kick in.
    func startNow() {
        guard phase == .waitingForSeated else { return }
        beginCountdown()
    }

    func stop() {
        runTask?.cancel()
        runTask = nil
        poseTask?.cancel()
        poseTask = nil
        camera.stop()
        speech.stop()
        phase = .idle
    }

    // MARK: - Flow

    private func waitForSeated(announce: Bool) {
        counter.reset()
        #if DEBUG
        recorder.begin(counter: counter)
        #endif
        count = 0
        remaining = Self.testDuration
        seatedSince = nil
        legsLostSince = nil
        phase = .waitingForSeated
        statusText = String(localized: "의자에 앉아 팔짱을 껴 주세요")
        if announce {
            speech.say(String(localized: "의자에 앉아 팔짱을 껴 주세요. 앉으시면 자동으로 시작합니다."))
            lastGuidanceAt = Date()
        }
    }

    private func beginCountdown() {
        runTask?.cancel()
        runTask = Task { [weak self] in
            guard let self else { return }
            for n in [3, 2, 1] {
                self.phase = .countdown(n)
                self.statusText = String(localized: "준비하세요")
                self.speech.say(AppLanguage.spokenNumber(n), interrupt: true)
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
            }
            await self.runMeasurement()
        }
    }

    private func runMeasurement() async {
        counter.resetCount()
        #if DEBUG
        recorder.markMeasureStart()
        #endif
        count = 0
        phase = .measuring
        statusText = String(localized: "일어섰다 앉기를 반복하세요")
        speech.say(String(localized: "시작"), interrupt: true)

        let clock = ContinuousClock()
        let end = clock.now.advanced(by: .seconds(Self.testDuration))
        var announcedTen = false

        while clock.now < end {
            if Task.isCancelled { return }
            let left = end - clock.now
            remaining = max(0, Double(left.components.seconds) + Double(left.components.attoseconds) / 1e18)
            if !announcedTen && remaining <= 10 {
                announcedTen = true
                speech.say(String(localized: "10초 남았어요"))
            }
            try? await Task.sleep(for: .milliseconds(100))
        }

        remaining = 0
        finish()
    }

    private func finish() {
        counter.applyEndOfTestRule()
        count = counter.count
        #if DEBUG
        recorder.finish(appCount: count)
        #endif
        phase = .finished
        statusText = ""
        camera.stop()
        speech.say(String(localized: "끝났습니다. 모두 \(count)번 일어나셨어요."), interrupt: true)
    }

    // MARK: - Pose handling

    private func handle(_ frame: PoseFrame) {
        guard phase != .idle, phase != .finished, phase != .permissionDenied else { return }
        latestPose = frame
        fps = frameRate.add(frame.timestamp)
        #if DEBUG
        recorder.append(frame)
        #endif
        let now = Date()

        guard let angle = frame.legAngle?.degrees else {
            legsVisible = false
            if legsLostSince == nil { legsLostSince = now }
            if phase == .waitingForSeated, let since = legsLostSince, now.timeIntervalSince(since) > 2 {
                seatedSince = nil
                let message = !frame.hasPerson
                    ? String(localized: "옆모습이 화면에 보이도록 앉아 주세요")
                    : String(localized: "다리까지 보이도록 휴대폰을 조금 더 멀리 두세요")
                statusText = message
                speakGuidance(message, now: now)
            }
            return
        }

        legsVisible = true
        legsLostSince = nil

        switch phase {
        case .waitingForSeated:
            counter.ingest(angle: angle)
            if counter.posture == .seated {
                statusText = String(localized: "앉은 자세를 확인하고 있어요")
                if let since = seatedSince {
                    if now.timeIntervalSince(since) >= Self.seatedHoldDuration {
                        beginCountdown()
                    }
                } else {
                    seatedSince = now
                }
            } else {
                seatedSince = nil
                statusText = String(localized: "의자에 앉아 팔짱을 껴 주세요")
            }
        case .countdown:
            // Keep tracking posture so the first rep is judged from the real starting position.
            counter.ingest(angle: angle)
        case .measuring:
            if counter.ingest(angle: angle) {
                count = counter.count
                speech.say(AppLanguage.spokenNumber(count), interrupt: true)
            }
        default:
            break
        }
    }

    private func speakGuidance(_ message: String, now: Date) {
        guard now.timeIntervalSince(lastGuidanceAt) > Self.guidanceInterval else { return }
        lastGuidanceAt = now
        speech.say(message)
    }
}

#if DEBUG
extension MeasurementSession {
    /// A frozen session for App Store screenshots. The simulator has no camera.
    static func staged(phase: Phase, count: Int, remaining: TimeInterval = 0, pose: PoseFrame? = nil) -> MeasurementSession {
        let session = MeasurementSession()
        session.isStaged = true
        session.phase = phase
        session.count = count
        session.remaining = remaining
        session.statusText = phase == .measuring ? String(localized: "일어섰다 앉기를 반복하세요") : ""
        session.latestPose = pose
        session.legsVisible = pose?.legAngle != nil
        return session
    }
}
#endif
