import CryptoKit
import Foundation

/// How a sequence reaches Excel. Decoded from a sequence's `action` in sequences.json.
public enum ActionRoute: Equatable, Sendable {
    /// Writes a log line only (tests and placeholders).
    case log
    /// One of the fixed view commands built into the app (see `BuiltInAction`).
    case builtIn(BuiltInAction)
    /// An Excel menu bar item by its titles, e.g. ["Format", "Column", "Width..."]. `then`:
    /// buttons, radio buttons or checkboxes to press, in order, in the dialog the item opens.
    case menu(path: [String], then: [String])
    /// A control on a ribbon tab, by the tab's and the control's titles. `role`: the
    /// control's Accessibility role, needed when two controls on the tab share the title.
    case ribbon(tab: String, control: String, role: String?, use: RibbonUse)
    /// Mac Excel has no equivalent; the entry exists so its letters are still swallowed.
    case unavailable
    /// A radio button, checkbox or button, by its title, in the dialog that is already open
    /// and has the focus; `title` is that dialog's exact title. Only entries of the file's
    /// "dialogs" section have this route, and only while that very dialog has the focus.
    /// `marker`: the title of a control that dialog must also show (another dialog can share
    /// the title: Paste Special for a picture has other options).
    case dialog(title: String, press: String, marker: String?)

    public var summary: String {
        switch self {
        case .log: "Log only"
        case .builtIn: "Built-in view command"
        case .menu(_, let then): then.isEmpty ? "Menu bar" : "Menu bar, then dialog options"
        case .ribbon(_, _, _, .press): "Ribbon button"
        case .ribbon(_, _, _, .openMenu): "Ribbon drop-down"
        case .ribbon(_, _, _, .chooseItem): "Ribbon drop-down item"
        case .ribbon(_, _, _, .focus): "Ribbon box"
        case .unavailable: "None"
        case .dialog: "Option in the open dialog"
        }
    }

    /// False for the routes that never touch Excel.
    public var runsAction: Bool {
        self != .log && self != .unavailable
    }
}

/// The only AppleScript the app ever sends to Excel on a key press: view settings that have
/// no undoable menu route worth pressing. The sequence file can name one of these; it
/// cannot supply script text.
public enum BuiltInAction: String, CaseIterable, Sendable {
    case toggleFreezePanes, freezeTopRow, freezeFirstColumn, toggleGridlines
    case zoomTo100, zoomToSelection, toggleShowFormulas
    case tracePrecedents, traceDependents, removeArrows

    /// Lines run inside `tell application "Microsoft Excel"`.
    public var script: [String] {
        switch self {
        case .toggleFreezePanes:
            ["set freeze panes of active window to not (freeze panes of active window)"]
        case .freezeTopRow:
            ["set freeze panes of active window to false", "set split of active window to false",
             "set split column of active window to 0", "set split row of active window to 1",
             "set freeze panes of active window to true"]
        case .freezeFirstColumn:
            ["set freeze panes of active window to false", "set split of active window to false",
             "set split row of active window to 0", "set split column of active window to 1",
             "set freeze panes of active window to true"]
        case .toggleGridlines:
            ["set display gridlines of active window to not (display gridlines of active window)"]
        case .zoomTo100:
            ["set zoom of active window to 100"]
        case .zoomToSelection:
            ["set zoom of active window to true"]
        case .toggleShowFormulas:
            ["set display formulas of active window to not (display formulas of active window)"]
        case .tracePrecedents:
            ["show precedents selection"]
        case .traceDependents:
            ["show dependents selection"]
        case .removeArrows:
            ["clear arrows active sheet"]
        }
    }
}

public enum RibbonUse: Equatable, Sendable {
    case press
    /// Open the control's drop-down and leave it open for the user.
    case openMenu
    /// Open the control's drop-down and choose the item with this title.
    case chooseItem(String)
    /// Put the keyboard in the control (the Font or Zoom box), ready to type into, as
    /// Windows does. Nothing changes until the user types and presses Return.
    case focus
}

