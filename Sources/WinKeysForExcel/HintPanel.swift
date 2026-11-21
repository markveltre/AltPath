import AppKit
import WinKeysCore

/// A window that can never hold the keyboard: it refuses key and main status, so showing
/// it cannot take focus from Excel's grid.
final class PassivePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// Borderless, see-through, above Excel and its dialogs, on every Space, never activating.
    static func make(ignoringMouse: Bool = true) -> PassivePanel {
        let panel = PassivePanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = ignoringMouse
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        return panel
    }
}

/// The floating list of next keys. It is only ever put on screen with
/// `orderFrontRegardless`, which shows a window without activating its app, and it
/// ignores the mouse, so clicks land on whatever is underneath.
@MainActor
final class HintPanel {
    private let panel: NSPanel
    private let stack = NSStackView()
    private var hideTimer: Timer?

    private static let rowsPerColumn = 7

    init() {
        panel = PassivePanel.make()
        panel.hasShadow = true

        // A system material and system label colours: both follow light and dark mode.
        let background = NSVisualEffectView()
        background.material = .menu
        background.state = .active
        background.blendingMode = .behindWindow
        background.wantsLayer = true
        background.layer?.cornerRadius = 10
        background.layer?.masksToBounds = true

        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)
        stack.translatesAutoresizingMaskIntoConstraints = false
        background.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: background.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            stack.topAnchor.constraint(equalTo: background.topAnchor),
            stack.bottomAnchor.constraint(equalTo: background.bottomAnchor),
        ])
        panel.contentView = background
    }

    var isVisible: Bool { panel.isVisible }
    var isKeyOrMain: Bool { panel.isKeyWindow || panel.isMainWindow }

    func show(typed: [String], items: [HintItem], excelPID: pid_t?) {
        let header = Self.label((["Alt"] + typed).joined(separator: "  "), font: .systemFont(ofSize: 11, weight: .semibold), color: .secondaryLabelColor)

        let columns = NSStackView()
        columns.orientation = .horizontal
        columns.alignment = .top
        columns.spacing = 18
        for start in stride(from: 0, to: items.count, by: Self.rowsPerColumn) {
            let grid = NSGridView(views: items[start..<min(start + Self.rowsPerColumn, items.count)].map(Self.row))
            grid.rowSpacing = 3
            grid.columnSpacing = 7
            grid.column(at: 0).xPlacement = .center
            columns.addArrangedSubview(grid)
        }
        present([header, columns], excelPID: excelPID, hideAfter: nil)
    }

    /// One line shown briefly: the command that just ran, or why nothing did.
    func flash(_ text: String, for duration: TimeInterval, excelPID: pid_t?) {
        let line = Self.label(text, font: .systemFont(ofSize: 13, weight: .medium), color: .labelColor)
        present([line], excelPID: excelPID, hideAfter: duration)
    }

    func hide() {
        hideTimer?.invalidate()
        hideTimer = nil
        panel.orderOut(nil)
    }

    private func present(_ views: [NSView], excelPID: pid_t?, hideAfter: TimeInterval?) {
        hideTimer?.invalidate()
        hideTimer = nil
        stack.setViews(views, in: .top)

        let size = stack.fittingSize
        let area = excelPID.flatMap(Self.frontWindowFrame) ?? NSScreen.main?.visibleFrame ?? .zero
        let screens = NSScreen.screens
        let home = HintPlacement.screen(for: area, among: screens.map(\.frame))
        let screen = screens.first { $0.frame == home }?.visibleFrame ?? area
        var origin = NSPoint(x: area.midX - size.width / 2, y: area.minY + 56)
        origin.x = min(max(origin.x, screen.minX + 8), screen.maxX - size.width - 8)
        origin.y = min(max(origin.y, screen.minY + 8), screen.maxY - size.height - 8)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.orderFrontRegardless()

        if let hideAfter {
            let timer = Timer(timeInterval: hideAfter, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated { self?.hide() }
            }
            RunLoop.main.add(timer, forMode: .common)
            hideTimer = timer
        }
    }

    private static func row(_ item: HintItem) -> [NSView] {
        let off = item.kind == .off
        let key = label(item.key, font: .monospacedSystemFont(ofSize: 13, weight: .bold), color: off ? .tertiaryLabelColor : .labelColor)
        let text: String = switch item.kind {
        case .command: item.label
        case .off: item.label + " (off)"
        case .group: item.label + " ›"
        }
        let name = label(text, font: .systemFont(ofSize: 12), color: off ? .tertiaryLabelColor : item.kind == .group ? .secondaryLabelColor : .labelColor)
        name.lineBreakMode = .byTruncatingTail
        name.widthAnchor.constraint(lessThanOrEqualToConstant: 210).isActive = true
        return [key, name]
    }

    private static func label(_ text: String, font: NSFont, color: NSColor) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = font
        field.textColor = color
        return field
    }

    /// The frame of Excel's frontmost ordinary window, in AppKit screen coordinates. Asked
    /// of the window server, not of Excel, so it answers at once even when Excel is busy.
    private static func frontWindowFrame(of pid: pid_t) -> NSRect? {
        guard let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[CFString: Any]],
              let primaryHeight = NSScreen.screens.first?.frame.height else { return nil }
        for window in windows {
            guard window[kCGWindowOwnerPID] as? pid_t == pid, window[kCGWindowLayer] as? Int == 0,
                  let bounds = window[kCGWindowBounds] as? NSDictionary, let rect = CGRect(dictionaryRepresentation: bounds),
                  rect.width > 200, rect.height > 200 else { continue }
            return NSRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
        }
        return nil
    }
}
