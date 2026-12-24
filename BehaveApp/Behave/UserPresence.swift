import AppKit

/// Works out whether the user is likely to see a prompt.
enum UserPresence {
    static let idleLimit: TimeInterval = 5 * 60

    static var isAway: Bool {
        isScreenLocked || CGDisplayIsAsleep(CGMainDisplayID()) != 0 || idleTime >= idleLimit
    }

    /// True when the displays are mirrored, which usually means a projector or a shared TV.
    static var isMirroringDisplays: Bool {
        CGDisplayIsInMirrorSet(CGMainDisplayID()) != 0
    }

    private static var idleTime: TimeInterval {
        // All bits set is kCGAnyInputEventType, which Swift does not import.
        guard let anyInput = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }

    private static var isScreenLocked: Bool {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        return session?["CGSSessionScreenIsLocked"] as? Bool ?? false
    }
}
