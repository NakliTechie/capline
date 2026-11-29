import XCTest
@testable import Tendedero

/// The first launch under tech.nakli.Hanger copies the settings saved under
/// upstream's bundle ID, once.
final class SettingsMigrationTests: XCTestCase {
    func testSettingsMigrateOnceIntoAnEmptyDomain() {
        let old: [String: Any] = ["pegged": ["/x.png"], "soundOff": true]
        let merged = SettingsMigration.migrated(old: old, current: nil)
        XCTAssertEqual(merged?["soundOff"] as? Bool, true)
        XCTAssertEqual(merged?[SettingsMigration.markerKey] as? String, "app.tendedero.Tendedero")
        XCTAssertNotNil(SettingsMigration.migrated(old: nil, current: [:]))
        XCTAssertNil(SettingsMigration.migrated(old: old, current: ["lineSize": "large"]))
    }
}
