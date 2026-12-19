import IOKit

public enum GPU {
    /// Device utilization (0...1) of the busiest GPU, as Activity Monitor reports it.
    public static func utilization() -> Double? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator)
                == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }
        var busiest: Double?
        IOKitUtil.forEach(iterator) { gpu in
            guard let stats = IOKitUtil.property(gpu, "PerformanceStatistics") as? [String: Any],
                  let percent = stats["Device Utilization %"] as? Int else { return }
            busiest = max(busiest ?? 0, Double(percent) / 100)
        }
        return busiest
    }
}
