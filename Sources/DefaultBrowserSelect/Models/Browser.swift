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
