import SwiftData

/// 측정 기록 저장소. 앱과 Siri가 같은 것을 연다.
enum RecordStore {
    /// 의견 보내기가 쓰는 iCloud 권한이 있어도 측정 기록은 이 기기에만 둔다.
    @MainActor static let container = try! ModelContainer(
        for: StandTestRecord.self,
        configurations: ModelConfiguration(cloudKitDatabase: .none)
    )
}
