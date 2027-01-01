import Foundation

/// Limits feedback requests, not simulation events or physical measurements.
struct FeedbackRateLimiter {
    let minimumInterval: TimeInterval
    private(set) var lastAcceptedTime: TimeInterval?

    mutating func allow(at now: TimeInterval) -> Bool {
        guard now.isFinite, now >= 0, minimumInterval.isFinite, minimumInterval > 0 else { return false }
        if let lastAcceptedTime, now - lastAcceptedTime < minimumInterval { return false }
        lastAcceptedTime = now
        return true
    }

    mutating func reset() { lastAcceptedTime = nil }
}

enum HapticPreference {
    static let key = "hapticsEnabled"

    static func enabled(in defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: key) as? Bool ?? true
    }
}
