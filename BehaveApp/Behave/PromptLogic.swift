import Foundation

/// Reads a list of sentences from the contents of a text file.
enum SentenceParser {
    enum ParseError: LocalizedError, Equatable {
        case notUTF8
        case empty

        var errorDescription: String? {
            switch self {
            case .notUTF8: return "The file isn't UTF-8 text. Save it as UTF-8 and try again."
            case .empty: return "The file doesn't contain any sentences."
            }
        }
    }

    /// Returns one sentence per non-blank line.
    static func parse(_ data: Data) throws -> [String] {
        guard var content = String(data: data, encoding: .utf8) else { throw ParseError.notUTF8 }
        if content.hasPrefix("\u{FEFF}") { content.removeFirst() }

        let sentences = clean(content.components(separatedBy: .newlines))
        guard !sentences.isEmpty else { throw ParseError.empty }
        return sentences
    }

    static func clean(_ sentences: [String]) -> [String] {
        sentences
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

/// Picks random sentences without showing the same one twice in a row.
struct SentencePicker {
    static let fallback = "Take a break"

    private var last: String?

    mutating func next(from sentences: [String]) -> String {
        let candidates = sentences.filter { $0 != last }
        let choice = candidates.randomElement() ?? sentences.first ?? Self.fallback
        last = choice
        return choice
    }
}

/// A daily time range, in minutes since midnight. It may run past midnight.
struct QuietHours: Equatable {
    var start: Int
    var end: Int

    /// The start is included and the end is not. Equal times mean an empty range.
    func contains(minuteOfDay minute: Int) -> Bool {
        if start <= end { return minute >= start && minute < end }
        return minute >= start || minute < end
    }

    func contains(_ date: Date, calendar: Calendar = .current) -> Bool {
        contains(minuteOfDay: Self.minuteOfDay(date, calendar: calendar))
    }

    static func minuteOfDay(_ date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}

enum PauseState: Equatable {
    case running
    case paused
    case pausedUntil(Date)

    var isPaused: Bool { self != .running }

    /// The state at `date`, once a timed pause that has run out is taken into account.
    func resolved(at date: Date) -> PauseState {
        if case .pausedUntil(let end) = self, end <= date { return .running }
        return self
    }
}
