import XCTest
@testable import DefaultBrowserSelect

@MainActor
final class BrowserServiceTests: XCTestCase {
    func testServiceDiscovery() {
        let service = BrowserService()
        service.refresh()

        XCTAssertFalse(service.installedBrowsers.isEmpty, "Installed browsers list should not be empty on macOS")
        let hasSafari = service.installedBrowsers.contains { $0.bundleID == "com.apple.Safari" }
        XCTAssertTrue(hasSafari, "Safari should be detected in installed browsers")
    }

    func testInstalledBrowsersAreSorted() {
        let service = BrowserService()
        service.refresh()

        let names = service.installedBrowsers.map { $0.name }
        let sortedNames = names.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
        XCTAssertEqual(names, sortedNames, "Installed browsers should be sorted alphabetically")
    }

    func testNoHandlersProducesEmptyState() {
        let workspace = FakeBrowserWorkspace(appURLs: [], defaultURL: nil)
        let service = BrowserService(workspace: workspace)

        XCTAssertTrue(service.installedBrowsers.isEmpty)
        XCTAssertNil(service.currentDefault)
    }

    func testDuplicateBundleIdentifiersProduceOneBrowserAndResolveDefault() throws {
        let bundleID = "test.brave"
        let (installedRoot, installedURL) = try makeAppBundle(
            name: "Brave Browser.app",
            infoDictionary: ["CFBundleIdentifier": bundleID]
        )
        let (cachedRoot, cachedURL) = try makeAppBundle(
            name: "Brave Browser Update.app",
            infoDictionary: ["CFBundleIdentifier": bundleID]
        )
        defer {
            try? FileManager.default.removeItem(at: installedRoot)
            try? FileManager.default.removeItem(at: cachedRoot)
        }

        let workspace = FakeBrowserWorkspace(
            appURLs: [installedURL, cachedURL],
            defaultURL: cachedURL
        )
        let service = BrowserService(workspace: workspace)

        XCTAssertEqual(service.installedBrowsers.map(\.bundleID), [bundleID])
        XCTAssertEqual(service.currentDefault?.bundleID, bundleID)
    }

    func testUserCancellationPreservesCurrentDefault() async {
        let safariURL = URL(fileURLWithPath: "/Applications/Safari.app")
        let workspace = FakeBrowserWorkspace(appURLs: [safariURL], defaultURL: safariURL)
        workspace.error = NSError(domain: NSCocoaErrorDomain, code: 4)
        let service = BrowserService(workspace: workspace)
        guard let browser = service.currentDefault else {
            XCTFail("Safari should be the initial default")
            return
        }

        await service.setDefault(browser: browser)

        XCTAssertEqual(service.currentDefault, browser)
        XCTAssertNil(service.lastError)
        XCTAssertFalse(service.isUpdating)
    }

    func testCancellationAfterHTTPSChangeRefreshesCurrentDefault() async throws {
        let (root, targetURL) = try makeAppBundle(
            name: "Target Browser.app",
            infoDictionary: ["CFBundleIdentifier": "test.target-browser"]
        )
        defer { try? FileManager.default.removeItem(at: root) }

        let safariURL = URL(fileURLWithPath: "/Applications/Safari.app")
        let workspace = FakeBrowserWorkspace(appURLs: [safariURL, targetURL], defaultURL: safariURL)
        workspace.errorsByScheme["http"] = NSError(domain: NSCocoaErrorDomain, code: 4)
        let service = BrowserService(workspace: workspace)
        guard let targetBrowser = service.installedBrowsers.first(where: { $0.appURL == targetURL }) else {
            XCTFail("Target browser should be discovered")
            return
        }

        await service.setDefault(browser: targetBrowser)

        XCTAssertEqual(service.currentDefault, targetBrowser)
        XCTAssertNil(service.lastError)
    }

    func testRepeatedSetDefaultIsIgnoredWhileUpdating() async {
        let safariURL = URL(fileURLWithPath: "/Applications/Safari.app")
        let workspace = FakeBrowserWorkspace(appURLs: [safariURL], defaultURL: safariURL)
        workspace.delayFirstSet = true
        let service = BrowserService(workspace: workspace)
        guard let browser = service.currentDefault else {
            XCTFail("Safari should be available")
            return
        }

        let firstUpdate = Task {
            await service.setDefault(browser: browser)
        }
        for _ in 0..<100 {
            if workspace.setCallCount > 0 { break }
            await Task.yield()
        }

        XCTAssertTrue(service.isUpdating)
        await service.setDefault(browser: browser)
        XCTAssertEqual(workspace.setCallCount, 1)

        await firstUpdate.value
        XCTAssertFalse(service.isUpdating)
        XCTAssertEqual(workspace.setCallCount, 2)
    }
}

@MainActor
private final class FakeBrowserWorkspace: BrowserWorkspace {
    let appURLs: [URL]
    var defaultURL: URL?
    var error: Error?
    var errorsByScheme: [String: Error] = [:]
    var delayFirstSet = false
    private(set) var setCallCount = 0

    init(appURLs: [URL], defaultURL: URL?) {
        self.appURLs = appURLs
        self.defaultURL = defaultURL
    }

    func urlsForApplications(toOpen url: URL) -> [URL] {
        appURLs
    }

    func urlForApplication(toOpen url: URL) -> URL? {
        defaultURL
    }

    func setDefaultApplication(at url: URL, toOpenURLsWithScheme scheme: String) async throws {
        setCallCount += 1
        if delayFirstSet && setCallCount == 1 {
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        if let error = errorsByScheme[scheme] {
            throw error
        }
        if let error {
            throw error
        }
        defaultURL = url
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
