import Foundation

public struct Snapshot: Sendable {
    /// Busy fraction per logical CPU; nil until two samples exist.
    public var cores: [Double]?
    public var gpu: Double?
    public var memory: MemoryInfo?
    public var storage: StorageInfo?
    /// Bytes per second; nil until two samples exist.
    public var received: Double?
    public var sent: Double?

    public var cpu: Double? {
        guard let cores, !cores.isEmpty else { return nil }
        return cores.reduce(0, +) / Double(cores.count)
    }
}

/// Keeps the previous counters so each `refresh` reports rates since the last one.
public final class Sampler {
    public private(set) var snapshot = Snapshot()
    private var ticks: [CoreTicks]?
    private var network: (counters: NetworkCounters, time: TimeInterval)?

    public init() {
        ticks = CPU.ticks()
        if let counters = Network.counters() { network = (counters, ProcessInfo.processInfo.systemUptime) }
        snapshot.gpu = GPU.utilization()
        snapshot.memory = Memory.sample()
        refreshStorage()
    }

    public func refresh() {
        if let new = CPU.ticks() {
            if let ticks { snapshot.cores = CPU.usage(from: ticks, to: new) }
            ticks = new
        }
        let now = ProcessInfo.processInfo.systemUptime
        if let new = Network.counters() {
            if let network {
                let rates = Network.rates(from: network.counters, to: new, seconds: now - network.time)
                snapshot.received = rates.received
                snapshot.sent = rates.sent
            }
            network = (new, now)
        }
        snapshot.gpu = GPU.utilization()
        snapshot.memory = Memory.sample()
    }

    /// Separate because the volume query is slower and the value changes slowly.
    public func refreshStorage() {
        snapshot.storage = Storage.sample()
    }
}
