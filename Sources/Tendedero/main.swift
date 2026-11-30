import AppKit

MainActor.assumeIsolated {
    // Before the line restores photos from folders outside the sandbox.
    FolderAccess.resumeAll()
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    withExtendedLifetime(delegate) { app.run() }
}
