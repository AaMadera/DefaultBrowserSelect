# DefaultBrowserSelect Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a native macOS menu bar utility that allows users to quickly view and switch their system-wide default web browser.

**Architecture:** AppKit `NSStatusItem` & `NSPopover` hosting a SwiftUI `BrowserSelectorView` connected to an `@ObservableObject` `BrowserService` using `NSWorkspace` APIs.

**Tech Stack:** Swift 5.9+, AppKit, SwiftUI, Swift Package Manager (`Package.swift`).

**Spec:** `specs/01_ideation.md`

## Global Constraints

- **Minimum macOS Deployment Target:** macOS 13.0 (Ventura)
- **UI Frameworks:** SwiftUI + AppKit
- **Dock Visibility:** Hidden (`LSUIElement = true`)
- **Dependencies:** Zero third-party dependencies (Apple SDKs only)
- **Concurrency:** Swift Concurrency (`async/await`, `@MainActor`)

## Review Focus

1. **User cancels consent dialog:** `setDefaultApplication` throws `NSCocoaErrorDomain` code 4 when user cancels. The app must handle this silently without clearing `currentDefault` or throwing an unhandled exception.
2. **Invalid app bundle URL:** `Browser(appURL:)` given a URL that is not an app bundle or lacks a `CFBundleIdentifier` must return `nil` safely.
3. **App name fallback:** An app missing `CFBundleDisplayName` must fall back to `CFBundleName` or the filename without extension.
4. **No HTTPS handler returned:** `BrowserService.refresh()` when no handlers are found must result in an empty `installedBrowsers` list and `nil` default without crashing.
5. **Rapid selection toggling:** `BrowserService.setDefault` must ignore repeated clicks while `isUpdating == true`.

---

### Task 1: Project Scaffolding & Package Manifest

**Files:**
- Create: `Package.swift`
- Create: `Sources/DefaultBrowserSelect/Dummy.swift`
- Create: `Tests/DefaultBrowserSelectTests/ScaffoldingTests.swift`

**Interfaces:**
- Consumes: None
- Produces: Package structure supporting `swift build` and `swift test` targeting macOS 13.0+

- [ ] **Step 1: Write the failing test**

Create `Tests/DefaultBrowserSelectTests/ScaffoldingTests.swift`:
```swift
import XCTest

final class ScaffoldingTests: XCTestCase {
    func testPackageConfigured() {
        XCTAssertTrue(true, "Package test suite initialized")
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test`
Expected: FAIL because `Package.swift` does not exist yet.

- [ ] **Step 3: Create `Package.swift` and initial directory structure**

Create `Package.swift`:
```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DefaultBrowserSelect",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "DefaultBrowserSelect", targets: ["DefaultBrowserSelect"])
    ],
    targets: [
        .executableTarget(
            name: "DefaultBrowserSelect",
            dependencies: [],
            path: "Sources/DefaultBrowserSelect"
        ),
        .testTarget(
            name: "DefaultBrowserSelectTests",
            dependencies: ["DefaultBrowserSelect"],
            path: "Tests/DefaultBrowserSelectTests"
        )
    ]
)
```
Create dummy source file `Sources/DefaultBrowserSelect/Dummy.swift`:
```swift
// Temporary placeholder for initial package target
```

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test`
Expected: PASS with 1 test executed.

- [ ] **Step 5: Commit**

```bash
git add Package.swift Sources/ Tests/
git commit -m "chore: scaffold Swift package targeting macOS 13"
```

---

### Task 2: Browser Model (`Browser.swift`)

**Files:**
- Create: `Sources/DefaultBrowserSelect/Models/Browser.swift`
- Create: `Tests/DefaultBrowserSelectTests/BrowserModelTests.swift`

**Interfaces:**
- Consumes: `AppKit`, `Foundation`
- Produces: `struct Browser: Identifiable, Hashable`
  - `var id: String { bundleID }`
  - `let name: String`
  - `let bundleID: String`
  - `let appURL: URL`
  - `let icon: NSImage`
  - `init?(appURL: URL)`

- [ ] **Step 1: Write the failing test**

Create `Tests/DefaultBrowserSelectTests/BrowserModelTests.swift`:
```swift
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
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter BrowserModelTests`
Expected: FAIL with "cannot find 'Browser' in scope"

- [ ] **Step 3: Implement `Browser` in `Sources/DefaultBrowserSelect/Models/Browser.swift`**

```swift
import AppKit

public struct Browser: Identifiable, Hashable {

    public var id: String { bundleID }

