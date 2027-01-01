import LeeoKit
import SwiftData
import SwiftUI

struct MeasureView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @State private var session: MeasurementSession
    @AppStorage("showSkeleton") private var showSkeleton = true
    #if DEBUG
    @AppStorage("showDebugHUD") private var showDebugHUD = true
    #endif

    init(session: MeasurementSession? = nil) {
        _session = State(initialValue: session ?? MeasurementSession())
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            CameraPreview(session: session.camera.session)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            if showSkeleton, let pose = session.latestPose, pose.hasPerson, session.phase != .finished {
                SkeletonOverlay(pose: pose, highlight: session.legsVisible)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }

            // Dim the camera so the big numbers stay readable.
            Color.black.opacity(0.35).ignoresSafeArea().allowsHitTesting(false)

            content
        }
        .task {
            #if DEBUG
            if session.isStaged { return }
            #endif
            UIApplication.shared.isIdleTimerDisabled = true
            await session.start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            session.stop()
        }
        .onChange(of: session.phase) { _, newPhase in
            if newPhase == .finished {
                modelContext.insert(StandTestRecord(count: session.count))
                LeeoAnalyticsCenter.track(.coreAction("test"))
                LeeoEngagement.shared.registerSignificantEvent()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch session.phase {
        case .permissionDenied:
            PermissionDeniedView(
                openSettings: {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                },
                close: { dismiss() }
            )
        case .finished:
            VStack(spacing: 0) {
                ResultView(count: session.count, retry: { session.restart() }, done: { dismiss() })
                #if DEBUG
                if !session.isStaged {
                    TraceReviewBar(recorder: session.recorder, appCount: session.count)
                }
                #endif
            }
        default:
            liveView
        }
    }

    private var liveView: some View {
        VStack(spacing: 16) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Label("닫기", systemImage: "xmark")
                        .font(.title3.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(.white.opacity(0.25))

                Spacer()

                #if DEBUG
                if !session.isStaged {
                    Toggle(isOn: $showDebugHUD) {
                        Image(systemName: "ladybug")
                            .accessibilityLabel("측정 값 표시")
                    }
                    .toggleStyle(.button)
                    .tint(.white.opacity(0.25))
                }
                #endif

                Toggle(isOn: $showSkeleton) {
                    Image(systemName: "figure.walk")
                        .accessibilityLabel("인식된 자세 표시")
                }
                .toggleStyle(.button)
                .tint(.white.opacity(0.25))
            }
            .padding(.horizontal)

            #if DEBUG
            if showDebugHUD, !session.isStaged {
                DebugHUD(pose: session.latestPose, counter: session.counter, fps: session.fps)
                    .padding(.horizontal)
            }
            #endif

            Spacer()

            switch session.phase {
            case .countdown(let n):
                Text("\(n)")
                    .font(.system(size: 200, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .accessibilityLabel("\(n)초 뒤 시작")
            case .measuring:
                VStack(spacing: 0) {
                    Text("\(session.count)")
                        .font(.system(size: 220, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                        .animation(.snappy, value: session.count)
                    Text("회")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white.opacity(0.8))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(session.count)회")

                ProgressView(value: MeasurementSession.testDuration - session.remaining,
                             total: MeasurementSession.testDuration)
                    .tint(.white)
                    .scaleEffect(x: 1, y: 3)
                    .padding(.horizontal, 40)
                    .accessibilityLabel("남은 시간 \(Int(session.remaining.rounded(.up)))초")
                Text("\(Int(session.remaining.rounded(.up)))초")
                    .font(.title.monospacedDigit().bold())
                    .foregroundStyle(.white)
                    .accessibilityHidden(true)
            default:
                Image(systemName: session.legsVisible ? "chair.fill" : "person.fill.viewfinder")
                    .font(.system(size: 80))
                    .foregroundStyle(.white)
                    .accessibilityHidden(true)
            }

            Text(session.statusText)
                .font(.title.bold())
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .accessibilityAddTraits(.updatesFrequently)

            Spacer()

            if session.phase == .waitingForSeated {
                Button {
                    session.startNow()
                } label: {
                    Text("바로 시작")
                        .font(.title2.bold())
                        .frame(maxWidth: .infinity, minHeight: 72)
                }
                .buttonStyle(.borderedProminent)
                .padding(.horizontal, 24)
                .accessibilityHint("자동 시작이 되지 않을 때 누르세요. 3초 뒤 측정이 시작됩니다")
            }
        }
        .padding(.vertical)
    }
}

private struct ResultView: View {
    let count: Int
    let retry: () -> Void
    let done: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("30초 동안")
                .font(.title.bold())
                .foregroundStyle(.white.opacity(0.85))
            Text("\(count)회")
                .font(.system(size: 120, weight: .heavy, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(.white)
            Text("기록이 저장되었어요")
                .font(.title2)
                .foregroundStyle(.white.opacity(0.85))
            Spacer()
            Button(action: done) {
                Text("확인")
                    .font(.title.bold())
                    .frame(maxWidth: .infinity, minHeight: 80)
            }
            .buttonStyle(.borderedProminent)
            Button(action: retry) {
                Text("다시 측정")
                    .font(.title2.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(.bordered)
            .tint(.white)
        }
        .padding(24)
        .accessibilityElement(children: .contain)
    }
}

private struct PermissionDeniedView: View {
    let openSettings: () -> Void
    let close: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera.fill")
                .font(.system(size: 64))
                .foregroundStyle(.white)
                .accessibilityHidden(true)
            Text("카메라 권한이 필요해요")
                .font(.title.bold())
                .foregroundStyle(.white)
            Text("일어서는 동작을 세기 위해 카메라를 사용합니다. 영상은 저장되거나 전송되지 않아요.")
                .font(.title3)
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center)
            Button(action: openSettings) {
                Text("설정 열기")
                    .font(.title2.bold())
                    .frame(maxWidth: .infinity, minHeight: 72)
            }
            .buttonStyle(.borderedProminent)
            Button("닫기", action: close)
                .font(.title3)
                .foregroundStyle(.white)
        }
        .padding(24)
    }
}
