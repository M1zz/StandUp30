import SwiftUI

struct GuideView: View {
    @Environment(\.dismiss) private var dismiss

    private let steps: [(icon: String, title: String, detail: String)] = [
        ("chair", String(localized: "의자를 벽에 붙여 주세요"),
         String(localized: "등받이가 있고 팔걸이가 없는 의자가 좋아요. 미끄러지지 않게 벽에 붙여 주세요.")),
        ("iphone", String(localized: "휴대폰을 옆에 세워 주세요"),
         String(localized: "의자 옆 2~3걸음 떨어진 곳에, 앉은 모습이 옆에서 보이게 세워 주세요. 머리부터 발까지 화면에 들어와야 해요.")),
        ("figure.seated.side", String(localized: "앉아서 팔짱을 껴 주세요"),
         String(localized: "앉은 자세가 확인되면 \"셋, 둘, 하나\" 소리와 함께 자동으로 시작해요.")),
        ("figure.stand", String(localized: "30초 동안 일어섰다 앉기"),
         String(localized: "무릎을 끝까지 펴고 완전히 일어섰다가, 엉덩이가 의자에 닿게 앉아요. 횟수는 소리로 알려드려요.")),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 16) {
                            Image(systemName: step.icon)
                                .font(.system(size: 36))
                                .foregroundStyle(.tint)
                                .frame(width: 52)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 6) {
                                Text("\(index + 1). \(step.title)")
                                    .font(.title2.bold())
                                Text(step.detail)
                                    .font(.title3)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Label("안전하게 해 주세요", systemImage: "exclamationmark.triangle.fill")
                            .font(.title3.bold())
                            .foregroundStyle(.orange)
                        Text("어지럽거나 무릎·허리가 아프면 바로 멈추세요. 처음에는 가족이 곁에 있어 주세요. 이 앱은 의료 진단 도구가 아니며, 생활 속 변화를 기록하는 용도예요.")
                            .font(.body)
                    }
                    .padding()
                    .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
                    .accessibilityElement(children: .combine)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("카메라로 센 횟수는 휴대폰 위치와 밝기에 따라 실제와 다를 수 있어요. 영상은 저장하거나 보내지 않아요.")
                            .foregroundStyle(.secondary)
                        Link("개인정보 처리방침", destination: AppLinks.privacy)
                            .frame(minHeight: 44)
                        Link("도움말과 문의", destination: AppLinks.support)
                            .frame(minHeight: 44)
                    }
                    .font(.title3)
                }
                .padding(20)
            }
            .navigationTitle("측정 방법")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("확인") { dismiss() }
                        .font(.title3.bold())
                }
            }
        }
    }
}

enum AppLinks {
    static var privacy: URL { AppLanguage.page("privacy.html") }
    static var support: URL { AppLanguage.page("support.html") }
}

#Preview {
    GuideView()
}
