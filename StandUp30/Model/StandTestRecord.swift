import Foundation
import SwiftData

@Model
final class StandTestRecord {
    var date: Date
    var count: Int
    var duration: Double

    init(date: Date = .now, count: Int, duration: Double = MeasurementSession.testDuration) {
        self.date = date
        self.count = count
        self.duration = duration
    }
}