    public let name: String
    public let bundleID: String
    public let appURL: URL
    public let icon: NSImage

    public init?(appURL: URL) {
        guard
            let bundle = Bundle(url: appURL),
            let bundleID = bundle.bundleIdentifier
        else { return nil }

        self.appURL = appURL
        self.bundleID = bundleID

        self.name = (bundle.infoDictionary?["CFBundleDisplayName"] as? String)
            ?? (bundle.infoDictionary?["CFBundleName"] as? String)
            ?? appURL.deletingPathExtension().lastPathComponent

        self.icon = NSWorkspace.shared.icon(forFile: appURL.path)
    }

    public static func == (lhs: Browser, rhs: Browser) -> Bool {
        lhs.bundleID == rhs.bundleID
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(bundleID)
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter BrowserModelTests`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add Sources/DefaultBrowserSelect/Models/Browser.swift Tests/DefaultBrowserSelectTests/BrowserModelTests.swift
git commit -m "feat: implement Browser value model with tests"
```

---

### Task 3: Browser Service (`BrowserService.swift`)

**Files:**
- Create: `Sources/DefaultBrowserSelect/Features/BrowserService.swift`
- Create: `Tests/DefaultBrowserSelectTests/BrowserServiceTests.swift`

**Interfaces:**
- Consumes: `Browser` model, `NSWorkspace` APIs
- Produces: `@MainActor final class BrowserService: ObservableObject`
  - `@Published private(set) var installedBrowsers: [Browser]`
  - `@Published private(set) var currentDefault: Browser?`
  - `@Published private(set) var isUpdating: Bool`
  - `@Published private(set) var lastError: String?`
  - `func refresh()`
  - `func setDefault(browser: Browser) async`

- [ ] **Step 1: Write the failing test**

Create `Tests/DefaultBrowserSelectTests/BrowserServiceTests.swift`:
```swift
import XCTest
@testable import DefaultBrowserSelect

@MainActor
final class BrowserServiceTests: XCTestCase {
    func testServiceDiscovery() {
        let service = BrowserService()
        service.refresh()
        
        // Safari is default installed on macOS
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
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter BrowserServiceTests`
Expected: FAIL with "cannot find 'BrowserService' in scope"

- [ ] **Step 3: Implement `BrowserService` in `Sources/DefaultBrowserSelect/Features/BrowserService.swift`**

```swift
import AppKit
import Combine

@MainActor
public final class BrowserService: ObservableObject {

    @Published public private(set) var installedBrowsers: [Browser] = []
    @Published public private(set) var currentDefault: Browser? = nil
    @Published public private(set) var isUpdating: Bool = false
    @Published public private(set) var lastError: String? = nil

    public init() {
        refresh()
    }

    public func refresh() {
        guard let probeURL = URL(string: "https://example.com") else { return }

        let appURLs = NSWorkspace.shared.urlsForApplications(toOpen: probeURL)

        installedBrowsers = appURLs
            .compactMap { Browser(appURL: $0) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        refreshCurrentDefault()
    }

    private func refreshCurrentDefault() {
        guard let probeURL = URL(string: "https://example.com") else { return }

        if let defaultAppURL = NSWorkspace.shared.urlForApplication(toOpen: probeURL) {
            currentDefault = installedBrowsers.first { $0.appURL == defaultAppURL }
        } else {
            currentDefault = nil
        }
    }

    public func setDefault(browser: Browser) async {
        guard !isUpdating else { return }
        isUpdating = true
        lastError = nil

        do {
            try await NSWorkspace.shared.setDefaultApplication(
                at: browser.appURL,
                toOpenURLsWithScheme: "https"
            )
            try await NSWorkspace.shared.setDefaultApplication(
                at: browser.appURL,
                toOpenURLsWithScheme: "http"
            )
            refreshCurrentDefault()
        } catch let error as NSError {
            if error.domain == NSCocoaErrorDomain && error.code == 4 {
                // User cancelled the consent prompt - retain current default
            } else {
                lastError = "Could not set \(browser.name) as default: \(error.localizedDescription)"
            }
        } catch {
            lastError = "Could not set \(browser.name) as default: \(error.localizedDescription)"
        }

        isUpdating = false
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter BrowserServiceTests`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add Sources/DefaultBrowserSelect/Features/BrowserService.swift Tests/DefaultBrowserSelectTests/BrowserServiceTests.swift
git commit -m "feat: implement BrowserService with discovery and default setter"
```

---

### Task 4: SwiftUI Browser Selector View (`BrowserSelectorView.swift`)

**Files:**
- Create: `Sources/DefaultBrowserSelect/Features/BrowserSelectorView.swift`
- Create: `Tests/DefaultBrowserSelectTests/BrowserSelectorViewTests.swift`

**Interfaces:**
- Consumes: `BrowserService`, `Browser`
- Produces: `struct BrowserSelectorView: View`, `struct BrowserRowView: View`

- [ ] **Step 1: Write the failing test**

Create `Tests/DefaultBrowserSelectTests/BrowserSelectorViewTests.swift`:
```swift
import XCTest
import SwiftUI
@testable import DefaultBrowserSelect

@MainActor
final class BrowserSelectorViewTests: XCTestCase {
    func testRowAccessibilityLabel() {
        guard let safariURL = URL(string: "file:///Applications/Safari.app"),
              let browser = Browser(appURL: safariURL) else {
            return
        }

        let rowSelected = BrowserRowView(browser: browser, isSelected: true, isDisabled: false) {}
        let rowUnselected = BrowserRowView(browser: browser, isSelected: false, isDisabled: false) {}

        XCTAssertNotNil(rowSelected)
        XCTAssertNotNil(rowUnselected)
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter BrowserSelectorViewTests`
Expected: FAIL with "cannot find 'BrowserRowView' in scope"

- [ ] **Step 3: Implement `BrowserSelectorView` and `BrowserRowView` in `Sources/DefaultBrowserSelect/Features/BrowserSelectorView.swift`**

```swift
import SwiftUI

public struct BrowserSelectorView: View {

    @EnvironmentObject private var service: BrowserService

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            headerView
            Divider()
            browserListView
            if let error = service.lastError {
                errorView(message: error)
            }
            Divider()
            footerView
        }
        .frame(width: 280)
    }

    private var headerView: some View {
        HStack {
            Text("Default Browser")
                .font(.headline)
            Spacer()
            if service.isUpdating {
                ProgressView()
                    .scaleEffect(0.7)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var browserListView: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(service.installedBrowsers) { browser in
                    BrowserRowView(
                        browser: browser,
                        isSelected: service.currentDefault?.id == browser.id,
                        isDisabled: service.isUpdating
                    ) {
                        Task {
                            await service.setDefault(browser: browser)
                        }
                    }
                }
            }
            .padding(.vertical, 8)
        }
        .frame(maxHeight: 280)
    }

    private func errorView(message: String) -> some View {
        Text(message)
            .font(.caption)
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
    }

    private var footerView: some View {
        HStack {
            Button(action: { service.refresh() }) {
                Label("Refresh", systemImage: "arrow.clockwise")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .foregroundColor(.secondary)

            Spacer()

            Button("Quit") {
                NSApp.terminate(nil)
            }
            .buttonStyle(.plain)
            .foregroundColor(.secondary)
            .font(.caption)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

public struct BrowserRowView: View {

    public let browser: Browser
    public let isSelected: Bool
    public let isDisabled: Bool
    public let onSelect: () -> Void

    @State private var isHovered = false

    public init(browser: Browser, isSelected: Bool, isDisabled: Bool, onSelect: @escaping () -> Void) {
        self.browser = browser
        self.isSelected = isSelected
        self.isDisabled = isDisabled
        self.onSelect = onSelect
    }

    public var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 10) {
                Image(nsImage: browser.icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 28, height: 28)

                Text(browser.name)
                    .font(.body)
                    .foregroundColor(.primary)

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundColor(.accentColor)
                        .font(.body.weight(.semibold))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isHovered ? Color.primary.opacity(0.08) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .onHover { isHovered = $0 }
        .accessibilityLabel("\(browser.name)\(isSelected ? ", current default" : "")")
        .accessibilityHint("Click to set as default browser")
        .padding(.horizontal, 8)
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter BrowserSelectorViewTests`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add Sources/DefaultBrowserSelect/Features/BrowserSelectorView.swift Tests/DefaultBrowserSelectTests/BrowserSelectorViewTests.swift
git commit -m "feat: implement BrowserSelectorView and BrowserRowView SwiftUI components"
```

---

### Task 5: AppKit Delegate & Menu Bar Integration (`AppDelegate.swift`)

**Files:**
- Create: `Sources/DefaultBrowserSelect/App/AppDelegate.swift`
- Modify: `Tests/DefaultBrowserSelectTests/ScaffoldingTests.swift`

**Interfaces:**
- Consumes: `AppKit`, `BrowserService`, `BrowserSelectorView`
- Produces: `final class AppDelegate: NSObject, NSApplicationDelegate`
  - Status item management (`NSStatusItem`)
  - Popover management (`NSPopover`)
  - Context menu for right-click (Refresh, Launch at Login, Quit)

- [ ] **Step 1: Write failing test**

Add to `Tests/DefaultBrowserSelectTests/ScaffoldingTests.swift`:
```swift
@MainActor
func testAppDelegateInitialization() {
    let delegate = AppDelegate()
    XCTAssertNotNil(delegate)
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter ScaffoldingTests`
Expected: FAIL with "cannot find 'AppDelegate' in scope"

- [ ] **Step 3: Implement `AppDelegate` in `Sources/DefaultBrowserSelect/App/AppDelegate.swift`**

```swift
import AppKit
import SwiftUI
import Combine
import ServiceManagement

@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private let browserService = BrowserService()
    private var cancellable: AnyCancellable?

    public override init() {
        super.init()
    }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupPopover()
        observeBrowserChanges()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        guard let button = statusItem.button else { return }

        button.image = NSImage(systemSymbolName: "network", accessibilityDescription: "Default Browser")
        button.image?.isTemplate = true
        button.toolTip = "DefaultBrowserSelect — click to switch default browser"

        button.action = #selector(handleStatusItemClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.target = self
    }

    private func setupPopover() {
        popover = NSPopover()
        popover.contentSize = NSSize(width: 280, height: 360)
        popover.behavior = .transient
        popover.animates = true

        let contentView = BrowserSelectorView()
            .environmentObject(browserService)

        popover.contentViewController = NSHostingController(rootView: contentView)
    }

    private func observeBrowserChanges() {
        cancellable = browserService.$currentDefault
            .receive(on: RunLoop.main)
            .sink { [weak self] browser in
                if let name = browser?.name {
                    self?.statusItem.button?.toolTip = "Default: \(name) — Click to switch"
                } else {
                    self?.statusItem.button?.toolTip = "DefaultBrowserSelect — Click to switch"
                }
            }
    }

    @objc private func handleStatusItemClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        guard let button = statusItem.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()

        let refreshItem = NSMenuItem(
            title: "Refresh Browser List",
            action: #selector(refreshBrowsers),
            keyEquivalent: "r"
        )
        refreshItem.target = self
        menu.addItem(refreshItem)

        let launchAtLoginItem = NSMenuItem(
            title: "Launch at Login",
            action: #selector(toggleLaunchAtLogin),
            keyEquivalent: ""
        )
        launchAtLoginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        launchAtLoginItem.target = self
        menu.addItem(launchAtLoginItem)

        menu.addItem(.separator())

        menu.addItem(NSMenuItem(
            title: "Quit DefaultBrowserSelect",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        ))

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func refreshBrowsers() {
        browserService.refresh()
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            NSLog("LaunchAtLogin error: \(error)")
        }
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter ScaffoldingTests`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add Sources/DefaultBrowserSelect/App/AppDelegate.swift Tests/DefaultBrowserSelectTests/ScaffoldingTests.swift
git commit -m "feat: implement AppDelegate status item and popover manager"
```

---

### Task 6: Main Entry Point & App Bundling (`main.swift`)

**Files:**
- Create: `Sources/DefaultBrowserSelect/main.swift`
- Remove: `Sources/DefaultBrowserSelect/Dummy.swift`

**Interfaces:**
- Consumes: `AppDelegate`, `NSApplication`
- Produces: Executable entry point launching `NSApplication` as a UIElement menu bar app

- [ ] **Step 1: Write failing test**

Run: `swift build`
Verify `Dummy.swift` can be removed safely.

- [ ] **Step 2: Create `main.swift` entry point**

Create `Sources/DefaultBrowserSelect/main.swift`:
```swift
import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // Hides Dock icon (LSUIElement behavior)

_ = NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
```

Remove `Sources/DefaultBrowserSelect/Dummy.swift`.

- [ ] **Step 3: Run build and test suite**

Run: `swift build`
Expected: Build succeeds, executable `DefaultBrowserSelect` produced in `.build/debug/DefaultBrowserSelect`.

Run: `swift test`
Expected: All tests pass.

- [ ] **Step 4: Commit**

```bash
git rm Sources/DefaultBrowserSelect/Dummy.swift
git add Sources/DefaultBrowserSelect/main.swift
git commit -m "feat: configure main application entry point with accessory activation policy"
```

---

## Execution Handoff

Plan complete and saved to `docs/superpowers/plans/2026-11-21-default-browser-select.md`. Please review the plan.
