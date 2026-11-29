import XCTest
@testable import Tendedero

/// A launcher may rename each screenshot in place a few seconds after it is
/// saved. The card must follow the file, and the watcher must not take the
/// new name for a new screenshot.
final class FileIdentityTests: XCTestCase {
    private var folder: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("hanger-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: folder)
    }

    private func make(_ name: String, in dir: URL? = nil) throws -> URL {
        let url = (dir ?? folder).appendingPathComponent(name)
        try Data("x".utf8).write(to: url)
        return url
    }

    func testRenameInFolderKeepsTheCard() throws {
        let before = try make("Screenshot 2026-11-29 at 18.40.12.png")
        let id = try XCTUnwrap(FileID(before))
        let after = folder.appendingPathComponent("indigo flight confirmation 2026-11-29 at 18.40.12.png")
        try FileManager.default.moveItem(at: before, to: after)

        let now = try XCTUnwrap(locate(before, id))
        XCTAssertEqual(now.url.path, after.path)
        XCTAssertEqual(now.id, id)
        // The folder keeps the card's own spelling (/var, not /private/var).
        XCTAssertEqual(now.url.deletingLastPathComponent().path, before.deletingLastPathComponent().path)
    }

    func testMoveToAnotherFolderTakesTheCardOff() throws {
        let other = folder.appendingPathComponent("elsewhere", isDirectory: true)
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
        let before = try make("a.png")
        let id = FileID(before)
        try FileManager.default.moveItem(at: before, to: other.appendingPathComponent("a.png"))
        XCTAssertNil(locate(before, id))
    }

    func testDeleteTakesTheCardOff() throws {
        let url = try make("a.png")
        let id = FileID(url)
        try FileManager.default.removeItem(at: url)
        XCTAssertNil(locate(url, id))
    }

    func testAtomicWriteKeepsThePathWithANewIdentity() throws {
        let url = try make("a.png")
        let old = try XCTUnwrap(FileID(url))
        try Data("edited".utf8).write(to: url, options: .atomic)
        let now = try XCTUnwrap(locate(url, old))
        XCTAssertEqual(now.url, url)
        XCTAssertNotEqual(now.id, old)
    }

    func testStoredIdentityRoundTrips() throws {
        let id = try XCTUnwrap(FileID(try make("a.png")))
        XCTAssertEqual(FileID(stored: id.stored), id)
        XCTAssertNil(FileID(stored: ""))
        XCTAssertNil(FileID(stored: "1:x"))
    }

    /// The card hangs from the first listing, then the rename lands: the next
    /// listing reports nothing new, and the card's file is found by identity.
    func testRenameAfterHangingIsNotANewScreenshot() throws {
        let first = try make("Screenshot.png")
        let firstListing = [ScreenshotWatcher.Entry(url: first, id: FileID(first))]
        let cardID = FileID(first)

        let renamed = folder.appendingPathComponent("named.png")
        try FileManager.default.moveItem(at: first, to: renamed)
        let fresh = try make("Screenshot 2.png")
        let secondListing = [renamed, fresh].map { ScreenshotWatcher.Entry(url: $0, id: FileID($0)) }

        let new = ScreenshotWatcher.newFiles(secondListing, since: .init(firstListing))
        XCTAssertEqual(new.map(\.lastPathComponent), ["Screenshot 2.png"])
        XCTAssertEqual(locate(first, cardID)?.url.lastPathComponent, "named.png")
    }

    func testReplacedInPlaceIsNotNew() {
        let url = folder.appendingPathComponent("a.png")
        let before = [ScreenshotWatcher.Entry(url: url, id: FileID(device: 1, inode: 10))]
        let after = [ScreenshotWatcher.Entry(url: url, id: FileID(device: 1, inode: 11))]
        XCTAssertEqual(ScreenshotWatcher.newFiles(after, since: .init(before)), [])
    }
}
