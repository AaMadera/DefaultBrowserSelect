import XCTest
@testable import DefaultBrowserSelect

@MainActor
final class BrowserSelectorViewTests: XCTestCase {
    func testRowAccessibilityLabelReflectsSelection() {
        let safariURL = URL(fileURLWithPath: "/Applications/Safari.app")
        guard let browser = Browser(appURL: safariURL) else {
            XCTFail("Safari should produce a browser model")
            return
        }

        let selectedRow = BrowserRowView(browser: browser, isSelected: true, isDisabled: false) {}
        let unselectedRow = BrowserRowView(browser: browser, isSelected: false, isDisabled: false) {}

        let selectedLabel = selectedRow.spokenLabel
        let unselectedLabel = unselectedRow.spokenLabel
        XCTAssertEqual(selectedLabel, "Safari, current default")
        XCTAssertEqual(unselectedLabel, "Safari")
    }
}
