import XCTest
@testable import Tendedero

/// The full screen check matches a window that fills the whole display,
/// menu bar included, and nothing smaller.
final class FullScreenTests: XCTestCase {
    private let display = CGRect(x: 0, y: 0, width: 1512, height: 982)

    func testAWindowFillingTheDisplayCovers() {
        XCTAssertTrue(FullScreen.covers(display, display))
        XCTAssertTrue(FullScreen.covers(display.insetBy(dx: 0.5, dy: 0.5), display))
    }

    func testAZoomedWindowBelowTheMenuBarDoesNot() {
        XCTAssertFalse(FullScreen.covers(CGRect(x: 0, y: 33, width: 1512, height: 949), display))
    }

    func testAWindowOnAnotherDisplayDoesNot() {
        XCTAssertFalse(FullScreen.covers(display.offsetBy(dx: 1512, dy: 0), display))
    }
}
