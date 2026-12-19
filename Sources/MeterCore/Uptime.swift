import Foundation

public enum Uptime {
    /// Wall-clock time since boot, sleep included.
    public static func seconds(now: Date = Date()) -> TimeInterval? {
        var boot = timeval()
        var size = MemoryLayout<timeval>.size
        guard sysctlbyname("kern.boottime", &boot, &size, nil, 0) == 0, boot.tv_sec > 0 else { return nil }
        return now.timeIntervalSince1970 - (Double(boot.tv_sec) + Double(boot.tv_usec) / 1_000_000)
    }
}

/// Fires once uptime passes `limit`, then again every `every` while it stays past.
public struct UptimeAlert: Sendable {
    public var limit: TimeInterval
    public var every: TimeInterval
    private var lastFired: TimeInterval?

    public init(limit: TimeInterval = 20 * 86_400, every: TimeInterval = 86_400) {
        self.limit = limit
        self.every = every
    }

    public mutating func check(_ uptime: TimeInterval) -> Bool {
        guard uptime > limit else { return false }
        if let lastFired, uptime - lastFired < every { return false }
        lastFired = uptime
        return true
    }
}
