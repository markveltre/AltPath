import CoreGraphics

/// A ribbon control's name as written in sequences.json: its title, optionally followed by
/// "@" and its help text, for the few controls whose title is shared with another control
/// of the same role ("View@View Gridlines" and "View@View Headings" on Page Layout).
public struct RibbonControlName: Equatable, Sendable {
    public let title: String
    public let help: String?

    public init(_ written: String) {
        let parts = written.split(separator: "@", maxSplits: 1).map(String.init)
        title = parts.first ?? ""
        help = parts.count == 2 ? parts[1] : nil
    }

    /// Some controls (the Zoom and Font boxes) carry their name as a description only.
    public func matches(title: String, description: String, help: String) -> Bool {
        let named = title == self.title || (title.isEmpty && description == self.title)
        return named && (self.help == nil || self.help == help)
    }
}

/// Where on Excel's ribbon the badge for a key belongs.
public enum TipAnchor: Equatable, Sendable {
    case tab(String)
    /// `role`: only set when two controls on the tab share the title. A role of
    /// "AXMenuItem" is an item of a ribbon drop-down that is open at the time.
    case control(tab: String, title: String, role: String?)

    public var tab: String {
        switch self {
        case .tab(let name), .control(let name, _, _): name
        }
    }
}

extension SequenceTable {
    /// The ribbon home of the last key of `path`, taken from the first sequence that
    /// starts with `path` and names one. Nil: the key has no badge of its own.
    public func tipAnchor(for path: [String]) -> TipAnchor? {
        guard let level = path.indices.last else { return nil }
        if let dialogTitle {
            // A dialog's table: each tip is one of that dialog's controls ("AXRadioButton:Values"),
            // matched like a control on a ribbon tab whose name is the dialog's title.
            for sequence in sequences where sequence.keys.starts(with: path) && sequence.tips.count > level && !sequence.tips[level].isEmpty {
                let parts = sequence.tips[level].split(separator: ":", maxSplits: 1).map(String.init)
                return parts.count == 2 && parts[0].hasPrefix("AX")
                    ? .control(tab: dialogTitle, title: parts[1], role: parts[0])
                    : .control(tab: dialogTitle, title: sequence.tips[level], role: nil)
            }
            return nil
        }
        for sequence in sequences where sequence.keys.starts(with: path) && sequence.tips.count > level && !sequence.tips[level].isEmpty {
            let tip = sequence.tips[level]
            // The tab is the first tip given: tips[0], or tips[1] for a two-letter tab
            // KeyTip such as Windows' "JI" for Draw.
            guard let tabLevel = sequence.tips.firstIndex(where: { !$0.isEmpty }) else { continue }
            if level == tabLevel { return .tab(tip) }
            let tab = sequence.tips[tabLevel]
            let parts = tip.split(separator: ":", maxSplits: 1).map(String.init)
            return parts.count == 2 && parts[0].hasPrefix("AX")
                ? .control(tab: tab, title: parts[1], role: parts[0])
                : .control(tab: tab, title: tip, role: nil)
        }
        return nil
    }

    /// True when the last key of `path` is the first letter of a two-letter KeyTip (as
    /// "F" is in Windows' "FP" for Format Painter): it has no badge of its own, and a
    /// sequence going on from it names a ribbon home for a later key.
    public func isJoined(_ path: [String]) -> Bool {
        guard let level = path.indices.last, tipAnchor(for: path) == nil else { return false }
        return sequences.contains { sequence in
            sequence.keys.starts(with: path) && sequence.tips.count > level + 1 && sequence.tips[level] == ""
                && sequence.tips[(level + 1)...].contains { !$0.isEmpty }
        }
    }

    /// The keys typed so far that belong to a KeyTip not finished yet: "F" after H F.
    /// Windows keeps showing them on the badges ("FP", "FC") until the KeyTip is complete.
    public func pendingLetters(_ typed: [String]) -> String {
        var letters: [String] = []
        var path = typed
        while !path.isEmpty, isJoined(path) {
            letters.insert(path.removeLast(), at: 0)
        }
        return letters.joined()
    }

