import AppKit
import MeterCore
import UserNotifications

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private static let interval: TimeInterval = 2
    private static let storageEvery = 15

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let sampler = Sampler()
    private var ticksSinceStorage = 0
    private var memoryAlert = MemoryAlert()
    private var uptimeAlert = UptimeAlert()
    private var highlighted: [ObjectIdentifier: MetricItem] = [:]

    private let cpu = MetricItem("CPU", bar: true)
    private let gpu = MetricItem("GPU", bar: true)
    private let memory = MetricItem("Memory", bar: true)
    private let swap = MetricItem("Swap in Use", bar: true)
    private let storage = MetricItem("Storage", bar: true)
    private let received = MetricItem("Network Received", bar: false)
    private let sent = MetricItem("Network Sent", bar: false)
    private let uptime = MetricItem("Uptime", bar: false)
    private var cores: [(id: Int, item: MetricItem)] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem.button?.font = .monospacedDigitSystemFont(ofSize: NSFont.menuBarFont(ofSize: 0).pointSize,
                                                             weight: .regular)
        cpu.submenu = makeMenu(coreItems())
        memory.submenu = makeMenu([swap])

        let open = NSMenuItem(title: "Open Activity Monitor", action: #selector(openActivityMonitor), keyEquivalent: "")
        open.target = self
        let quit = NSMenuItem(title: "Quit Meter", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = makeMenu([cpu, gpu, memory, storage, received, sent, uptime, .separator(), open, quit])

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        update()
        let timer = Timer(timeInterval: Self.interval, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        timer.tolerance = Self.interval / 10
        RunLoop.main.add(timer, forMode: .common)
    }

    private func makeMenu(_ items: [NSMenuItem]) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        items.forEach(menu.addItem)
        return menu
    }

    /// Performance cores first, then efficiency cores, each under a section header.
    private func coreItems() -> [NSMenuItem] {
        let count = CPU.ticks()?.count ?? 0
        let kinds = CPU.coreKinds()
        let groups: [(title: String?, ids: [Int])] = kinds.isEmpty
            ? [(nil, Array(0..<count))]
            : [("Performance Cores", (0..<count).filter { kinds[$0] == .performance }),
               ("Efficiency Cores", (0..<count).filter { kinds[$0] == .efficiency })]
        var items: [NSMenuItem] = []
        for group in groups where !group.ids.isEmpty {
            if let title = group.title { items.append(.sectionHeader(title: title)) }
            for (n, id) in group.ids.enumerated() {
                let item = MetricItem("Core \(n + 1)", bar: true)
                cores.append((id, item))
                items.append(item)
            }
        }
        return items
    }

    @objc private func tick() {
        sampler.refresh()
        ticksSinceStorage += 1
        if ticksSinceStorage >= Self.storageEvery {
            ticksSinceStorage = 0
            sampler.refreshStorage()
        }
        if let m = sampler.snapshot.memory, let rise = memoryAlert.check(Double(m.used) / Double(m.total)) {
            notify("Memory usage \(Format.percent(Double(m.used) / Double(m.total)))",
                   String(format: "Up %.1f%% in the last %g s · ", rise * 100, Self.interval)
                       + "\(Format.gigabytes(m.used, base: 1024)) of \(Format.gigabytes(m.total, base: 1024))")
        }
        if let up = Uptime.seconds(), uptimeAlert.check(up) {
            notify("Restart recommended", "Your Mac has been up for \(Format.duration(up)).")
        }
        update()
    }

    private func notify(_ title: String, _ body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    private func update() {
        let s = sampler.snapshot
        cpu.update(s.cpu.map(Format.percent) ?? "—", fraction: s.cpu)
        for (id, item) in cores {
            let usage = s.cores.flatMap { id < $0.count ? $0[id] : nil }
            item.update(usage.map(Format.percent) ?? "—", fraction: usage)
        }
        gpu.update(s.gpu.map(Format.percent) ?? "—", fraction: s.gpu)

        var ram: Double?
        if let m = s.memory {
            ram = Double(m.used) / Double(m.total)
            memory.update("\(Format.gigabytes(m.used, base: 1024)) of \(Format.gigabytes(m.total, base: 1024))",
                          fraction: ram)
            swap.update("\(Format.gigabytes(m.swapUsed, base: 1024)) of \(Format.gigabytes(m.swapTotal, base: 1024))",
                        fraction: m.swapTotal > 0 ? Double(m.swapUsed) / Double(m.swapTotal) : 0)
        }
        if let d = s.storage {
            storage.update("\(Format.gigabytes(d.total - d.used, base: 1000)) left",
                           fraction: Double(d.used) / Double(d.total))
        }
        received.update(s.received.map(Format.rate) ?? "—")
        sent.update(s.sent.map(Format.rate) ?? "—")
        uptime.update(Uptime.seconds().map(Format.duration) ?? "—")

        statusItem.button?.title = "CPU \(s.cpu.map(Format.percent) ?? "—")  RAM \(ram.map(Format.percent) ?? "—")"
    }

    @objc private func openActivityMonitor() {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.ActivityMonitor") else {
            NSSound.beep()
            return
        }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }

    func menuWillOpen(_ menu: NSMenu) {
        guard menu === statusItem.menu else { return }
        sampler.refreshStorage()
        ticksSinceStorage = 0
        update()
    }

    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
        let key = ObjectIdentifier(menu)
        highlighted[key]?.showsHighlight = false
        let row = item as? MetricItem
        row?.showsHighlight = true
        highlighted[key] = row
    }

    func menuDidClose(_ menu: NSMenu) {
        highlighted.removeValue(forKey: ObjectIdentifier(menu))?.showsHighlight = false
    }
}
