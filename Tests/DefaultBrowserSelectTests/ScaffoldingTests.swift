import AppKit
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

    @MainActor
    func testApplicationBootstrapUsesAccessoryActivationPolicy() {
        let application = NSApplication.shared
        let previousPolicy = application.activationPolicy()
        defer { application.setActivationPolicy(previousPolicy) }

        ApplicationBootstrap.configure()

        XCTAssertEqual(application.activationPolicy(), .accessory)
        XCTAssertNotNil(ApplicationBootstrap.retainedDelegate)
        XCTAssertTrue(ApplicationBootstrap.retainedDelegate === application.delegate)
        XCTAssertTrue(application.delegate is AppDelegate)
    }
}