    /// Every badge that typing `key` next can lead to, with its whole label: one when the
    /// key has its own ribbon home, or one per second letter when it starts a two-letter
    /// KeyTip. Empty: the key has no place on the ribbon.
    public func tipTargets(after typed: [String], key: String) -> [(label: String, anchor: TipAnchor, path: [String])] {
        func targets(_ path: [String], _ label: String, depth: Int) -> [(label: String, anchor: TipAnchor, path: [String])] {
            if let anchor = tipAnchor(for: path) { return [(label, anchor, path)] }
            guard depth < 2, isJoined(path) else { return [] }
            return nextKeys(after: path).flatMap { targets(path + [$0], label + $0, depth: depth + 1) }
        }
        return targets(typed + [key], pendingLetters(typed) + key, depth: 0)
    }

    /// The sub-menu of an open drop-down's line whose choices the next keys pick, when the
    /// keys typed so far end on such a line (Conditional Formatting > Highlight Cells
    /// Rules): on Windows it opens and its choices get badges.
    public func subMenu(after typed: [String]) -> (tab: String, control: String, role: String?, item: String)? {
        guard typed.count >= 3, case .control(_, let item, let role)? = tipAnchor(for: typed), role == "AXMenuItem",
              let parent = dropDown(after: Array(typed.dropLast())) else { return nil }
        let level = typed.count
        let hasItems = sequences.contains {
            $0.keys.count > level && $0.keys.starts(with: typed) && $0.tips.count > level && $0.tips[level].hasPrefix("AXMenuItem:")
        }
        return hasItems ? (parent.tab, parent.control, parent.role, item) : nil
    }

    /// The ribbon tab the keys typed so far have shown, if any.
    public func tab(after typed: [String]) -> String? {
        for end in typed.indices {
            if case .tab(let name)? = tipAnchor(for: Array(typed[...end])) { return name }
        }
        return nil
    }

    /// The ribbon drop-down whose items the next keys choose, when the keys typed so far
    /// end on one: on Windows the drop-down opens and its items get badges. Only a
    /// drop-down whose items have `AXMenuItem` homes counts.
    public func dropDown(after typed: [String]) -> (tab: String, control: String, role: String?)? {
        let level = typed.count
        guard level >= 2, case .control(let tab, let title, let role)? = tipAnchor(for: typed), role != "AXMenuItem" else { return nil }
        // Whatever route the items run by (the drop-down itself or the menu bar), their
        // badges sit on the drop-down's lines.
        let hasItems = sequences.contains {
            $0.keys.count > level && $0.keys.starts(with: typed) && $0.tips.count > level && $0.tips[level].hasPrefix("AXMenuItem:")
        }
        return hasItems ? (tab, title, role) : nil
    }
}

/// One thing read from Excel's ribbon through Accessibility. Frames are in screen
/// coordinates with the origin at the top left, as Accessibility reports them.
public struct RibbonElement: Equatable, Sendable {
    public let title: String
    public let description: String
    public let help: String
    public let role: String
    public let frame: CGRect
    public let isTab: Bool
    /// For a control: the title of the ribbon tab it was read from (for a control of an
    /// open dialog: the dialog's title).
    public let tab: String
    /// A control of an open dialog, not of the ribbon: its badge sits over the control's
    /// own box or button face, at its left edge, so it does not cover the line below.
    public let inDialog: Bool
    /// It shows a current value (a font name, a colour): a box, never a collapsed group's button.
    public let hasValue: Bool

    public init(
        title: String, description: String = "", help: String = "", role: String, frame: CGRect, isTab: Bool = false, tab: String = "",
        inDialog: Bool = false, hasValue: Bool = false
    ) {
        self.inDialog = inDialog
        self.hasValue = hasValue
        self.tab = tab
        self.title = title
        self.description = description
        self.help = help
        self.role = role
        self.frame = frame
        self.isTab = isTab
    }

