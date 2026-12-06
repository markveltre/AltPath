import CoreGraphics

/// The KeyTip of a collapsed ribbon group's button (a narrow window): typing `keys` after
/// `prefix` (the keys that showed the tab, "H") opens the group, and the session goes back to
/// `prefix`, so the controls inside take their normal letters. The letters are AltPath's own:
/// Windows gives collapsed groups KeyTips too, but which letters could not be confirmed.
public struct CollapsedGroupKey: Equatable, Sendable {
    public let prefix: [String]
    /// Two keys: the lead ("Z") and the group's own letter.
    public let keys: [String]
    /// The group's name, as its button is labelled.
    public let name: String

    public init(prefix: [String], keys: [String], name: String) {
        self.prefix = prefix
        self.keys = keys
        self.name = name
    }

    /// What its badge says: "ZA".
    public var label: String { keys.joined() }
    public var path: [String] { prefix + keys }
}

extension NarrowRibbon {
    /// The lead letters tried for a tab's group KeyTips, in order: "Z", and only if the tab
    /// already uses Z, the next letter back that it does not use at all.
    public static let groupLeads: [String] = (UInt8(ascii: "A")...UInt8(ascii: "Z")).reversed().map { String(UnicodeScalar($0)) }

    /// Order in which a tab's groups claim their letters, when it is not the order of
    /// `groups`. Excel's Home: the groups a narrow window collapses first (Alignment, Cells)
    /// choose before Clipboard, which collapses last.
    static let letterOrder: [String: [String: [String]]] = [
        "excel": ["Home": ["Alignment", "Cells", "Font", "Number", "Styles", "Editing", "Clipboard", "Analysis"]],
    ]

    /// The lead letter of the group KeyTips after a tab's keys: "Z", or the next letter back
    /// that no sequence uses after `prefix`. Nil: none free.
    public static func groupLead(after prefix: [String], table: SequenceTable) -> String? {
        let used = Set(table.nextKeys(after: prefix))
        return groupLeads.first { !used.contains($0) }
    }

    /// The KeyTips of every group of `tab` (whether or not it shows collapsed now), so a
    /// group's letters never depend on the window's width. One lead for the whole tab: "Z",
    /// or the next letter back that no sequence uses after `prefix`, so a group's keys can
    /// never clash with a command's; none free: no group KeyTips. Each group takes, in
    /// `letterOrder` (else `groups`) order, the first letter of its name no group before it
    /// took, then the next letter of its name, then A-Z, then 0-9.
    public static func groupKeys(app: String, tab: String, prefix: [String], table: SequenceTable) -> [CollapsedGroupKey] {
        let names = letterOrder[app]?[tab] ?? groups[app]?[tab] ?? []
        guard !names.isEmpty, let lead = groupLead(after: prefix, table: table) else { return [] }
        var taken: Set<String> = []
        var result: [CollapsedGroupKey] = []
        let fallback = (UInt8(ascii: "A")...UInt8(ascii: "Z")).map { String(UnicodeScalar($0)) } + (0...9).map(String.init)
        for name in names {
            let own = name.uppercased().compactMap { $0.isASCII && ($0.isLetter || $0.isNumber) ? String($0) : nil }
            guard let letter = (own + fallback).first(where: { !taken.contains($0) }) else { break }
            taken.insert(letter)
            result.append(CollapsedGroupKey(prefix: prefix, keys: [lead, letter], name: name))
        }
        return result
    }

    /// The tab's group buttons that show (collapsed) among the elements read from the
    /// ribbon, in left-to-right order. Same rules as `candidates`: a button role, named after
    /// one of the tab's groups, no value, not a name the sequence file uses on the tab
    /// (`commands`), and here also: a real size, and the only button with that name.
    public static func shownGroups(_ elements: [RibbonElement], app: String, tab: String, commands: Set<String>) -> [String] {
        let names = groupNames(app: app, tab: tab)
        let buttons = elements.filter { isGroupButton($0, tab: tab) }
        let named = buttons.filter { names.contains(label($0)) && !commands.contains(label($0)) }
        var counts: [String: Int] = [:]
        for element in named { counts[label(element), default: 0] += 1 }
        return named.filter { counts[label($0)] == 1 }
            .sorted { ($0.frame.minX, $0.frame.minY) < ($1.frame.minX, $1.frame.minY) }
            .map(label)
    }

    /// What a collapsed group's button looks like among the elements read: on `tab`, a button
    /// role, no value, a real size (at least 4 x 4 pt). The one filter for finding, counting and
    /// badging group buttons, so a group never has letters without a badge.
    public static func isGroupButton(_ element: RibbonElement, tab: String) -> Bool {
        !element.isTab && element.tab == tab && buttonRoles.contains(element.role) && !element.hasValue
            && hasButtonSize(element.frame)
    }

