import LeeoKit
import XCTest
@testable import StandUp30

final class SpecTests: XCTestCase {
    func testSpecIsReleasable() {
        let errors = LeeoPreflight.audit(StandSpec.self).filter { $0.severity == .error }
        XCTAssertTrue(errors.isEmpty, "\(errors)")
    }
}
