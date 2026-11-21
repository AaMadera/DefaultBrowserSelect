# DefaultBrowserSelect - Project Overview

## Core Idea

A native macOS menu bar utility that allows users to quickly switch their system-wide default web browser with a single click.

## Key Goals

- **Efficiency:** Reduce the friction of changing the default browser (normally a multi-step process in System Settings).
- **Privacy & Simplicity:** Local-first, no internet access required, no analytics, no third-party dependencies.
- **Native Experience:** Built with Swift and SwiftUI for a lightweight, performant, and system-integrated feel.

## Technical Decisions

- **Language:** Swift 5.9+
- **Frameworks:** SwiftUI (UI) + AppKit (Menu Bar integration)
- **Minimum OS:** macOS 13.0 (Ventura)
- **Build:** Swift Package Manager with `Package.swift`
- **Architecture:** `ObservableObject` pattern with `BrowserService` managing system interactions.
- **UI:** `NSStatusItem` and `NSPopover` host a SwiftUI `BrowserSelectorView`.

## Key macOS APIs

- `NSWorkspace.shared.urlsForApplications(toOpen:)`: Discovery of installed browsers.
- `NSWorkspace.shared.urlForApplication(toOpen:)`: Identification of the current default.
- `NSWorkspace.shared.setDefaultApplication(at:toOpenURLsWithScheme:)`: Setting the new default (asynchronous).

## Implementation Baseline

The implementation baseline is
[`2026-11-21-default-browser-select.md`](superpowers/plans/2026-11-21-default-browser-select.md).
It defines the Swift package structure, component interfaces, tests, and
task-by-task build sequence. The ideation spec remains supporting design context.

## Research Topics for Success

### 1. macOS System APIs & Evolution

- Deep dive into `NSWorkspace.setDefaultApplication` behavior across macOS 14 (Sonoma) and 15 (Sequoia).
- Monitor changes in Apple's "User Consent" dialog frequency and behavior.
- Explore `ServiceManagement` and `SMAppService` for modern "Launch at Login" implementation.

### 2. Similar Projects & UX Patterns

- **Interceptors (Reference Only):** Study [Finicky](https://github.com/johnste/finicky), [Browserosaurus](https://github.com/will-stone/browserosaurus), and [Velja](https://sindresorhus.com/velja) to see how they handle link interception vs. system-wide switching.
- **Menu Bar Best Practices:** Research macOS HIG (Human Interface Guidelines) for menu bar apps to ensure the best UX for a quick-access utility.

### 3. Local Distribution & Security

- **Self-Signing & Gatekeeper:** Research the latest macOS requirements for running unsigned/self-signed apps on different hardware (Intel vs. Apple Silicon).
- **Hardened Runtime:** Understanding the implications of enabling Hardened Runtime for notarization vs. local usage.
- **Homebrew Cask:** Documentation on creating and maintaining a local/private Homebrew tap for easy updates.

### 4. SwiftUI & AppKit Bridging

- Main application lifecycle is configured in `main.swift`; `AppDelegate` owns `NSStatusItem` and `NSPopover`.
- Performance optimization for `LazyVStack` and `ScrollView` within a `NSPopover`.
