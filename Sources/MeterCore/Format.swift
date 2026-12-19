import Foundation

public enum Format {
    public static func percent(_ fraction: Double) -> String {
        "\(Int((min(max(fraction, 0), 1) * 100).rounded()))%"
    }

    /// Memory uses binary units (base 1024), storage decimal (base 1000), as macOS shows them.
    public static func gigabytes(_ bytes: UInt64, base: Double) -> String {
        number(Double(bytes) / (base * base * base)) + " GB"
    }

    /// Decimal bytes in MB below 1 GB, GB above.
    public static func bytes(_ bytes: UInt64) -> String {
        bytes < 999_500_000 ? number(Double(bytes) / 1e6) + " MB" : gigabytes(bytes, base: 1000)
    }

    public static func rate(_ bytesPerSecond: Double) -> String {
        let kilo = max(bytesPerSecond, 0) / 1000
        if kilo < 999.5 { return number(kilo) + " KB/s" }
        let mega = kilo / 1000
        if mega < 999.5 { return number(mega) + " MB/s" }
        return number(mega / 1000) + " GB/s"
    }

    /// The two largest units, e.g. "21 days 3 hours" or "5 hours 12 minutes".
    public static func duration(_ seconds: TimeInterval) -> String {
        let minutes = Int(max(seconds, 0)) / 60
        let parts = [(minutes / 1440, "day"), (minutes / 60 % 24, "hour"), (minutes % 60, "minute")]
        let start = parts.firstIndex { $0.0 > 0 } ?? 2
        return parts[start..<min(start + 2, 3)]
            .map { "\($0.0) \($0.1)\($0.0 == 1 ? "" : "s")" }
            .joined(separator: " ")
    }

    /// One decimal below 10, whole numbers above; drops a trailing ".0".
    static func number(_ value: Double) -> String {
        if value >= 9.95 { return String(Int(value.rounded())) }
        let text = String(format: "%.1f", value)
        return text.hasSuffix(".0") ? String(text.dropLast(2)) : text
    }
}
