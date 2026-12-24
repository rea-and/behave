import Foundation

struct Sentence: Identifiable, Equatable {
    let id = UUID()
    var text: String
}

/// The user's settings, saved to `UserDefaults` as they change.
final class SettingsStore: ObservableObject {
    static let defaultSentences = [
        "Take a deep breath",
        "Stretch your legs",
        "Drink some water",
        "Check your posture",
        "Look away from the screen",
        "Do a quick exercise",
        "Take a short walk",
        "Practice mindfulness",
        "Review your goals",
        "Express gratitude"
    ]
    static let frequencyRange = 1.0...60.0
    static let durationRange = 2.0...15.0

    private enum Key {
        static let frequency = "frequency"
        static let sentences = "sentences"
        static let duration = "duration"
        static let position = "position"
        static let color = "color"
        static let quietHoursEnabled = "quietHoursEnabled"
        static let quietHoursStart = "quietHoursStart"
        static let quietHoursEnd = "quietHoursEnd"
        static let skipWhenAway = "skipWhenAway"
        static let hideWhenPresenting = "hideWhenPresenting"
    }

    private let defaults: UserDefaults

    /// Minutes between prompts.
    @Published var frequency: Double { didSet { defaults.set(frequency, forKey: Key.frequency) } }
    /// Seconds a prompt stays on screen.
    @Published var duration: Double { didSet { defaults.set(duration, forKey: Key.duration) } }
    @Published var position: PromptPosition { didSet { defaults.set(position.rawValue, forKey: Key.position) } }
    @Published var color: PromptColor { didSet { defaults.set(color.rawValue, forKey: Key.color) } }
    @Published var quietHoursEnabled: Bool { didSet { defaults.set(quietHoursEnabled, forKey: Key.quietHoursEnabled) } }
    @Published var quietHours: QuietHours {
        didSet {
            defaults.set(quietHours.start, forKey: Key.quietHoursStart)
            defaults.set(quietHours.end, forKey: Key.quietHoursEnd)
        }
    }
    @Published var skipWhenAway: Bool { didSet { defaults.set(skipWhenAway, forKey: Key.skipWhenAway) } }
    @Published var hideWhenPresenting: Bool { didSet { defaults.set(hideWhenPresenting, forKey: Key.hideWhenPresenting) } }
    /// May hold blank rows while the user is typing. Use `activeSentences` to show prompts.
    @Published var sentences: [Sentence] { didSet { defaults.set(activeSentences, forKey: Key.sentences) } }

    var activeSentences: [String] { SentenceParser.clean(sentences.map(\.text)) }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        func number(_ key: String, default value: Double, in range: ClosedRange<Double>) -> Double {
            let saved = defaults.object(forKey: key) as? Double ?? value
            return min(max(saved, range.lowerBound), range.upperBound)
        }
        func minute(_ key: String, default value: Int) -> Int {
            let saved = defaults.object(forKey: key) as? Int ?? value
            return (0..<24 * 60).contains(saved) ? saved : value
        }

        frequency = number(Key.frequency, default: 10, in: Self.frequencyRange)
        duration = number(Key.duration, default: 3, in: Self.durationRange)
        position = defaults.string(forKey: Key.position).flatMap(PromptPosition.init) ?? .bottomLeft
        color = defaults.string(forKey: Key.color).flatMap(PromptColor.init) ?? .green
        quietHoursEnabled = defaults.bool(forKey: Key.quietHoursEnabled)
        quietHours = QuietHours(
            start: minute(Key.quietHoursStart, default: 22 * 60),
            end: minute(Key.quietHoursEnd, default: 8 * 60)
        )
        skipWhenAway = defaults.object(forKey: Key.skipWhenAway) as? Bool ?? true
        hideWhenPresenting = defaults.object(forKey: Key.hideWhenPresenting) as? Bool ?? true
        sentences = (defaults.stringArray(forKey: Key.sentences) ?? Self.defaultSentences).map { Sentence(text: $0) }
    }

    func isQuiet(at date: Date) -> Bool {
        quietHoursEnabled && quietHours.contains(date)
    }
}
