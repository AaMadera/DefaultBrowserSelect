import Foundation
import XCTest

final class AppBundleTests: XCTestCase {
    func testBundleScriptCreatesMenuBarAppBundle() throws {
        let repositoryRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let scriptURL = repositoryRoot.appendingPathComponent("Scripts/bundle-app.sh")
        let temporaryRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let appBundleURL = temporaryRoot.appendingPathComponent("DefaultBrowserSelect.app")
        try FileManager.default.createDirectory(
            at: temporaryRoot,
            withIntermediateDirectories: true
        )
        defer { try? FileManager.default.removeItem(at: temporaryRoot) }

        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [
            scriptURL.path,
            "/bin/echo",
            appBundleURL.path
        ]
        process.standardOutput = output
        process.standardError = output

        try process.run()
        process.waitUntilExit()
        let outputText = String(
            data: output.fileHandleForReading.readDataToEndOfFile(),
            encoding: .utf8
        ) ?? ""
        guard process.terminationStatus == 0 else {
            XCTFail(outputText)
            return
        }

        let infoURL = appBundleURL.appendingPathComponent("Contents/Info.plist")
        let infoData = try Data(contentsOf: infoURL)
        let info = try XCTUnwrap(
            PropertyListSerialization.propertyList(from: infoData, format: nil) as? [String: Any]
        )
        XCTAssertEqual(info["CFBundlePackageType"] as? String, "APPL")
        XCTAssertEqual(info["CFBundleExecutable"] as? String, "DefaultBrowserSelect")
        XCTAssertEqual(
            info["CFBundleIdentifier"] as? String,
            "com.defaultbrowserselect.DefaultBrowserSelect"
        )
        XCTAssertEqual(info["LSUIElement"] as? Bool, true)
        XCTAssertTrue(
            FileManager.default.isExecutableFile(
                atPath: appBundleURL
                    .appendingPathComponent("Contents/MacOS/DefaultBrowserSelect")
                    .path
            )
        )
    }
}
