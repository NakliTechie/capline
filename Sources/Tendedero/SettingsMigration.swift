import Foundation

/// Hanger used upstream's bundle ID, `app.tendedero.Tendedero`, until
/// 2026-11-29; it is now `tech.nakli.Hanger`. macOS keeps settings per bundle
/// ID, so the first launch under the new one copies the old settings across:
/// the line, the shortcut, inbox mode and every menu choice.
enum SettingsMigration {
    static let oldDomain = "app.tendedero.Tendedero"
    /// Written with the copy, so it happens once even when there was nothing
    /// to copy.
    static let markerKey = "settingsMigratedFrom"

    /// Copies the old settings into an empty new domain. Runs before anything
    /// reads a setting, so it must come first in `main.swift`.
    static func run() {
        guard let newDomain = Bundle.main.bundleIdentifier, newDomain != oldDomain else { return }
        let defaults = UserDefaults.standard
        guard let merged = migrated(old: defaults.persistentDomain(forName: oldDomain),
                                    current: defaults.persistentDomain(forName: newDomain)) else { return }
        defaults.setPersistentDomain(merged, forName: newDomain)
        log.notice("Copied \(merged.count - 1, privacy: .public) settings from \(oldDomain, privacy: .public)")
    }

    /// What the new domain should hold, or nil when it already has settings
    /// of its own and must be left alone.
    static func migrated(old: [String: Any]?, current: [String: Any]?) -> [String: Any]? {
        guard current?.isEmpty ?? true else { return nil }
        var merged = old ?? [:]
        merged[markerKey] = oldDomain
        return merged
    }
}