    /// At least 4 x 4 pt: drawn, not a zero-size leftover.
    public static func hasButtonSize(_ frame: CGRect) -> Bool {
        frame.width >= 4 && frame.height >= 4
    }

    static func label(_ element: RibbonElement) -> String {
        !element.title.isEmpty ? element.title : !element.description.isEmpty ? element.description : element.help
    }

    /// The group KeyTips the engine takes for one tab reading: those of the groups shown.
    public static func shownGroupKeys(
        _ elements: [RibbonElement], app: String, tab: String, prefix: [String], table: SequenceTable, commands: Set<String>
    ) -> [CollapsedGroupKey] {
        let shown = shownGroups(elements, app: app, tab: tab, commands: commands)
        let keys = groupKeys(app: app, tab: tab, prefix: prefix, table: table)
        return shown.compactMap { name in keys.first { $0.name == name } }
    }

    /// Badges for the group KeyTips still open after `typed` (all of them at the tab's level,
    /// and still all of them, with their whole label, after the lead: as Windows keeps the
    /// typed letters on a two-letter KeyTip). Each on the one shown button with that name,
    /// in the middle of its bottom edge.
    public static func groupBadges(
        _ keys: [CollapsedGroupKey], after typed: [String], elements: [RibbonElement], tab: String, visible: CGRect
    ) -> [KeyTipBadge] {
        keys.compactMap { key in
            guard key.path.count > typed.count, key.path.starts(with: typed), typed.count >= key.prefix.count else { return nil }
            let matching = elements.filter { isGroupButton($0, tab: tab) && label($0) == key.name }
            guard matching.count == 1, let element = matching.first, KeyTipLayout.isShown(element.frame, in: visible) else { return nil }
            return KeyTipBadge(key: key.label, isOff: false, anchor: CGPoint(x: element.frame.midX, y: element.frame.maxY))
        }
    }

    /// The floating panel's lines for the group KeyTips still open after `typed`.
    public static func groupHints(_ keys: [CollapsedGroupKey], after typed: [String]) -> [HintItem] {
        keys.filter { $0.path.count > typed.count && $0.path.starts(with: typed) && typed.count >= $0.prefix.count }
            .map { HintItem(key: $0.label, label: "\($0.name) group", kind: .group) }
    }
}

extension SequenceTable {
    /// The keys typed so far up to and including the one that showed a ribbon tab ("H" of
    /// "H A"): the level whose next keys are that tab's controls. Nil: no tab shown.
    public func tabPrefix(of typed: [String]) -> [String]? {
        guard dialogTitle == nil else { return nil }
        for end in typed.indices {
            if case .tab? = tipAnchor(for: Array(typed[...end])) { return Array(typed[...end]) }
        }
        return nil
    }

    /// The keys that show `tab` ("H" for Home), from the first sequence whose tips name it.
    public func tabKeys(_ tab: String) -> [String]? {
        guard dialogTitle == nil else { return nil }
        for sequence in sequences {
            guard let level = sequence.tips.firstIndex(where: { !$0.isEmpty }), sequence.tips[level] == tab,
                  sequence.keys.count > level else { continue }
            return Array(sequence.keys[...level])
        }
        return nil
    }
}

extension NarrowRibbon {
    /// What a badge reading does about the group the session counts as open.
    public enum GroupStep: Equatable, Sendable {
        /// No group is open in the session.
        case none
        /// The group is held and still showing: read its controls again.
        case reuse
        /// Its KeyTip was just typed: open it.
        case open
        /// The session counts it open, but it is gone (Office closed it, or the app did for a
        /// command or drop-down that was not in it): tell the engine; never open it again.
        case gone
    }

    /// Only the reading for the KeyTip just typed (`opening`) ever opens a group; any later
    /// reading only reuses a group still held and showing.
    public static func groupStep(openGroup: CollapsedGroupKey?, opening: Bool, held: Bool, heldShowing: Bool) -> GroupStep {
        guard openGroup != nil else { return .none }
        if held, heldShowing { return .reuse }
        return opening ? .open : .gone
    }

    /// Whether a reading at a drop-down's level opens the group first: only for the group whose
    /// letters were just typed (or replayed into) and that no reading has opened yet. Then the
    /// drop-down step takes it over and closes it if the drop-down is not in it, as when typed
    /// slowly. Any other reading never opens a group.
    public static func opensBeforeDropDown(openGroup: CollapsedGroupKey?, opening: Bool, held: Bool) -> Bool {
        openGroup != nil && opening && !held
    }
}
