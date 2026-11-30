import AppKit

enum FullScreen {
    /// Whether the line also comes down over full screen apps, so screenshots
    /// stay within reach while you work in one. Off unless turned on: a video
    /// or a presentation should not get a clothesline across the top.
    static var showLineOver: Bool {
        get { UserDefaults.standard.bool(forKey: "showOverFullScreen") }
        set { UserDefaults.standard.set(newValue, forKey: "showOverFullScreen") }
    }

    /// True when the line should keep away from the given screen.
    static func blocksLine(on screen: NSScreen) -> Bool {
        !showLineOver && isActive(on: screen)
    }

    /// True when the given screen is currently showing a full screen app,
    /// like a video or a presentation: another app has an ordinary window on
    /// screen that covers the whole display, menu bar included. Only public
    /// calls, because the App Store refuses the private Space calls used
    /// before. Window bounds need no Screen Recording permission; only window
    /// titles do, and they are not read.
    static func isActive(on screen: NSScreen) -> Bool {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return false }
        let display = CGDisplayBounds(number)
        let me = ProcessInfo.processInfo.processIdentifier
        return windows.contains { window in
            guard (window[kCGWindowLayer as String] as? Int) == 0,
                  (window[kCGWindowOwnerPID as String] as? Int32) != me,
                  let bounds = window[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds as CFDictionary) else { return false }
            return covers(frame, display)
        }
    }

    /// A window covers the display when it fills it to within a point on
    /// every edge.
    static func covers(_ frame: CGRect, _ display: CGRect) -> Bool {
        abs(frame.minX - display.minX) <= 1 && abs(frame.minY - display.minY) <= 1
            && abs(frame.maxX - display.maxX) <= 1 && abs(frame.maxY - display.maxY) <= 1
    }
}
