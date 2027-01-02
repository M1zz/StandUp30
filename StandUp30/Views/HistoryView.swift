import Charts
import LeeoKit
import SwiftData
import SwiftUI

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \StandTestRecord.date) private var records: [StandTestRecord]

    /// 미리 써 보기: 가장 많이 일어선 날. 정식으로 낼 때 스위치를 지운다.
    @AppStorage(LeeoPreview.key("history.best")) private var showsBest = false

    private var newestFirst: [StandTestRecord] { records.reversed() }

    var body: some View {
        List {
            if records.isEmpty {
                ContentUnavailableView(
                    "아직 기록이 없어요",
                    systemImage: "chart.line.uptrend.xyaxis",
                    description: Text("첫 측정을 하면 여기에 변화가 보여요.")
                )
            } else {
                if showsBest, let best = FamilyReport.best(of: records.map(\.reportEntry)) {
                    Section("가장 많이 일어선 날") {
                        HStack {
                            Text(best.date.formatted(date: .long, time: .omitted))
                                .font(.title3)
                            Spacer()
                            Text("\(best.count)회")
                                .font(.title.bold().monospacedDigit())
                        }
                        .padding(.vertical, 6)
                        .accessibilityElement(children: .combine)
                    }
                }

                Section("변화") {
                    Chart(records) { record in
                        LineMark(
                            x: .value("날짜", record.date),
                            y: .value("횟수", record.count)
                        )
                        .interpolationMethod(.monotone)
                        PointMark(
                            x: .value("날짜", record.date),
                            y: .value("횟수", record.count)
                        )
                        .symbolSize(120)
                        .accessibilityLabel(Text(record.date.formatted(date: .abbreviated, time: .omitted)))
                        .accessibilityValue(Text("\(record.count)회"))
                    }
                    .chartYScale(domain: 0...max(20, (records.map(\.count).max() ?? 0) + 2))
                    .frame(height: 240)
                    .padding(.vertical, 8)
                }

                Section("기록") {
                    ForEach(newestFirst) { record in
                        HStack {
                            Text(record.date.formatted(date: .long, time: .omitted))
                                .font(.title3)
                            Spacer()
                            Text("\(record.count)회")
                                .font(.title2.bold().monospacedDigit())
                        }
                        .padding(.vertical, 6)
                        .accessibilityElement(children: .combine)
                    }
                    .onDelete { offsets in
                        let items = newestFirst
                        for index in offsets { modelContext.delete(items[index]) }
                    }
                }
            }
        }
        .navigationTitle("기록")
        .toolbar {
            if !records.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: FamilyReport.text(for: records.map(\.reportEntry))) {
                        Label("가족에게 공유", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
    }
}
