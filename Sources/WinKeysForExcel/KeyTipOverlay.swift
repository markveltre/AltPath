import AppKit
import WinKeysCore

/// Draws the badges. Flipped, so its coordinates run like Accessibility's: y grows downward.
private final class BadgeCanvas: NSView {
    var badges: [(badge: KeyTipBadge, point: NSPoint)] = [] {
        didSet { needsDisplay = true }
    }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        // System colours, resolved at draw time: dark badge with light letter in light mode,
        // the reverse in dark mode.
        let font = NSFont.monospacedSystemFont(ofSize: 11, weight: .bold)
        for (badge, point) in badges {
            let text = NSAttributedString(string: badge.key, attributes: [.font: font, .foregroundColor: NSColor.textBackgroundColor])
            let size = text.size()
            var box = NSRect(x: 0, y: 0, width: max(17, size.width + 9), height: 17)
            // Centred on the control's bottom edge, like a Windows KeyTip, and kept on the canvas.
            box.origin.x = min(max(point.x - box.width / 2, 0), bounds.width - box.width)
            box.origin.y = min(max(point.y - 11, 0), bounds.height - box.height)
            let shape = NSBezierPath(roundedRect: box, xRadius: 4, yRadius: 4)
            (badge.isOff ? NSColor.systemGray : NSColor.labelColor).setFill()
            shape.fill()
            NSColor.textBackgroundColor.setStroke()
            shape.lineWidth = 1
            shape.stroke()
            text.draw(at: NSPoint(x: box.midX - size.width / 2, y: box.midY - size.height / 2))
        }
    }
}

/// The KeyTip badges on Excel's ribbon: a see-through window laid exactly over Excel's
/// window. Like the hint panel it can never hold the keyboard, never activates the app,
/// and lets every click through.
@MainActor
final class KeyTipOverlay {
    private let panel = PassivePanel.make()
    private let canvas = BadgeCanvas()

    init() {
        panel.hasShadow = false
        // Above an open ribbon drop-down too, whose items get badges.
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue + 1)
        panel.contentView = canvas
    }

    var isVisible: Bool { panel.isVisible }
    var isKeyOrMain: Bool { panel.isKeyWindow || panel.isMainWindow }

    /// `window` and the badges' anchors are in Accessibility's screen coordinates (origin top left).
    func show(_ badges: [KeyTipBadge], over window: CGRect) {
        guard let primaryHeight = NSScreen.screens.first?.frame.height, !badges.isEmpty else {
            hide()
            return
        }
        panel.setFrame(NSRect(x: window.minX, y: primaryHeight - window.maxY, width: window.width, height: window.height), display: false)
        canvas.badges = badges.map { ($0, NSPoint(x: $0.anchor.x - window.minX, y: $0.anchor.y - window.minY)) }
        panel.orderFrontRegardless()
    }

    func hide() {
        panel.orderOut(nil)
    }
}
