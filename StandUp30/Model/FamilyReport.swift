import Foundation

/// Plain-text summary for sharing with family through Messages, KakaoTalk, etc.
enum FamilyReport {
    struct Entry {
        var date: Date
        var count: Int
    }

    static func text(for entries: [Entry], now: Date = .now) -> String {
        let sorted = entries.sorted { $0.date < $1.date }
        guard let latest = sorted.last else {
            return String(localized: "[다리힘] 아직 측정 기록이 없어요.")
        }

        let full = Date.FormatStyle(date: .long, time: .omitted).locale(AppLanguage.locale)
        let short = Date.FormatStyle().month(.wide).day().locale(AppLanguage.locale)

        var lines = [String(localized: "[다리힘] 30초 의자 일어서기 기록")]
        lines.append(String(localized: "최근 측정: \(latest.date.formatted(full)) · \(latest.count)회"))

        if sorted.count >= 2 {
            let previous = sorted[sorted.count - 2]
            lines.append(changeDescription(from: previous.count, to: latest.count))
        }

        let recent = sorted.suffix(6).reversed()
        if recent.count > 1 {
            lines.append("")
            lines.append(String(localized: "최근 기록"))
            for entry in recent {
                lines.append(String(localized: "· \(entry.date.formatted(short)) \(entry.count)회"))
            }
        }

        lines.append("")
        lines.append(String(localized: "※ 의료적 진단이 아닌 생활 기록입니다."))
        return lines.joined(separator: "\n")
    }

    /// 가장 많이 일어선 측정. 횟수가 같으면 최근 것. 견줄 기록이 없으면(한 번뿐이면) 없다.
    static func best(of entries: [Entry]) -> Entry? {
        guard entries.count > 1 else { return nil }
        return entries.max { ($0.count, $0.date) < ($1.count, $1.date) }
    }

    static func changeDescription(from previous: Int, to current: Int) -> String {
        let diff = current - previous
        if diff > 0 { return String(localized: "지난번보다 \(diff)회 늘었어요 👍") }
        if diff < 0 { return String(localized: "지난번보다 \(-diff)회 줄었어요") }
        return String(localized: "지난번과 같아요")
    }
}

extension StandTestRecord {
    var reportEntry: FamilyReport.Entry { .init(date: date, count: count) }
}
