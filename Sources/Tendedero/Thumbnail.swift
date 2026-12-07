import Foundation

/// Hides the floating thumbnail macOS shows after a screenshot, while
/// Tendedero runs.
///
/// With the thumbnail showing, macOS writes the file only when the thumbnail
/// goes away, about five seconds later, so the line had to wait for it. With
/// it hidden, the file is written at once and hangs on the line at once.
///
/// The user's own value is saved first and put back when the app quits. It
/// stays saved until then, so a crash that leaves the thumbnail hidden is
/// never taken for the user's choice on the next launch.
enum Thumbnail {
    private static let domain = "com.apple.screencapture" as CFString
    private static let key = "show-thumbnail" as CFString
    private static let savedKey = "thumbnailSavedSetting"

    static func hide() {
        if UserDefaults.standard.dictionary(forKey: savedKey) == nil {
            var saved: [String: Any] = [:]
            saved["value"] = CFPreferencesCopyAppValue(key, domain) as? Bool
            UserDefaults.standard.set(saved, forKey: savedKey)
        }
        set(false)
    }

    static func restore() {
        guard let saved = UserDefaults.standard.dictionary(forKey: savedKey) else { return }
        set(saved["value"] as? Bool)
        UserDefaults.standard.removeObject(forKey: savedKey)
    }

    /// Writes through cfprefsd, so the screenshot service sees it at once.
    /// A nil value removes the key and returns it to the macOS default.
    private static func set(_ value: Bool?) {
        CFPreferencesSetAppValue(key, value as CFPropertyList?, domain)
        CFPreferencesAppSynchronize(domain)
    }
}
