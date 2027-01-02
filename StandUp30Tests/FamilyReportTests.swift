import Foundation
import Testing
@testable import StandUp30

struct FamilyReportTests {
    private func day(_ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12))!
    }

    @Test func emptyHistory() {
        #expect(FamilyReport.text(for: []) == "[다리힘] 아직 측정 기록이 없어요.")
    }

    @Test func singleRecordHasNoComparison() {
        let text = FamilyReport.text(for: [.init(date: day(3, 1), count: 12)])
        #expect(text.contains("최근 측정: 2026년 3월 1일 · 12회"))
        #expect(!text.contains("지난번"))
        #expect(!text.contains("최근 기록"))
    }

    @Test func comparesTheLatestWithTheOneBeforeRegardlessOfInputOrder() {
        let text = FamilyReport.text(for: [
            .init(date: day(3, 1), count: 14),
            .init(date: day(1, 1), count: 10),
            .init(date: day(2, 1), count: 12),
        ])
        #expect(text.contains("최근 측정: 2026년 3월 1일 · 14회"))
        #expect(text.contains("지난번보다 2회 늘었어요"))
        let lines = text.components(separatedBy: "\n")
        let list = lines.filter { $0.hasPrefix("· ") }
        #expect(list == ["· 3월 1일 14회", "· 2월 1일 12회", "· 1월 1일 10회"])
    }

    @Test func bestDayPrefersTheLatestWhenTied() {
        let best = FamilyReport.best(of: [
            .init(date: day(1, 1), count: 14),
            .init(date: day(3, 1), count: 14),
            .init(date: day(2, 1), count: 12),
        ])
        #expect(best?.date == day(3, 1))
        #expect(best?.count == 14)
        #expect(FamilyReport.best(of: [.init(date: day(1, 1), count: 14)]) == nil)
    }

    @Test func listsAtMostSixRecentRecords() {
        let entries = (1...9).map { FamilyReport.Entry(date: day($0, 1), count: 10 + $0) }
        let list = FamilyReport.text(for: entries).components(separatedBy: "\n").filter { $0.hasPrefix("· ") }
        #expect(list.count == 6)
        #expect(list.first == "· 9월 1일 19회")
    }

    @Test func changeWording() {
        #expect(FamilyReport.changeDescription(from: 10, to: 13).hasPrefix("지난번보다 3회 늘었어요"))
        #expect(FamilyReport.changeDescription(from: 13, to: 10) == "지난번보다 3회 줄었어요")
        #expect(FamilyReport.changeDescription(from: 10, to: 10) == "지난번과 같아요")
    }

    /// A life record, never a diagnosis.
    @Test func staysAwayFromMedicalClaims() {
        let text = FamilyReport.text(for: [
            .init(date: day(1, 1), count: 15),
            .init(date: day(2, 1), count: 8),
        ])
        #expect(text.contains("의료적 진단이 아닌 생활 기록입니다"))
        for word in ["근감소증", "판정", "위험", "정상", "비정상"] {
            #expect(!text.contains(word))
        }
    }
}
