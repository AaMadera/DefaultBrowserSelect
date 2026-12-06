import AppKit
import Combine

@MainActor
protocol BrowserWorkspace {
    func urlsForApplications(toOpen url: URL) -> [URL]
    func urlForApplication(toOpen url: URL) -> URL?
    func setDefaultApplication(at url: URL, toOpenURLsWithScheme scheme: String) async throws
}

@MainActor
private struct SystemBrowserWorkspace: BrowserWorkspace {
    func urlsForApplications(toOpen url: URL) -> [URL] {
        NSWorkspace.shared.urlsForApplications(toOpen: url)
    }

    func urlForApplication(toOpen url: URL) -> URL? {
        NSWorkspace.shared.urlForApplication(toOpen: url)
    }

    func setDefaultApplication(at url: URL, toOpenURLsWithScheme scheme: String) async throws {
        try await NSWorkspace.shared.setDefaultApplication(
            at: url,
            toOpenURLsWithScheme: scheme
        )
    }
}

@MainActor
public final class BrowserService: ObservableObject {
    @Published public private(set) var installedBrowsers: [Browser] = []
    @Published public private(set) var currentDefault: Browser?
    @Published public private(set) var isUpdating = false
    @Published public private(set) var lastError: String?

    private let workspace: any BrowserWorkspace

    public convenience init() {
        self.init(workspace: SystemBrowserWorkspace())
    }

    init(workspace: any BrowserWorkspace) {
        self.workspace = workspace
        refresh()
    }

    public func refresh() {
        guard let probeURL = URL(string: "https://example.com") else { return }

        var seenBundleIDs = Set<String>()
        installedBrowsers = workspace.urlsForApplications(toOpen: probeURL)
            .compactMap { Browser(appURL: $0) }
            .filter { seenBundleIDs.insert($0.id).inserted }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        refreshCurrentDefault()
    }

    private func refreshCurrentDefault() {
        guard let probeURL = URL(string: "https://example.com") else { return }

        if
            let defaultAppURL = workspace.urlForApplication(toOpen: probeURL),
            let bundleID = Bundle(url: defaultAppURL)?.bundleIdentifier
        {
            currentDefault = installedBrowsers.first { $0.bundleID == bundleID }
        } else {
            currentDefault = nil
        }
    }

    public func setDefault(browser: Browser) async {
        guard !isUpdating else { return }
        isUpdating = true
        lastError = nil
        defer { isUpdating = false }

        do {
            try await workspace.setDefaultApplication(
                at: browser.appURL,
                toOpenURLsWithScheme: "https"
            )
            try await workspace.setDefaultApplication(
                at: browser.appURL,
                toOpenURLsWithScheme: "http"
            )
            refreshCurrentDefault()
        } catch let error as NSError {
            if error.domain != NSCocoaErrorDomain || error.code != 4 {
                lastError = "Could not set \(browser.name) as default: \(error.localizedDescription)"
            }
        } catch {
            lastError = "Could not set \(browser.name) as default: \(error.localizedDescription)"
        }

        refreshCurrentDefault()
    }
}
