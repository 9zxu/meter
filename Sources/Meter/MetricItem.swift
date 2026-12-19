import AppKit

/// A menu row: label, right-aligned value, and an optional usage bar in the accent color.
final class MetricItem: NSMenuItem {
    private static let valueEdge: CGFloat = 220
    private static let barSize = NSSize(width: 56, height: 6)

    private var label = ""
    private(set) var value = "—"
    private var fraction: Double?
    private var hasBar = false

    /// The bar turns white on the highlighted row, where the accent color is the background.
    var showsHighlight = false {
        didSet { if showsHighlight != oldValue { render() } }
    }

    convenience init(_ label: String, bar: Bool) {
        self.init(title: label, action: nil, keyEquivalent: "")
        self.label = label
        hasBar = bar
        render()
    }

    func update(_ value: String, fraction: Double? = nil) {
        guard value != self.value || fraction != self.fraction else { return }
        self.value = value
        self.fraction = fraction
        render()
    }

    private func render() {
        let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.menuFont(ofSize: 0).pointSize, weight: .regular)
        let style = NSMutableParagraphStyle()
        style.tabStops = [NSTextTab(textAlignment: .right, location: Self.valueEdge),
                          NSTextTab(textAlignment: .left, location: Self.valueEdge + 10)]
        let text = NSMutableAttributedString(string: "\(label)\t\(value)")
        if hasBar {
            let attachment = NSTextAttachment()
            attachment.image = Self.bar(fraction ?? 0, highlighted: showsHighlight)
            attachment.bounds = CGRect(origin: CGPoint(x: 0, y: (font.capHeight - Self.barSize.height) / 2),
                                       size: Self.barSize)
            text.append(NSAttributedString(string: "\t"))
            text.append(NSAttributedString(attachment: attachment))
        }
        text.addAttributes([.font: font, .paragraphStyle: style], range: NSRange(location: 0, length: text.length))
        attributedTitle = text
    }

    private static func bar(_ fraction: Double, highlighted: Bool) -> NSImage {
        NSImage(size: barSize, flipped: false) { rect in
            let radius = rect.height / 2
            (highlighted ? NSColor.white.withAlphaComponent(0.35) : NSColor.quaternaryLabelColor).setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            let clamped = min(max(fraction, 0), 1)
            if clamped > 0 {
                var filled = rect
                filled.size.width = max(rect.height, rect.width * clamped)
                (highlighted ? NSColor.white : NSColor.controlAccentColor).setFill()
                NSBezierPath(roundedRect: filled, xRadius: radius, yRadius: radius).fill()
            }
            return true
        }
    }
}
