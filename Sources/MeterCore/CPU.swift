import Foundation
import IOKit

let machHost = mach_host_self()

/// Cumulative scheduler ticks of one core; wraps at 2^32.
public struct CoreTicks: Equatable, Sendable {
    public var busy: UInt32
    public var idle: UInt32

    public init(busy: UInt32, idle: UInt32) {
        self.busy = busy
        self.idle = idle
    }
}

public enum CoreKind: Sendable {
    case performance, efficiency
}

public enum CPU {
    public static func ticks() -> [CoreTicks]? {
        var cores: natural_t = 0
        var info: processor_info_array_t?
        var count: mach_msg_type_number_t = 0
        guard host_processor_info(machHost, PROCESSOR_CPU_LOAD_INFO, &cores, &info, &count) == KERN_SUCCESS,
              let info else { return nil }
        defer {
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info),
                          vm_size_t(Int(count) * MemoryLayout<integer_t>.stride))
        }
        return (0..<Int(cores)).map { core in
            func tick(_ state: Int32) -> UInt32 { UInt32(bitPattern: info[Int(CPU_STATE_MAX) * core + Int(state)]) }
            return CoreTicks(busy: tick(CPU_STATE_USER) &+ tick(CPU_STATE_SYSTEM) &+ tick(CPU_STATE_NICE),
                             idle: tick(CPU_STATE_IDLE))
        }
    }

    /// Busy fraction (0...1) of each core between two samples.
    public static func usage(from old: [CoreTicks], to new: [CoreTicks]) -> [Double] {
        zip(old, new).map { a, b in
            let busy = Double(b.busy &- a.busy)
            let total = busy + Double(b.idle &- a.idle)
            return total > 0 ? busy / total : 0
        }
    }

    /// Core kind by logical CPU id, read from the device tree; empty where the tree has no cluster types.
    public static func coreKinds() -> [Int: CoreKind] {
        let cpus = IORegistryEntryFromPath(kIOMainPortDefault, "IODeviceTree:/cpus")
        guard cpus != 0 else { return [:] }
        defer { IOObjectRelease(cpus) }
        var iterator: io_iterator_t = 0
        guard IORegistryEntryGetChildIterator(cpus, "IODeviceTree", &iterator) == KERN_SUCCESS else { return [:] }
        defer { IOObjectRelease(iterator) }
        var kinds: [Int: CoreKind] = [:]
        IOKitUtil.forEach(iterator) { cpu in
            guard let id = IOKitUtil.property(cpu, "logical-cpu-id") as? Int,
                  let data = IOKitUtil.property(cpu, "cluster-type") as? Data else { return }
            switch String(decoding: data.prefix { $0 != 0 }, as: UTF8.self) {
            case "P": kinds[id] = .performance
            case "E": kinds[id] = .efficiency
            default: break
            }
        }
        return kinds
    }
}

enum IOKitUtil {
    static func forEach(_ iterator: io_iterator_t, _ body: (io_object_t) -> Void) {
        var entry = IOIteratorNext(iterator)
        while entry != 0 {
            body(entry)
            IOObjectRelease(entry)
            entry = IOIteratorNext(iterator)
        }
    }

    static func property(_ entry: io_registry_entry_t, _ key: String) -> Any? {
        IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    }
}
