import AppKit

/// The App Sandbox lets the app read a folder outside its own container only
/// after you pick that folder once in an Open panel. The pick is kept as a
/// security-scoped bookmark, so the access comes back at every launch.
/// Outside the sandbox (a local ad hoc build) every folder is readable and
/// nothing is asked.
@MainActor
enum FolderAccess {
    /// The user's real home folder. Inside the sandbox
    /// `homeDirectoryForCurrentUser` is the app's container instead.
    nonisolated static let realHome: URL = {
        if let entry = getpwuid(getuid()), let dir = entry.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: dir), isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }()

    nonisolated static var desktop: URL { realHome.appendingPathComponent("Desktop", isDirectory: true) }

    private static let bookmarksKey = "folderBookmarks"
    /// Folders whose access is open for this run, by standardized path.
    private static var open: [String: URL] = [:]

    private static func key(_ url: URL) -> String { url.standardizedFileURL.path }

    /// Inside the app's own container, which needs no grant.
    static func isOwn(_ url: URL) -> Bool {
        let container = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.path
        return key(url).hasPrefix(container + "/")
    }

    static func isReadable(_ url: URL) -> Bool {
        (try? FileManager.default.contentsOfDirectory(atPath: url.path)) != nil
    }

    private static var bookmarks: [String: Data] {
        get { UserDefaults.standard.dictionary(forKey: bookmarksKey) as? [String: Data] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: bookmarksKey) }
    }

    /// Opens every saved folder. Runs before the line restores its photos,
    /// because a photo on the Desktop cannot be read until its folder is.
    static func resumeAll() {
        for path in bookmarks.keys { resume(URL(fileURLWithPath: path, isDirectory: true)) }
    }

    /// True when the folder can be read, from its own container, a saved
    /// pick, or no sandbox at all. Never asks.
    @discardableResult
    static func resume(_ url: URL) -> Bool {
        if isOwn(url) || open[key(url)] != nil { return true }
        guard let data = bookmarks[key(url)] else { return isReadable(url) }
        var stale = false
        guard let resolved = try? URL(resolvingBookmarkData: data, options: .withSecurityScope,
                                      relativeTo: nil, bookmarkDataIsStale: &stale),
              resolved.startAccessingSecurityScopedResource() else {
            bookmarks[key(url)] = nil
            return isReadable(url)
        }
        open[key(url)] = resolved
        if stale { remember(resolved) }
        return true
    }

    /// Keeps a folder picked in an Open panel, so its access survives a
    /// relaunch. macOS has already opened the panel's URL for this run, so it
    /// is recorded as open without a second start; `forget` stops it once.
    /// Later launches start access from the bookmark in `resume`.
    static func remember(_ url: URL) {
        guard let data = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil,
                                               relativeTo: nil) else {
            log.error("Could not keep access to \(url.path, privacy: .public)")
            return
        }
        bookmarks[key(url)] = data
        if open[key(url)] == nil { open[key(url)] = url }
    }

    /// Forgets a folder that is no longer watched.
    static func forget(_ url: URL) {
        open.removeValue(forKey: key(url))?.stopAccessingSecurityScopedResource()
        bookmarks[key(url)] = nil
    }

    /// Asks for the folder with an Open panel that starts in it. True when the
    /// folder is readable afterwards. Picking another folder grants nothing
    /// for this one.
    static func ask(for url: URL, message: String) -> Bool {
        if resume(url) { return true }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = url
        panel.prompt = L("Allow")
        panel.message = message
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let picked = panel.url else { return false }
        remember(picked)
        return key(picked) == key(url)
    }
}
