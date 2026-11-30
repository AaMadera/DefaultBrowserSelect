import AppKit

MainActor.assumeIsolated {
    ApplicationBootstrap.configure()
    _ = NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
}