public struct SequenceAction: Codable, Equatable, Sendable {
    public let type: String
    public var builtin: String?
    public var menu: [String]?
    public var then: [String]?
    public var tab: String?
    public var control: String?
    public var role: String?
    public var item: String?
    public var opensMenu: Bool?
    public var focus: Bool?
    /// Type "dialog": the title of the control to press in the open dialog.
    public var press: String?
    /// Type "dialog": the dialog's exact title. Filled in from the name of the file's
    /// "dialogs" table the entry is listed under; written by hand it must match that name.
    public var dialog: String?
    /// Type "dialog": the control that dialog must show, filled in from its table's "marker".
    public var dialogMarker: String?

    public init(
        type: String, builtin: String? = nil, menu: [String]? = nil, then: [String]? = nil,
        tab: String? = nil, control: String? = nil, role: String? = nil, item: String? = nil, opensMenu: Bool? = nil,
        focus: Bool? = nil, press: String? = nil, dialog: String? = nil, dialogMarker: String? = nil
    ) {
        self.dialogMarker = dialogMarker
        self.press = press
        self.dialog = dialog
        self.focus = focus
        self.type = type
        self.builtin = builtin
        self.role = role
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
        case "builtin":
            return builtin.flatMap(BuiltInAction.init(rawValue:)).map { .builtIn($0) }
        case "menu":
            if then != nil, filled(then) == nil { return nil }
            return filled(menu).map { .menu(path: $0, then: then ?? []) }
        case "ribbon":
            guard let tab, let control, !tab.isEmpty, !control.isEmpty, role?.isEmpty != true else { return nil }
            if focus == true {
                return item == nil && opensMenu != true ? .ribbon(tab: tab, control: control, role: role, use: .focus) : nil
            }
            switch (item, opensMenu ?? false) {
            case (nil, false): return .ribbon(tab: tab, control: control, role: role, use: .press)
            case (nil, true): return .ribbon(tab: tab, control: control, role: role, use: .openMenu)
            case (let item?, false) where !item.isEmpty: return .ribbon(tab: tab, control: control, role: role, use: .chooseItem(item))
            default: return nil
            }
        case "dialog":
            guard let dialog, let press, !dialog.isEmpty, !press.isEmpty, dialogMarker?.isEmpty != true else { return nil }
            return .dialog(title: dialog, press: press, marker: dialogMarker)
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

    /// True when typing this sequence makes the app do something in Excel.
    public var runsAction: Bool {
        enabled && action.route?.runsAction == true
    }

    /// The name its self-test record and its check go by: the keys ("E S V"), and for an
    /// entry of a dialog's table the dialog's title first ("Paste Special: V").
    public var recordKey: String {
        (action.dialog.map { "\($0): " } ?? "") + keys.joined(separator: " ")
    }

    /// Identifies exactly what a self-test pass was earned by: this entry's keys and every
    /// field of its action (for a built-in, the script behind the name too), the check
    /// that tried it out (`check`: that check's own signature) and the version of the code
    /// that runs actions (`runner`). Change any of them and the pass no longer counts.
    public func fingerprint(check: String, runner: String) -> String {
        var parts = ["keys=" + keys.joined(separator: " "), "type=" + action.type, "check=" + check, "runner=" + runner]
        func add(_ field: String, _ values: [String]?) {
            if let values { parts.append(field + "=" + values.joined(separator: "\u{1F}")) }
        }
        add("builtin", action.builtin.map { [$0] })
        add("menu", action.menu)
        add("then", action.then)
        add("tab", action.tab.map { [$0] })
        add("control", action.control.map { [$0] })
        add("role", action.role.map { [$0] })
        add("item", action.item.map { [$0] })
        add("opensMenu", action.opensMenu.map { [String($0)] })
        add("focus", action.focus.map { [String($0)] })
        // A dialog entry's keys are its own table's ("V" in Paste Special), never the same
        // thing as the main table's "V": the dialog's title and the type keep them apart.
        add("dialog", action.dialog.map { [$0] })
        add("press", action.press.map { [$0] })
        add("dialogMarker", action.dialogMarker.map { [$0] })
        if case .builtIn(let builtIn)? = action.route { add("script", builtIn.script) }
        return SHA256.hash(data: Data(parts.joined(separator: "\u{1E}").utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

/// What the self-test found, as written to Resources/selftest-results.json. The app runs
/// a sequence only if this holds a passing record for the entry exactly as loaded.
public struct SelfTestResults: Codable, Equatable, Sendable {
    public struct Record: Codable, Equatable, Sendable {
        public var keys: String
        public var fingerprint: String
        /// The signature of the check and the version of the action-running code the
        /// result was earned with, as they went into the fingerprint.
        public var check: String
        public var runner: String
        public var result: String
        public var detail: String

        public init(keys: String, fingerprint: String, check: String, runner: String, result: String, detail: String) {
            self.keys = keys
            self.fingerprint = fingerprint
            self.check = check
            self.runner = runner
            self.result = result
            self.detail = detail
        }

        /// A file written before checks and the runner were part of the fingerprint still
        /// loads; none of its records can match anything.
        public init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            keys = try values.decode(String.self, forKey: .keys)
            fingerprint = try values.decode(String.self, forKey: .fingerprint)
            check = try values.decodeIfPresent(String.self, forKey: .check) ?? ""
            runner = try values.decodeIfPresent(String.self, forKey: .runner) ?? ""
            result = try values.decode(String.self, forKey: .result)
            detail = try values.decode(String.self, forKey: .detail)
        }
    }

    public static let passed = "pass", dialogVerified = "dialog verified"
    /// A plain ribbon button, or a drop-down or box it only opens or puts the keyboard in,
    /// found exactly once on its tab without pressing it: the action is pressing that
    /// very control, which is what the badge on it says it does.
    public static let located = "located"

    public var records: [Record]
    /// The parts of SELFTEST.md that are not per sequence (workbook lists, KeyTip table...), by heading.
    public var notes: [String: [String]]

    public init(records: [Record] = [], notes: [String: [String]] = [:]) {
        self.records = records
        self.notes = notes
    }

    /// The record earned by this entry as it is now, with the check and the runner as
    /// they are now, if there is one.
    public func record(for sequence: KeySequence, check: String, runner: String) -> Record? {
        let keys = sequence.recordKey, fingerprint = sequence.fingerprint(check: check, runner: runner)
        return records.first { $0.keys == keys && $0.fingerprint == fingerprint }
    }

    public func passes(_ sequence: KeySequence, check: String, runner: String) -> Bool {
        let result = record(for: sequence, check: check, runner: runner)?.result
        if result == Self.located {
            // Never enough for a drop-down item or anything outside the ribbon.
            guard case .ribbon(_, _, _, let use)? = sequence.action.route else { return false }
            if case .chooseItem = use { return false }
            return true
        }
        return result == Self.passed || result == Self.dialogVerified
    }
}

public enum SequenceFileError: Error, Equatable, CustomStringConvertible {
    case unreadable(String)
    case badKeys(name: String, keys: String)
    case conflict(String, String)
    case badAction(name: String)
    case badTips(name: String)
    case badDialog(String)

    public var description: String {
        switch self {
        case .unreadable(let why): "The sequence file could not be read: \(why)"
        case .badKeys(let name, let keys): "\"\(name)\" has keys \"\(keys)\"; keys must be single letters or digits separated by spaces"
        case .conflict(let a, let b): "\"\(a)\" and \"\(b)\" clash: one is the same as, or the start of, the other"
        case .badTips(let name): "\"\(name)\" has more tips than keys, or a control tip without a ribbon tab as its first tip"
        case .badAction(let name): "\"\(name)\" has an action that cannot be used: unknown type, a missing field, enabled with type \"none\", or a \"dialog\" action outside its dialog's table"
        case .badDialog(let title): "The dialog table \"\(title)\" is empty, has no title, or has an empty marker"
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
    /// The letters typed inside an open dialog, by the dialog's exact title ("Paste
    /// Special"), from the file's "dialogs" section. Only dialogs listed here get Alt mode.
    public let dialogs: [String: SequenceTable]
    /// Set on a dialog's own table: that dialog's title. Its keys are typed with the
    /// dialog open and its badges sit on the dialog's controls.
    public let dialogTitle: String?
    /// Set on a dialog's own table, optionally: the title of a control that dialog must show
    /// for its letters to be used. Checked three times: by the focus check before the session
    /// starts (not confirmed in time: no session), by the badge read (missing or unreadable:
    /// the session ends) and again immediately before each press (missing: nothing pressed).
    public let dialogMarker: String?

    private init(unchecked sequences: [KeySequence], groups: [String: String] = [:], dialogs: [String: SequenceTable] = [:], dialogTitle: String? = nil, dialogMarker: String? = nil) {
        self.sequences = sequences
        self.groups = groups
        self.dialogs = dialogs
        self.dialogTitle = dialogTitle
        self.dialogMarker = dialogMarker
    }

    /// Ribbon tabs whose Windows KeyTip has two letters (Draw is "JI"); only these may
    /// follow an empty first tip.
    public static let twoLetterTabs: Set<String> = ["Draw", "Automate", "Developer", "Help"]

    public static let untestedReason = "No passing self-test result for this action as it is now written"

    /// The table the app actually uses: an entry stays on only if the self-test passed
    /// exactly this entry, with the check as it is now written (`check` gives its
    /// signature) and the action-running code at its current version (`runner`).
    /// Everything else is recognised but never run.
    public func gated(by results: SelfTestResults?, runner: String, check: (KeySequence) -> String) -> SequenceTable {
        gated(by: results, runnerFor: { _ in runner }, check: check)
    }

    /// As above, with the action-running code's version given per sequence (it can differ
    /// by route, so a change to how ribbon controls are pressed leaves menu passes standing).
    /// The dialogs' tables are gated by exactly the same rule.
    public func gated(by results: SelfTestResults?, runnerFor runner: (KeySequence) -> String, check: (KeySequence) -> String) -> SequenceTable {
        SequenceTable(unchecked: sequences.map { sequence in
            guard sequence.enabled, results?.passes(sequence, check: check(sequence), runner: runner(sequence)) != true else { return sequence }
            return KeySequence(
                keys: sequence.keys, name: sequence.name, action: sequence.action, enabled: false,
                reason: Self.untestedReason, tips: sequence.tips)
        }, groups: groups, dialogs: dialogs.mapValues { $0.gated(by: results, runnerFor: runner, check: check) }, dialogTitle: dialogTitle,
           dialogMarker: dialogMarker)
    }

    /// The main table and every dialog's table, the main table's entries first.
    public var allSequences: [KeySequence] {
        sequences + dialogs.keys.sorted().flatMap { dialogs[$0]!.sequences }
    }

    /// `dialogTitle`: this is the table of the dialog with that title; every entry must then
    /// be a "dialog" action for that very dialog, and no entry of any other table may be one.
    public init(
        sequences: [KeySequence], groups: [String: String] = [:], dialogs: [String: SequenceTable] = [:], dialogTitle: String? = nil,
        dialogMarker: String? = nil
    ) throws {
        if let dialogTitle, dialogTitle.isEmpty || sequences.isEmpty || dialogMarker?.isEmpty == true { throw SequenceFileError.badDialog(dialogTitle) }
        if dialogTitle == nil, dialogMarker != nil { throw SequenceFileError.badDialog("") }
        for (title, table) in dialogs where title.isEmpty || table.dialogTitle != title || table.sequences.isEmpty {
            throw SequenceFileError.badDialog(title)
        }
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
            switch route {
            case .dialog(let title, _, let marker):
                guard title == dialogTitle, marker == dialogMarker else { throw SequenceFileError.badAction(name: a.name) }
            default:
                // Outside a dialog's table, no dialog fields at all: a stray one would file the
                // entry's self-test record under a dialog's name ("Paste Special: V").
                guard dialogTitle == nil, a.action.dialog == nil, a.action.dialogMarker == nil, a.action.press == nil else {
                    throw SequenceFileError.badAction(name: a.name)
                }
            }
            if dialogTitle != nil {
                // A dialog's letters are single letters, as Windows' underlined ones are; not
                // digits, which end a dialog's session and go to the dialog.
                guard a.keys.count == 1, AltModeEngine.isLetter(a.keys[0]) else { throw SequenceFileError.badKeys(name: a.name, keys: a.keys.joined(separator: " ")) }
                // Its tip names the dialog's own control ("AXRadioButton:Values").
                guard a.tips.count <= a.keys.count else { throw SequenceFileError.badTips(name: a.name) }
                continue
            }
            // The first tip names the tab: tips[0], or tips[1] after "" for a two-letter tab KeyTip ("JI").
            let tabNamed = a.tips.first?.isEmpty == false || (a.tips.count > 1 && a.tips[0].isEmpty && Self.twoLetterTabs.contains(a.tips[1]))
            guard a.tips.count <= a.keys.count, a.tips.allSatisfy(\.isEmpty) || tabNamed else {
                throw SequenceFileError.badTips(name: a.name)
            }
        }
        self.sequences = sequences
        self.groups = groups
        self.dialogs = dialogs
        self.dialogTitle = dialogTitle
        self.dialogMarker = dialogMarker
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
            /// One open dialog's own letters, and a control it must show.
            struct Dialog: Decodable {
                let marker: String?
                let letters: [Entry]
            }
            /// Each open dialog, by its exact title.
            let dialogs: [String: Dialog]?
        }

        let file: File
        do {
            file = try JSONDecoder().decode(File.self, from: jsonData)
        } catch {
            throw SequenceFileError.unreadable(String(describing: error))
        }

        func sequence(_ entry: File.Entry, dialog: String?, marker: String? = nil) throws -> KeySequence {
            let tokens = entry.keys.split(separator: " ").map(String.init)
            let keys = tokens.compactMap(Self.normalizeKey)
            guard !keys.isEmpty, keys.count == tokens.count else {
                throw SequenceFileError.badKeys(name: entry.name, keys: entry.keys)
            }
            var action = entry.action
            // "dialog", "dialogMarker" and "press" belong to the "dialogs" section only.
            if dialog == nil, action.dialog != nil || action.dialogMarker != nil || action.press != nil {
                throw SequenceFileError.badAction(name: entry.name)
            }
            if let dialog {
                // The table's name is the dialog the entry acts in; a hand-written one must agree.
                guard action.dialog == nil || action.dialog == dialog, action.dialogMarker == nil || action.dialogMarker == marker else {
                    throw SequenceFileError.badAction(name: entry.name)
                }
                action.dialog = dialog
                action.dialogMarker = marker
            }
            return KeySequence(keys: keys, name: entry.name, action: action, enabled: entry.enabled, reason: entry.reason, tips: entry.tips ?? [])
        }
        let sequences = try file.sequences.map { try sequence($0, dialog: nil) }
        var groups: [String: String] = [:]
        for (keys, name) in file.groups ?? [:] {
            groups[keys.split(separator: " ").map { $0.uppercased() }.joined(separator: " ")] = name
        }
        var dialogs: [String: SequenceTable] = [:]
        for (title, dialog) in file.dialogs ?? [:] {
            dialogs[title] = try SequenceTable(
                sequences: dialog.letters.map { try sequence($0, dialog: title, marker: dialog.marker) }, dialogTitle: title, dialogMarker: dialog.marker)
        }
        try self.init(sequences: sequences, groups: groups, dialogs: dialogs)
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
