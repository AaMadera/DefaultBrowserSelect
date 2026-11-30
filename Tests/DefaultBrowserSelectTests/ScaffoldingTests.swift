import XCTest
@testable import DefaultBrowserSelect

final class ScaffoldingTests: XCTestCase {
    func testPackageConfigured() {
        XCTAssertTrue(true, "Package test suite initialized")
    }

    @MainActor
    func testAppDelegateInitialization() {
        let delegate = AppDelegate()
        XCTAssertNotNil(delegate)
    }
}
