import Darwin
import Foundation

public struct MemoryInfo: Equatable, Sendable {
    public var used: UInt64
    public var total: UInt64
    public var swapUsed: UInt64
    public var swapTotal: UInt64
}

public enum Memory {
    /// Used memory as Activity Monitor counts it: app memory + wired + compressed.
    public static func sample() -> MemoryInfo? {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(machHost, HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let page = UInt64(getpagesize())
        let app = UInt64(stats.internal_page_count) - min(UInt64(stats.purgeable_count), UInt64(stats.internal_page_count))
        let used = (app + UInt64(stats.wire_count) + UInt64(stats.compressor_page_count)) * page

        var swap = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        if sysctlbyname("vm.swapusage", &swap, &size, nil, 0) != 0 { swap = xsw_usage() }
        return MemoryInfo(used: used, total: ProcessInfo.processInfo.physicalMemory,
                          swapUsed: swap.xsu_used, swapTotal: swap.xsu_total)
    }
}
