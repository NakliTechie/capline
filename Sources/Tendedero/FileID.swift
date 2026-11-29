import Foundation

/// Which file a card shows, whatever it is called. A rename keeps it, so a
/// screenshot that another app renames in place stays the same card.
///
/// The device and inode from `lstat`, the same number `.fileIdentifierKey`
/// gives. A file written over atomically (Markup does this) gets a new one at
/// the same path, so the line refreshes it whenever it finds the path.
struct FileID: Hashable {
    let device: Int32
    let inode: UInt64

    init(device: Int32, inode: UInt64) {
        self.device = device
        self.inode = inode
    }

    init?(_ url: URL) {
        var info = stat()
        guard lstat(url.path, &info) == 0 else { return nil }
        self.init(device: info.st_dev, inode: UInt64(info.st_ino))
    }

    /// Where the file is now, wherever it was moved or renamed to on its
    /// volume, or nil once it is deleted.
    var currentURL: URL? {
        var fsid = fsid_t(val: (device, 0))
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN))
        guard fsgetpath(&buffer, buffer.count, &fsid, inode) > 0 else { return nil }
        return URL(fileURLWithPath: String(cString: buffer))
    }

    /// Kept with the line across launches as "device:inode".
    var stored: String { "\(device):\(inode)" }

    init?(stored: String) {
        let parts = stored.split(separator: ":")
        guard parts.count == 2, let device = Int32(parts[0]), let inode = UInt64(parts[1]) else { return nil }
        self.init(device: device, inode: inode)
    }
}

/// Where a card's file is now. A rename inside the same folder keeps the card
/// and gives it the new name. A move to another folder, the Trash included,
/// or a delete takes it off the line, as before.
///
/// Returns the file's current URL and identity, or nil when the card should
/// fall off.
func locate(_ url: URL, _ id: FileID?) -> (url: URL, id: FileID?)? {
    if let here = FileID(url) { return (url, here) }
    let folder = url.deletingLastPathComponent()
    guard let id, let now = id.currentURL,
          now.deletingLastPathComponent().resolvingSymlinksInPath().path
              == folder.resolvingSymlinksInPath().path
    else { return nil }
    // The folder keeps the spelling the card had (the volume reports
    // /private/var for /var, for example), so checks on the folder still match.
    return (folder.appendingPathComponent(now.lastPathComponent), id)
}
