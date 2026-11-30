import XCTest
@testable import DefaultBrowserSelect

final class BrowserModelTests: XCTestCase {
    func testSafariIsDiscoverable() {
        let safariURL = URL(fileURLWithPath: "/Applications/Safari.app")
        let browser = Browser(appURL: safariURL)
        XCTAssertNotNil(browser)
        XCTAssertEqual(browser?.bundleID, "com.apple.Safari")
        XCTAssertFalse(browser?.name.isEmpty ?? true)
    }

    func testInvalidURLReturnsNil() {
        let badURL = URL(fileURLWithPath: "/nonexistent/App.app")
        let browser = Browser(appURL: badURL)
        XCTAssertNil(browser)
    }

    func testBrowserEquality() {
        let url1 = URL(fileURLWithPath: "/Applications/Safari.app")
        let url2 = URL(fileURLWithPath: "/Applications/Safari.app")
        let b1 = Browser(appURL: url1)
        let b2 = Browser(appURL: url2)
        XCTAssertEqual(b1, b2)
    }

    func testNameFallsBackToBundleName() throws {
        let (root, appURL) = try makeAppBundle(
            name: "Fallback.app",
            infoDictionary: [
                "CFBundleIdentifier": "test.fallback",
                "CFBundleName": "Fallback Bundle Name"
            ]
        )
        defer { try? FileManager.default.removeItem(at: root) }

        XCTAssertEqual(Browser(appURL: appURL)?.name, "Fallback Bundle Name")
    }

    func testNameFallsBackToAppFilename() throws {
        let (root, appURL) = try makeAppBundle(
            name: "Filename Fallback.app",
            infoDictionary: ["CFBundleIdentifier": "test.filename-fallback"]
        )
        defer { try? FileManager.default.removeItem(at: root) }

        XCTAssertEqual(Browser(appURL: appURL)?.name, "Filename Fallback")
    }
}

private func makeAppBundle(
    name: String,
    infoDictionary: [String: Any]
) throws -> (root: URL, appURL: URL) {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
    let appURL = root.appendingPathComponent(name, isDirectory: true)
    let contentsURL = appURL.appendingPathComponent("Contents", isDirectory: true)
    try FileManager.default.createDirectory(at: contentsURL, withIntermediateDirectories: true)

    let infoURL = contentsURL.appendingPathComponent("Info.plist")
    let plist = try PropertyListSerialization.data(
        fromPropertyList: infoDictionary,
        format: .xml,
        options: 0
    )
    try plist.write(to: infoURL)
    return (root, appURL)
}
