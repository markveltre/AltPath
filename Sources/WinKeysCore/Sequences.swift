import Foundation

/// How a sequence reaches Excel. Decoded from a sequence's `action` in sequences.json.
public enum ActionRoute: Equatable, Sendable {
    /// Writes a log line only (tests and placeholders).
    case log
    /// AppleScript lines run inside `tell application "Microsoft Excel"`, acting on `selection`.
    case appleScript(lines: [String])
    /// An Excel menu bar item by its titles, e.g. ["Format", "Column", "Width..."]. `then`:
    /// buttons, radio buttons or checkboxes to press, in order, in the dialog the item opens.
    case menu(path: [String], then: [String])
    /// A control on a ribbon tab, by the tab's and the control's titles.
    case ribbon(tab: String, control: String, use: RibbonUse)
    /// Mac Excel has no equivalent; the entry exists so its letters are still swallowed.
    case unavailable

    public var summary: String {
        switch self {
        case .log: "Log only"
        case .appleScript: "AppleScript"
        case .menu(_, let then): then.isEmpty ? "Menu bar" : "Menu bar, then dialog options"
        case .ribbon(_, _, .press): "Ribbon button"
        case .ribbon(_, _, .openMenu): "Ribbon drop-down"
        case .ribbon(_, _, .chooseItem): "Ribbon drop-down item"
        case .unavailable: "None"
        }
    }
}

public enum RibbonUse: Equatable, Sendable {
    case press
    /// Open the control's drop-down and leave it open for the user.
    case openMenu
    /// Open the control's drop-down and choose the item with this title.
    case chooseItem(String)
}

public struct SequenceAction: Codable, Equatable, Sendable {
    public let type: String
    public var script: [String]?
    public var menu: [String]?
    public var then: [String]?
    public var tab: String?
    public var control: String?
    public var item: String?
    public var opensMenu: Bool?

    public init(
        type: String, script: [String]? = nil, menu: [String]? = nil, then: [String]? = nil,
        tab: String? = nil, control: String? = nil, item: String? = nil, opensMenu: Bool? = nil
    ) {
        self.type = type
        self.script = script
        self.menu = menu
        self.then = then
        self.tab = tab
        self.control = control
        self.item = item
        self.opensMenu = opensMenu
    }

    /// Nil when the type is unknown or a field that type needs is missing or empty.
    public var route: ActionRoute? {
        func filled(_ strings: [String]?) -> [String]? {
            guard let strings, !strings.isEmpty, !strings.contains(where: \.isEmpty) else { return nil }
            return strings
        }
        switch type {
        case "log":
            return .log
        case "none":
            return .unavailable
        case "applescript":
            return filled(script).map { .appleScript(lines: $0) }
        case "menu":
            if then != nil, filled(then) == nil { return nil }
            return filled(menu).map { .menu(path: $0, then: then ?? []) }
        case "ribbon":
            guard let tab, let control, !tab.isEmpty, !control.isEmpty else { return nil }
            switch (item, opensMenu ?? false) {
            case (nil, false): return .ribbon(tab: tab, control: control, use: .press)
            case (nil, true): return .ribbon(tab: tab, control: control, use: .openMenu)
            case (let item?, false) where !item.isEmpty: return .ribbon(tab: tab, control: control, use: .chooseItem(item))
            default: return nil
            }
        default:
            return nil
        }
    }
}

/// The AppleScript text actually sent to Excel.
public enum ExcelScript {
    /// `requireActiveWorkbook`: the script refuses to do anything unless the workbook in
    /// front has exactly this name (the self-test's scratch workbook).
    public static func source(lines: [String], requireActiveWorkbook: String? = nil, timeoutSeconds: Int = 5) -> String {
        var body = lines
        if let requireActiveWorkbook {
            body.insert("if name of active workbook is not \(quoted(requireActiveWorkbook)) then error \"\(wrongWorkbookMarker)\"", at: 0)
        }
        return (["with timeout of \(timeoutSeconds) seconds", "tell application \"Microsoft Excel\""]
            + body + ["end tell", "end timeout"]).joined(separator: "\n")
    }

    public static let wrongWorkbookMarker = "WINKEYS_WRONG_WORKBOOK"

    public static func quoted(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }
}

public struct KeySequence: Equatable, Sendable {
    public let keys: [String]
    public let name: String
    public let action: SequenceAction
    /// A disabled sequence is still recognised (so its letters never leak into the sheet)
    /// but its action must never be executed.
    public let enabled: Bool
    /// Why a disabled sequence is off, in plain English.
    public let reason: String?
    /// Where each key's KeyTip badge sits on Excel's ribbon, one entry per key: first the
    /// ribbon tab's title, then the title of a control on that tab ("AXMenuButton:Format"
    /// when two controls share a title). "" or a missing entry: that key has no place on
    /// the ribbon and is listed in the floating panel instead.
    public let tips: [String]

    public init(keys: [String], name: String, action: SequenceAction, enabled: Bool, reason: String? = nil, tips: [String] = []) {
        self.tips = tips
        self.keys = keys
        self.name = name
        self.action = action
        self.enabled = enabled
        self.reason = reason
    }
}

extension KeySequence {
    /// What the hint panel says when this sequence has just been typed in full.
    public var firedMessage: String {
        enabled ? name : "Not available: \(name)"
    }
}

