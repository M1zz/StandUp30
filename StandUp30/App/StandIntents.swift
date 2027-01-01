import AppIntents
import SwiftData

/// "지난 측정 몇 회였어?"에 앱을 열지 않고 답한다.
struct LastTestIntent: AppIntent {
    static let title: LocalizedStringResource = "지난 측정 결과"
    static let description = IntentDescription("가장 최근 측정에서 몇 번 일어섰는지 알려 줍니다.")
    /// 몸에 관한 기록이라 잠긴 화면에서는 말하지 않는다.
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        var newest = FetchDescriptor<StandTestRecord>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        newest.fetchLimit = 1
        guard let record = try RecordStore.container.mainContext.fetch(newest).first else {
            return .result(value: 0, dialog: "아직 측정 기록이 없어요.")
        }
        let date = record.date.formatted(Date.FormatStyle(date: .long, time: .omitted).locale(AppLanguage.locale))
        return .result(value: record.count, dialog: "\(date)에 \(record.count)회 일어섰어요.")
    }
}

struct StandShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: LastTestIntent(), phrases: ["What was my last result in \(.applicationName)"],
                    shortTitle: "지난 측정 결과", systemImageName: "figure.stand")
    }
}
