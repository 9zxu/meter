/// Fires on each sample where usage is above `threshold` and rose at least `step` since the previous sample.
public struct MemoryAlert: Sendable {
    public var threshold: Double
    public var step: Double
    private var last: Double?

    public init(threshold: Double = 0.9, step: Double = 0.01) {
        self.threshold = threshold
        self.step = step
    }

    /// Returns the rise since the previous sample when it should notify.
    public mutating func check(_ usage: Double) -> Double? {
        defer { last = usage }
        guard let last, usage > threshold else { return nil }
        let rise = usage - last
        return rise >= step - 1e-9 ? rise : nil
    }
}
