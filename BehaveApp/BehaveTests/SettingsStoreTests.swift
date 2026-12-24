import XCTest

final class SettingsStoreTests: XCTestCase {
    private let suite = "BehaveTests"
    private var defaults: UserDefaults!

    override func setUp() {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    func testFirstLaunchUsesDefaults() {
        let store = SettingsStore(defaults: defaults)
        XCTAssertEqual(store.frequency, 10)
        XCTAssertEqual(store.duration, 3)
        XCTAssertEqual(store.activeSentences, SettingsStore.defaultSentences)
        XCTAssertFalse(store.quietHoursEnabled)
    }

    func testChangesAreSaved() {
        let store = SettingsStore(defaults: defaults)
        store.frequency = 25
        store.position = .topRight
        store.color = .purple
        store.quietHours = QuietHours(start: 60, end: 120)
        store.skipWhenAway = false
        store.sentences = [Sentence(text: "One"), Sentence(text: "  "), Sentence(text: "Two")]

        let reloaded = SettingsStore(defaults: defaults)
        XCTAssertEqual(reloaded.frequency, 25)
        XCTAssertEqual(reloaded.position, .topRight)
        XCTAssertEqual(reloaded.color, .purple)
        XCTAssertEqual(reloaded.quietHours, QuietHours(start: 60, end: 120))
        XCTAssertFalse(reloaded.skipWhenAway)
        XCTAssertEqual(reloaded.sentences.map(\.text), ["One", "Two"])
    }

    func testInvalidSavedValuesAreCorrected() {
        defaults.set(0.0, forKey: "frequency")
        defaults.set(-5, forKey: "quietHoursStart")
        defaults.set("nowhere", forKey: "position")

        let store = SettingsStore(defaults: defaults)
        XCTAssertEqual(store.frequency, 1)
        XCTAssertEqual(store.quietHours.start, 22 * 60)
        XCTAssertEqual(store.position, .bottomLeft)
    }
}
