import AppKit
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

    var spokenLabel: String {
        "\(browser.name)\(isSelected ? ", current default" : "")"
    }

    public init(
        browser: Browser,
        isSelected: Bool,
        isDisabled: Bool,
        onSelect: @escaping () -> Void
    ) {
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
        .accessibilityLabel(spokenLabel)
        .accessibilityHint("Click to set as default browser")
        .padding(.horizontal, 8)
    }
}
