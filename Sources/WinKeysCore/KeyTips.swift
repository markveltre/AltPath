import CoreGraphics

/// Where on Excel's ribbon the badge for a key belongs.
public enum TipAnchor: Equatable, Sendable {
    case tab(String)
    /// `role`: only set when two controls on the tab share the title.
    case control(tab: String, title: String, role: String?)

    public var tab: String {
        switch self {
        case .tab(let name), .control(let name, _, _): name
        }
    }
}

extension SequenceTable {
    /// The ribbon home of the last key of `path`, taken from the first sequence that
    /// starts with `path` and names one. Nil: the key is shown in the floating panel.
    public func tipAnchor(for path: [String]) -> TipAnchor? {
        guard let level = path.indices.last else { return nil }
        for sequence in sequences where sequence.keys.starts(with: path) && sequence.tips.count > level && !sequence.tips[level].isEmpty {
            let tip = sequence.tips[level]
            if level == 0 { return .tab(tip) }
            let parts = tip.split(separator: ":", maxSplits: 1).map(String.init)
            return parts.count == 2 && parts[0].hasPrefix("AX")
                ? .control(tab: sequence.tips[0], title: parts[1], role: parts[0])
                : .control(tab: sequence.tips[0], title: tip, role: nil)
        }
        return nil
    }
}

/// One thing read from Excel's ribbon through Accessibility. Frames are in screen
/// coordinates with the origin at the top left, as Accessibility reports them.
public struct RibbonElement: Equatable, Sendable {
    public let title: String
    public let description: String
    public let role: String
    public let frame: CGRect
    public let isTab: Bool
    /// For a control: the title of the ribbon tab it was read from.
    public let tab: String

    public init(title: String, description: String = "", role: String, frame: CGRect, isTab: Bool = false, tab: String = "") {
        self.tab = tab
        self.title = title
        self.description = description
        self.role = role
        self.frame = frame
        self.isTab = isTab
    }

    func matches(_ anchor: TipAnchor) -> Bool {
        switch anchor {
        case .tab(let name):
            return isTab && title == name
        case .control(let wantedTab, let wanted, let wantedRole):
            // Some controls (the Zoom box) carry their name as a description only.
            let named = title == wanted || (title.isEmpty && description == wanted)
            return !isTab && tab == wantedTab && named && (wantedRole == nil || wantedRole == role)
        }
    }
}

public struct KeyTipBadge: Equatable, Sendable {
    public let key: String
    public let isOff: Bool
    /// Middle of the control's bottom edge, where Windows puts a KeyTip.
    public let anchor: CGPoint
}

public enum KeyTipLayout {
    /// Splits the next keys into those that get a badge on the ribbon and those left for
    /// the floating panel. A key is only badged when exactly one control on its own tab
    /// matches, has a real size and lies inside the visible ribbon; so every key always
    /// ends up in exactly one of the two places.
    public static func place(
        items: [HintItem], after typed: [String], table: SequenceTable, elements: [RibbonElement], visible: CGRect
    ) -> (badges: [KeyTipBadge], panel: [HintItem]) {
        var badges: [KeyTipBadge] = []
        var panel: [HintItem] = []
        for item in items {
            let matching = table.tipAnchor(for: typed + [item.key]).map { anchor in elements.filter { $0.matches(anchor) } } ?? []
            if matching.count == 1, let element = matching.first, isShown(element.frame, in: visible) {
                badges.append(KeyTipBadge(key: item.key, isOff: item.kind == .off, anchor: CGPoint(x: element.frame.midX, y: element.frame.maxY)))
            } else {
                panel.append(item)
            }
        }
        return (badges, panel)
    }

    static func isShown(_ frame: CGRect, in visible: CGRect) -> Bool {
        frame.width >= 4 && frame.height >= 4 && visible.contains(CGPoint(x: frame.midX, y: frame.midY))
    }
}
