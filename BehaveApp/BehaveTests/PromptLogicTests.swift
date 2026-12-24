import XCTest

final class SentenceParserTests: XCTestCase {
    func testKeepsOneTrimmedSentencePerLine() throws {
        let data = Data("  Drink water \n\n\t\nStand up\r\nBreathe".utf8)
        XCTAssertEqual(try SentenceParser.parse(data), ["Drink water", "Stand up", "Breathe"])
    }

    func testRemovesByteOrderMark() throws {
        XCTAssertEqual(try SentenceParser.parse(Data([0xEF, 0xBB, 0xBF]) + Data("Breathe".utf8)), ["Breathe"])
    }

    func testRejectsOtherEncodings() throws {
        let data = try XCTUnwrap("Café".data(using: .isoLatin1))
        XCTAssertThrowsError(try SentenceParser.parse(data)) {
            XCTAssertEqual($0 as? SentenceParser.ParseError, .notUTF8)
        }
    }

    func testRejectsBlankFiles() {
        XCTAssertThrowsError(try SentenceParser.parse(Data(" \n\n".utf8))) {
            XCTAssertEqual($0 as? SentenceParser.ParseError, .empty)
        }
    }
}

final class SentencePickerTests: XCTestCase {
    func testNeverRepeatsImmediately() {
        var picker = SentencePicker()
        var last = picker.next(from: ["a", "b", "c"])
        for _ in 0..<200 {
            let next = picker.next(from: ["a", "b", "c"])
            XCTAssertNotEqual(next, last)
            last = next
        }
    }

    func testRepeatsAnOnlySentence() {
        var picker = SentencePicker()
        XCTAssertEqual(picker.next(from: ["a"]), "a")
        XCTAssertEqual(picker.next(from: ["a"]), "a")
    }

    func testFallsBackWhenThereAreNoSentences() {
        var picker = SentencePicker()
        XCTAssertEqual(picker.next(from: []), SentencePicker.fallback)
    }
}

final class QuietHoursTests: XCTestCase {
    func testRangeWithinOneDay() {
        let hours = QuietHours(start: 9 * 60, end: 17 * 60)
        XCTAssertFalse(hours.contains(minuteOfDay: 9 * 60 - 1))
        XCTAssertTrue(hours.contains(minuteOfDay: 9 * 60))
        XCTAssertTrue(hours.contains(minuteOfDay: 17 * 60 - 1))
        XCTAssertFalse(hours.contains(minuteOfDay: 17 * 60))
    }

    func testRangePastMidnight() {
        let hours = QuietHours(start: 22 * 60, end: 8 * 60)
        XCTAssertTrue(hours.contains(minuteOfDay: 23 * 60))
        XCTAssertTrue(hours.contains(minuteOfDay: 0))
        XCTAssertFalse(hours.contains(minuteOfDay: 8 * 60))
        XCTAssertFalse(hours.contains(minuteOfDay: 12 * 60))
    }

    func testEqualTimesAreEmpty() {
        XCTAssertFalse(QuietHours(start: 60, end: 60).contains(minuteOfDay: 60))
    }
}

final class PauseStateTests: XCTestCase {
    func testTimedPauseEnds() {
        let now = Date()
        let pause = PauseState.pausedUntil(now)
        XCTAssertEqual(pause.resolved(at: now.addingTimeInterval(-1)), pause)
        XCTAssertEqual(pause.resolved(at: now), .running)
    }

    func testOpenEndedPauseDoesNotEnd() {
        XCTAssertEqual(PauseState.paused.resolved(at: .distantFuture), .paused)
    }
}

final class PromptStyleTests: XCTestCase {
    func testEveryPositionStaysInsideTheScreenArea() {
        // A second display can have a negative origin.
        let area = CGRect(x: -759, y: 1080, width: 3440, height: 1409)
        let size = CGSize(width: 640, height: 90)
        for position in PromptPosition.allCases {
            let frame = CGRect(origin: position.origin(for: size, in: area), size: size)
            XCTAssertTrue(area.contains(frame), position.name)
        }
    }

    func testWhiteTextIsReadableOnEveryColor() {
        for color in PromptColor.allCases {
            XCTAssertGreaterThanOrEqual(color.contrastWithWhite, 4.5, color.name)
        }
    }
}
