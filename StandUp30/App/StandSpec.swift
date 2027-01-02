import Foundation
import LeeoKit

/// LeeoKit 계약. 의견 · 리뷰 요청 · 사용 통계 · 크래시 진단 · 백업이 여기서 켜진다.
/// 측정 횟수와 영상은 보내지 않는다.
enum StandSpec: LeeoAppSpec {
    static let appName = "다리힘"
    static let developerEmail = "leeo@kakao.com"
    /// 몸에 관한 기록이라 iCloud 에 올리지 않는다 (App Store 심사 지침 5.1.3). 백업은 기기 안에만 둔다.
    static let vaultUsesICloud = false

    static let feedback = LeeoFeedbackConfig(
        containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
        appIdentifier: "com.leeo.StandUp30"
    )

    private static let isKorean = Bundle.main.preferredLocalizations.first == "ko"
    static let legal = LeeoLegalConfig(
        privacyURL: URL(string: "https://m1zz.github.io/StandUp30/\(isKorean ? "" : "en/")privacy.html")!,
        supportURL: URL(string: "https://m1zz.github.io/StandUp30/\(isKorean ? "" : "en/")support.html")!,
        createsAccounts: false
    )

    static let monetization = LeeoMonetization.free
    static let analytics: any LeeoAnalytics = LeeoUsageAnalytics(spec: StandSpec.self)

    static let capabilities = LeeoCapabilities(
        implemented: [.crashReporting, .analytics, .feedbackChannel, .policyLinks, .supportPage, .darkMode, .automatedTests],
        notApplicable: [.accountDeletion: "계정이 없다."]
    )

    /// 앞으로 만들 기능. id 는 바꾸지 않는다.
    static var roadmap: [LeeoRoadmapItem] {[
        .init(id: "history.best", status: .building,
              title: String(localized: "가장 많이 일어선 날 보기"),
              detail: String(localized: "기록 화면 맨 위에 가장 많이 일어선 날과 횟수를 보여 줍니다."),
              preview: true),
        .init(id: "voice.commands", status: .planned,
              title: String(localized: "목소리로 시작하고 멈추기"),
              detail: String(localized: "휴대폰을 만지지 않고 말로 시작하고, 다시 하고, 멈춥니다.")),
    ]}
}