public enum SequenceFileError: Error, Equatable, CustomStringConvertible {
    case unreadable(String)
    case badKeys(name: String, keys: String)
    case conflict(String, String)
    case badAction(name: String)
    case badTips(name: String)

    public var description: String {
        switch self {
        case .unreadable(let why): "The sequence file could not be read: \(why)"
        case .badKeys(let name, let keys): "\"\(name)\" has keys \"\(keys)\"; keys must be single letters or digits separated by spaces"
        case .conflict(let a, let b): "\"\(a)\" and \"\(b)\" clash: one is the same as, or the start of, the other"
        case .badTips(let name): "\"\(name)\" has more tips than keys, or a control tip without a ribbon tab as its first tip"
        case .badAction(let name): "\"\(name)\" has an action that cannot be used: unknown type, a missing field, or enabled with type \"none\""
        }
    }
}

public enum SequenceLookup: Equatable, Sendable {
    case complete(KeySequence)
    case prefix(nextKeys: [String])
    case invalid
}

public struct SequenceTable: Sendable {
    public static let empty = SequenceTable(unchecked: [])

    public let sequences: [KeySequence]
    /// Names for the steps on the way to a sequence, keyed by the keys typed so far
    /// ("H", "H O"). Only the hint panel uses them.
    public let groups: [String: String]

    private init(unchecked sequences: [KeySequence]) {
        self.sequences = sequences
        groups = [:]
    }

    public init(sequences: [KeySequence], groups: [String: String] = [:]) throws {
        for (index, a) in sequences.enumerated() {
            for b in sequences[(index + 1)...] {
                let (short, long) = a.keys.count <= b.keys.count ? (a, b) : (b, a)
                if long.keys.starts(with: short.keys) {
                    throw SequenceFileError.conflict(short.name, long.name)
                }
            }
            guard let route = a.action.route, !(a.enabled && route == .unavailable) else {
                throw SequenceFileError.badAction(name: a.name)
            }
            guard a.tips.count <= a.keys.count, a.tips.allSatisfy(\.isEmpty) || a.tips.first?.isEmpty == false else {
                throw SequenceFileError.badTips(name: a.name)
            }
        }
        self.sequences = sequences
        self.groups = groups
    }

    public init(jsonData: Data) throws {
        struct File: Decodable {
            struct Entry: Decodable {
                let keys: String
                let name: String
                let action: SequenceAction
                let enabled: Bool
                let reason: String?
                let tips: [String]?
            }
            let sequences: [Entry]
            let groups: [String: String]?
        }

        let file: File
        do {
            file = try JSONDecoder().decode(File.self, from: jsonData)
        } catch {
            throw SequenceFileError.unreadable(String(describing: error))
        }

        let sequences = try file.sequences.map { entry in
            let tokens = entry.keys.split(separator: " ").map(String.init)
            let keys = tokens.compactMap(Self.normalizeKey)
            guard !keys.isEmpty, keys.count == tokens.count else {
                throw SequenceFileError.badKeys(name: entry.name, keys: entry.keys)
            }
            return KeySequence(keys: keys, name: entry.name, action: entry.action, enabled: entry.enabled, reason: entry.reason, tips: entry.tips ?? [])
        }
        var groups: [String: String] = [:]
        for (keys, name) in file.groups ?? [:] {
            groups[keys.split(separator: " ").map { $0.uppercased() }.joined(separator: " ")] = name
        }
        try self.init(sequences: sequences, groups: groups)
    }

    /// A sequence key is one ASCII letter or digit, compared case-insensitively.
    public static func normalizeKey(_ characters: String) -> String? {
        guard characters.count == 1, let c = characters.first, c.isASCII, c.isLetter || c.isNumber else {
            return nil
        }
        return characters.uppercased()
    }

    public func nextKeys(after typed: [String]) -> [String] {
        let next = sequences
            .filter { $0.keys.count > typed.count && $0.keys.starts(with: typed) }
            .map { $0.keys[typed.count] }
        return Set(next).sorted()
    }

    public func lookup(_ typed: [String]) -> SequenceLookup {
        if let match = sequences.first(where: { $0.keys == typed }) {
            return .complete(match)
        }
        let next = nextKeys(after: typed)
        return next.isEmpty ? .invalid : .prefix(nextKeys: next)
    }
}

/// One line of the hint panel: a key that can be typed next and what it leads to.
public struct HintItem: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        /// Typing the key runs this command.
        case command
        /// The command exists but is switched off; typing the key does nothing.
        case off
        /// Typing the key leads to more keys.
        case group
    }

    public let key: String
    public let label: String
    public let kind: Kind

    public init(key: String, label: String, kind: Kind) {
        self.key = key
        self.label = label
        self.kind = kind
    }
}

extension SequenceTable {
    public func hints(after typed: [String]) -> [HintItem] {
        nextKeys(after: typed).map { key in
            let path = typed + [key]
            if let sequence = sequences.first(where: { $0.keys == path }) {
                return HintItem(key: key, label: sequence.name, kind: sequence.enabled ? .command : .off)
            }
            let count = sequences.count { $0.keys.starts(with: path) }
            return HintItem(key: key, label: groups[path.joined(separator: " ")] ?? "\(count) commands", kind: .group)
        }
    }
}