    func matches(_ anchor: TipAnchor) -> Bool {
        switch anchor {
        case .tab(let name):
            return isTab && title == name
        case .control(let wantedTab, let wanted, let wantedRole):
            // An open drop-down's items only match an anchor that asks for a menu item.
            guard (role == "AXMenuItem") == (wantedRole == "AXMenuItem") else { return false }
            return !isTab && tab == wantedTab && RibbonControlName(wanted).matches(title: title, description: description, help: help)
                && (wantedRole == nil || wantedRole == role)
        }
    }

    /// `matches`, and also an icon-only ribbon control of a narrow window that keeps its name
    /// as help text only (`RibbonControlName.matchesLoosely`). Never for a tab, a drop-down's
    /// item or a dialog's control.
    func matchesLoosely(_ anchor: TipAnchor) -> Bool {
        guard case .control(let wantedTab, let wanted, let wantedRole) = anchor, wantedRole != "AXMenuItem",
              !isTab, !inDialog, role != "AXMenuItem" else { return matches(anchor) }
        return tab == wantedTab && RibbonControlName(wanted).matchesLoosely(title: title, description: description, help: help)
            && (wantedRole == nil || wantedRole == role)
    }
}

public struct KeyTipBadge: Equatable, Sendable {
    /// What the badge says: the key, or the whole KeyTip when it has two letters ("FP").
    public let key: String
    public let isOff: Bool
    /// Middle of the control's bottom edge, where Windows puts a KeyTip; for an item of
    /// an open drop-down, just inside its left edge.
    public let anchor: CGPoint

    public init(key: String, isOff: Bool, anchor: CGPoint) {
        self.key = key
        self.isOff = isOff
        self.anchor = anchor
    }
}

public enum KeyTipLayout {
    /// Splits the next keys into those that get a badge on the ribbon and those left for
    /// the floating panel. A badge goes only where exactly one control on its own tab
    /// matches, has a real size and lies inside the visible area; a key with no badge at
    /// all is listed in the panel, so every key always shows up somewhere.
    public static func place(
        items: [HintItem], after typed: [String], table: SequenceTable, elements: [RibbonElement], visible: CGRect
    ) -> (badges: [KeyTipBadge], panel: [HintItem]) {
        var badges: [KeyTipBadge] = []
        var panel: [HintItem] = []
        for item in items {
            var placed = false
            for target in table.tipTargets(after: typed, key: item.key) {
                // The strict name first; only when it finds nothing, an icon-only control that
                // carries the name as help text (a narrow ribbon), so a wide ribbon's badges stay.
                var matching = elements.filter { $0.matches(target.anchor) }
                if matching.isEmpty { matching = elements.filter { $0.matchesLoosely(target.anchor) } }
                guard matching.count == 1, let element = matching.first, isShown(element.frame, in: visible) else { continue }
                let off = !table.anyRuns(startingWith: target.path)
                let point = element.inDialog
                    ? CGPoint(x: element.frame.minX + 8, y: element.frame.midY + 2.5)
                    : element.role == "AXMenuItem"
                    ? CGPoint(x: element.frame.minX + 14, y: element.frame.midY + 8)
                    : CGPoint(x: element.frame.midX, y: element.frame.maxY)
                badges.append(KeyTipBadge(key: target.label, isOff: off, anchor: point))
                placed = true
            }
            if !placed { panel.append(item) }
        }
        return (badges, panel)
    }

    static func isShown(_ frame: CGRect, in visible: CGRect) -> Bool {
        frame.width >= 4 && frame.height >= 4 && visible.contains(CGPoint(x: frame.midX, y: frame.midY))
    }
}

extension SequenceTable {
    /// True when at least one sequence going on from `path` would do something.
    public func anyRuns(startingWith path: [String]) -> Bool {
        sequences.contains { $0.keys.starts(with: path) && $0.enabled }
    }
}
