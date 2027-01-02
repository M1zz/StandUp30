import SwiftData
import SwiftUI

struct HomeView: View {
    @Query(sort: \StandTestRecord.date, order: .reverse) private var records: [StandTestRecord]
    @AppStorage("hasSeenGuide") private var hasSeenGuide = false
    @State private var showingMeasure = false
    @State private var showingGuide = false
    @State private var showingSupport = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    LastResultCard(latest: records.first, previous: records.dropFirst().first)

                    Button {
                        showingMeasure = true
                    } label: {
                        Label("측정 시작", systemImage: "figure.stand")
                            .font(.largeTitle.bold())
                            .frame(maxWidth: .infinity, minHeight: 96)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.roundedRectangle(radius: 24))
                    .accessibilityHint("카메라가 켜지고, 의자에 앉으면 30초 측정이 자동으로 시작됩니다")

                    HStack(spacing: 16) {
                        Button {
                            showingGuide = true
                        } label: {
                            Label("측정 방법", systemImage: "questionmark.circle")
                                .font(.title3.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 64)
                        }
                        .buttonStyle(.bordered)

                        NavigationLink {
                            HistoryView()
                        } label: {
                            Label("기록 보기", systemImage: "chart.line.uptrend.xyaxis")
                                .font(.title3.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 64)
                        }
                        .buttonStyle(.bordered)
                    }

                    Text("한 달에 한 번, 같은 의자로 측정하면 변화를 알아보기 쉬워요.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(20)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("의견과 지원", systemImage: "envelope") { showingSupport = true }
                }
            }
            .sheet(isPresented: $showingSupport) { SupportView() }
            .fullScreenCover(isPresented: $showingMeasure) {
                MeasureView()
            }
            .sheet(isPresented: $showingGuide) {
                GuideView()
            }
            .onAppear {
                if !hasSeenGuide {
                    hasSeenGuide = true
                    showingGuide = true
                }
            }
        }
    }
}

private struct LastResultCard: View {
    let latest: StandTestRecord?
    let previous: StandTestRecord?

    var body: some View {
        VStack(spacing: 8) {
            if let latest {
                Text("지난 측정")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Text("\(latest.count)회")
                    .font(.system(size: 72, weight: .bold, design: .rounded))
                Text(latest.date.formatted(date: .long, time: .omitted))
                    .font(.title3)
                    .foregroundStyle(.secondary)
                if let previous {
                    Text(FamilyReport.changeDescription(from: previous.count, to: latest.count))
                        .font(.title3.weight(.semibold))
                        .padding(.top, 4)
                }
            } else {
                Image(systemName: "chair")
                    .font(.system(size: 56))
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text("첫 측정을 해 보세요")
                    .font(.title2.bold())
                Text("30초 동안 의자에서 몇 번 일어설 수 있는지 재요.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HomeView()
        .modelContainer(for: StandTestRecord.self, inMemory: true)
}
