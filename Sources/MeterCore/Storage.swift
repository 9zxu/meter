import Foundation

public struct StorageInfo: Equatable, Sendable {
    public var used: UInt64
    public var total: UInt64
}

public enum Storage {
    /// Used space as Finder counts it: purgeable space is free.
    public static func sample(volume: URL = URL(fileURLWithPath: "/")) -> StorageInfo? {
        guard let values = try? volume.resourceValues(forKeys: [.volumeTotalCapacityKey,
                                                                .volumeAvailableCapacityForImportantUsageKey]),
              let total = values.volumeTotalCapacity,
              let available = values.volumeAvailableCapacityForImportantUsage,
              total > 0 else { return nil }
        let free = UInt64(max(0, min(available, Int64(total))))
        return StorageInfo(used: UInt64(total) - free, total: UInt64(total))
    }
}
