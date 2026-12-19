import Foundation
import MeterCore

/// Run with: swift run meter-selftest (CommandLineTools ships no XCTest).
var failures = 0
func check(_ ok: Bool, _ message: String, line: Int = #line) {
    if !ok { failures += 1; print("FAIL line \(line): \(message)") }
}

let old = [CoreTicks(busy: 100, idle: 300), CoreTicks(busy: .max - 9, idle: 0), CoreTicks(busy: 5, idle: 5)]
let new = [CoreTicks(busy: 200, idle: 400), CoreTicks(busy: 10, idle: 20), CoreTicks(busy: 5, idle: 5)]
check(CPU.usage(from: old, to: new) == [0.5, 0.5, 0], "usage, tick wraparound, no elapsed ticks")

let a = NetworkCounters(received: 1000, sent: 5000)
let rates = Network.rates(from: a, to: NetworkCounters(received: 3000, sent: 4000), seconds: 2)
check(rates.received == 1000 && rates.sent == 0, "rates; a counter reset counts as zero")
check(Network.rates(from: a, to: a, seconds: 0) == (0, 0), "zero interval")

check(Format.percent(0.234) == "23%" && Format.percent(1.2) == "100%" && Format.percent(-1) == "0%", "percent")
check(Format.gigabytes(16 << 30, base: 1024) == "16 GB", "whole GB drops .0")
check(Format.gigabytes(10_950_000_000, base: 1024) == "10 GB", "≥ 9.95 rounds to whole")
check(Format.gigabytes(1_700_000_000, base: 1024) == "1.6 GB", "one decimal below 10")
check(Format.gigabytes(494_380_000_000, base: 1000) == "494 GB", "decimal storage")
check(Format.rate(0) == "0 KB/s" && Format.rate(900) == "0.9 KB/s" && Format.rate(85_000) == "85 KB/s", "KB/s")
check(Format.rate(999_600) == "1 MB/s" && Format.rate(1_234_000) == "1.2 MB/s", "MB/s")
check(Format.rate(2_500_000_000) == "2.5 GB/s", "GB/s")

check(Format.bytes(126_000_000) == "126 MB" && Format.bytes(5_400_000) == "5.4 MB", "MB below 1 GB")
check(Format.bytes(999_600_000) == "1 GB" && Format.bytes(12_300_000_000) == "12 GB", "GB from 1 GB")

let home = FileManager.default.temporaryDirectory.appending(path: "meter-selftest-\(UUID().uuidString)")
let caches = home.appending(path: "Library/Caches")
let support = home.appending(path: "Library/Application Support")
let keep = [caches.appending(path: "com.apple.akd"), caches.appending(path: "CloudKit"),
            caches.appending(path: "com.hnc.Discord.ShipIt"), support.appending(path: "Slack/storage")]
let cache = [caches.appending(path: "ru.keepcoder.Telegram"), support.appending(path: "Slack/Code Cache"),
             home.appending(path: ".npm/_cacache")]
for dir in keep + cache {
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    FileManager.default.createFile(atPath: dir.appending(path: "f").path, contents: Data(count: 100_000))
}
FileManager.default.createFile(atPath: caches.appending(path: "loose.db").path, contents: Data(count: 100_000))
let targets = CacheCleaner.targets(home: home)
check(Set(targets.map(\.lastPathComponent)) == ["ru.keepcoder.Telegram", "loose.db", "Code Cache", "_cacache"],
      "finds caches by rule, skips Apple caches, updates and app data")
check(CacheCleaner.clear(targets) >= 400_000, "freed bytes")
check(CacheCleaner.targets(home: home).isEmpty && keep.allSatisfy { FileManager.default.fileExists(atPath: $0.path) },
      "keeps system caches and app data")
try? FileManager.default.removeItem(at: home)

var alert = MemoryAlert()
check(alert.check(0.95) == nil, "first sample has nothing to compare")
check(alert.check(0.96) != nil, "above 90% and up 1%")
check(alert.check(0.965) == nil, "up less than 1%")
check(alert.check(0.975) != nil, "compares with the previous sample, not the last alert")
check(alert.check(0.97) == nil, "falling")
check(alert.check(0.89) == nil && alert.check(0.90) == nil, "not above 90%")
check(alert.check(0.91) != nil, "crossing 90% by 1%")

let day: TimeInterval = 86_400
var restart = UptimeAlert()
check(!restart.check(20 * day), "not past 20 days")
check(restart.check(20 * day + 60), "past 20 days")
check(!restart.check(20.5 * day), "once per day")
check(restart.check(21 * day + 60), "again a day later")

check(Format.duration(30) == "0 minutes", "under a minute")
check(Format.duration(3_660) == "1 hour 1 minute", "hours and minutes")
check(Format.duration(21 * day + 3 * 3_600 + 59) == "21 days 3 hours", "days and hours")
check(Format.duration(day + 5) == "1 day 0 hours", "zero second unit kept")
check(Uptime.seconds().map { $0 > 0 } == true, "live uptime")

let sampler = Sampler()
Thread.sleep(forTimeInterval: 0.3)
sampler.refresh()
let s = sampler.snapshot
check(s.cores.map { !$0.isEmpty && $0.allSatisfy { (0...1).contains($0) } } == true, "live cores")
check(s.memory.map { $0.used > 0 && $0.used <= $0.total && $0.swapUsed <= $0.swapTotal } == true, "live memory")
check(s.storage.map { $0.used > 0 && $0.used <= $0.total } == true, "live storage")
check(s.received != nil && s.sent != nil, "live network")
check(s.gpu.map { (0...1).contains($0) } ?? true, "live gpu")
check(CPU.coreKinds().count == s.cores?.count || CPU.coreKinds().isEmpty, "core kinds cover every core")

print(s)
print(failures == 0 ? "all checks passed" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
