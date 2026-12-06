import AppKit
import ApplicationServices
import Foundation
import os
import WinKeysCore

struct AXFailure: Error {
    let message: String
    /// Excel stopped answering after something was pressed, so what the press opened
    /// (a dialog, a drop-down) could neither be confirmed nor closed.
    var unsure = false
}

/// Presses things in Excel through Accessibility. Every function blocks while Excel
/// answers, so none of this may run on the main thread of the live app.
enum ExcelAX {
    /// Longest a single Accessibility call may wait on Excel.
    private static let callTimeout: TimeInterval = 1.5
    /// No question asked through `read` waits on Excel past this moment (on the uptime
    /// clock), and none is asked after it. `ActionRunner` sets it for the length of one
    /// action, so that an action's waits all end before the key hold does.
    static let giveUpAt = OSAllocatedUnfairLock(initialState: TimeInterval.infinity)

    static var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// Whether a wait that is meant to last until `deadline` may go on.
    static func mayWait(until deadline: TimeInterval) -> Bool {
        now < min(deadline, giveUpAt.withLock { $0 })
    }

    static func application(_ pid: pid_t) -> AXUIElement {
        AXUIElementCreateApplication(pid)
    }

    /// One question to Excel, with Excel's own answer code. `.cannotComplete` also when
    /// there was no time left to ask: either way nothing is known.
    static func read(_ element: AXUIElement, _ name: String) -> (error: AXError, value: Any?) {
        guard let allowance = ActionTiming.callAllowance(now: now, deadline: giveUpAt.withLock { $0 }, atMost: callTimeout) else {
            return (.cannotComplete, nil)
        }
        AXUIElementSetMessagingTimeout(element, Float(allowance))
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, name as CFString, &value)
        return (error, error == .success ? value : nil)
    }

    static func attribute(_ element: AXUIElement, _ name: String) -> Any? {
        read(element, name).value
    }

    static func string(_ element: AXUIElement, _ name: String) -> String? {
        attribute(element, name) as? String
    }

    static func children(_ element: AXUIElement) -> [AXUIElement] {
        attribute(element, "AXChildren") as? [AXUIElement] ?? []
    }

    static func element(_ value: Any?) -> AXUIElement? {
        guard let value, CFGetTypeID(value as CFTypeRef) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    /// Moves a window (the narrow-window probe's scratch window only).
    static func setPoint(_ element: AXUIElement, _ name: String, _ point: CGPoint) {
        var point = point
        if let value = AXValueCreate(.cgPoint, &point) { AXUIElementSetAttributeValue(element, name as CFString, value) }
    }

    /// Resizes a window (the narrow-window probe's scratch window only).
    static func setSize(_ element: AXUIElement, _ size: CGSize) {
        var size = size
        if let value = AXValueCreate(.cgSize, &size) { AXUIElementSetAttributeValue(element, "AXSize" as CFString, value) }
    }

    static func isFrontmost(_ pid: pid_t) -> Bool {
        attribute(application(pid), "AXFrontmost") as? Bool ?? false
    }

    static func focusedWindow(_ pid: pid_t) -> AXUIElement? {
        element(attribute(application(pid), "AXFocusedWindow"))
    }

    /// Sends the action and returns once Excel has dealt with it. A press that opens a
    /// modal dialog or a drop-down does not answer until that closes, so no answer in time
    /// is not a failure: Excel is then either showing what the press opened or still
    /// working, and this waits (a few seconds at most) until it answers questions again.
    static func perform(_ action: String, on element: AXUIElement, waitingAtMost timeout: Float = 0.15) throws {
        AXUIElementSetMessagingTimeout(element, timeout)
        let error = AXUIElementPerformAction(element, action as CFString)
        guard error == .success || error == .cannotComplete else {
            throw AXFailure(message: "Excel refused the press (Accessibility error \(error.rawValue))")
        }
        if error == .cannotComplete {
            var pid: pid_t = 0
            AXUIElementGetPid(element, &pid)
            let app = AXUIElementCreateApplication(pid)
            let deadline = now + 3
            while mayWait(until: deadline) {
                AXUIElementSetMessagingTimeout(app, 0.25)
                var value: CFTypeRef?
                if AXUIElementCopyAttributeValue(app, "AXFrontmost" as CFString, &value) == .success { break }
                Thread.sleep(forTimeInterval: 0.02)
            }
        }
    }

    /// Every element under `root` with this title and one of these roles.
    static func matches(title: String, roles: Set<String>, under root: AXUIElement, maxDepth: Int = 8) -> [AXUIElement] {
        var found: [AXUIElement] = []
        var level = [root]
        for _ in 0...maxDepth {
            var next: [AXUIElement] = []
            for element in level {
                let role = string(element, "AXRole") ?? ""
                if roles.contains(role), string(element, "AXTitle") == title { found.append(element) }
                // The worksheet grid has a cell per child; nothing to press is inside it.
                if role != "AXLayoutArea" { next += children(element) }
            }
            guard !next.isEmpty, next.count < 3000 else { break }
            level = next
        }
        return found
    }

    static func find(title: String, roles: Set<String>, under root: AXUIElement, maxDepth: Int = 8) -> AXUIElement? {
        matches(title: title, roles: roles, under: root, maxDepth: maxDepth).first
    }

    /// The one element found, or an error: a press is only ever sent to something that
    /// was identified without any doubt.
    private static func only(_ found: [AXUIElement], _ what: String) throws -> AXUIElement {
        guard found.count == 1 else {
            throw AXFailure(message: found.isEmpty ? "Excel shows no \(what)" : "Excel shows \(found.count) things that match \(what); nothing was pressed")
        }
        return found[0]
    }

    /// The menu bar item at this path of titles. Nothing is opened or pressed.
    static func menuItem(_ pid: pid_t, path: [String]) throws -> AXUIElement {
        guard var current = element(attribute(application(pid), "AXMenuBar")) else {
            throw AXFailure(message: "Excel's menu bar could not be read")
        }
        for title in path {
            // A menu bar item or submenu item holds its items inside one AXMenu child.
            let candidates = children(current).flatMap { string($0, "AXRole") == "AXMenu" ? children($0) : [$0] }
            current = try only(candidates.filter { string($0, "AXTitle") == title }, "menu item \"\(title)\" under \(path.joined(separator: " > "))")
        }
        return current
    }

    static func pressMenu(_ pid: pid_t, path: [String], gate: ActionGate) throws {
        let item = try menuItem(pid, path: path)
        guard attribute(item, "AXEnabled") as? Bool == true else {
            throw AXFailure(message: "\(path.joined(separator: " > ")) is greyed out right now")
        }
        try gate.press("AXPress", on: item)
    }

    static let pressableRoles: Set<String> = ["AXButton", "AXRadioButton", "AXCheckBox"]

    /// How far into a dialog every search goes: the arming check's marker search, the badge
    /// read and the press all look at exactly the same elements (breadth-first, at most
    /// `depth` levels below the dialog and `elements` elements in all), so a control one of
    /// them finds the others find too.
    enum DialogSearch {
        static let depth = 6
        static let elements = 400

        /// Walks the dialog's elements in that order and within those limits; `visit` gets
        /// each one's children and returns false to stop (an unanswered question). Returns
        /// false when stopped.
        static func walk(_ dialog: AXUIElement, visit: (AXUIElement) -> [AXUIElement]?) -> Bool {
            var level = [dialog], seen = 0
            for depth in 0...Self.depth {
                var next: [AXUIElement] = []
                for element in level {
                    guard seen < elements else { return true }
                    seen += 1
                    guard let children = visit(element) else { return false }
                    if depth < Self.depth { next += children }
                }
                guard !next.isEmpty else { return true }
                level = next
            }
            return true
        }
    }

    /// The pressable controls titled `title` in a dialog, searched within `DialogSearch`.
    static func dialogMatches(title: String, under dialog: AXUIElement) -> [AXUIElement] {
        var found: [AXUIElement] = []
        _ = DialogSearch.walk(dialog) { element in
            if pressableRoles.contains(string(element, "AXRole") ?? ""), string(element, "AXTitle") == title { found.append(element) }
            return children(element)
        }
        return found
    }

    /// Waits for a window other than the plain workbook window (a dialog or a sheet on it)
    /// to take focus and presses the named control in it.
    static func pressInDialog(_ pid: pid_t, title: String, gate: ActionGate, timeout: TimeInterval = 2) throws {
        let deadline = now + timeout
        repeat {
            if case .open(let dialog) = dialog(pid) {
                let found = matches(title: title, roles: pressableRoles, under: dialog)
                if !found.isEmpty {
                    try gate.press("AXPress", on: only(found, "\"\(title)\" in the dialog"))
                    return
                }
            }
            Thread.sleep(forTimeInterval: 0.05)
        } while mayWait(until: deadline)
        throw AXFailure(message: "No dialog with \"\(title)\" appeared")
    }

    /// Presses the one control titled `press` in the dialog that has the focus right now,
    /// which must be the dialog titled `title`: the letters typed in an open dialog. The
    /// dialog stays open (unless the control is a button that closes it, as Paste Link does).
    /// Nothing is pressed when that dialog is not the one with the focus, when Excel does not
    /// say, when it does not show `marker` (a dialog of the same title with other options),
    /// or when not exactly one radio button, checkbox or button has that title. The dialog's
    /// title and marker are checked again immediately before the press.
    static func pressInOpenDialog(_ pid: pid_t, title: String, press: String, marker: String?, gate: ActionGate) throws {
        let open: AXUIElement
        switch dialog(pid) {
        case .open(let found): open = found
        case .none: throw AXFailure(message: "The \(title) dialog is no longer open")
        case .unknown: throw AXFailure(message: "Excel did not answer, so it is not known whether the \(title) dialog is still open")
        }
        guard string(open, "AXTitle") == title else {
            throw AXFailure(message: "The dialog in front is not \(title)")
        }
        let target = try only(dialogMatches(title: press, under: open), "\"\(press)\" in the \(title) dialog")
        guard attribute(target, "AXEnabled") as? Bool != false else {
            throw AXFailure(message: "\"\(press)\" is greyed out in the \(title) dialog right now")
        }
        // Last checks, with nothing slow after them: still the same dialog in front, still
        // that title, and it shows the marker.
        if let marker, dialogMatches(title: marker, under: open).isEmpty {
            throw AXFailure(message: "The \(title) dialog in front has no \"\(marker)\", so it is another kind of \(title)")
        }
        guard case .open(let stillOpen) = dialog(pid), CFEqual(stillOpen, open), string(stillOpen, "AXTitle") == title else {
            throw AXFailure(message: "The \(title) dialog closed or changed before the press")
        }
        try gate.press("AXPress", on: target)
    }

    /// Excel's main (document) window, which stays the main window while a dialog is up.
    static func mainWindow(_ pid: pid_t) -> AXUIElement? {
        element(attribute(application(pid), "AXMainWindow"))
    }

    /// The self-test's check that the dialog in front is its own, and how it was decided (for
    /// the report): a sheet by the window it sits on (its parent must be the document `title`);
    /// a dialog window by being new: not among `windowsBefore`, the app's windows recorded just
    /// before the test's own press, with the scratch document in front and no dialog open.
    /// (Word and PowerPoint report an app-modal dialog window as the main window, with no
    /// document window in front, so its owner cannot be read from the window list.) With no
    /// record of the windows before, a dialog window is never taken for the test's own.
    static func dialogBelongs(to title: String, _ pid: pid_t, windowsBefore: [AXUIElement]?) -> (belongs: Bool, how: String) {
        guard case .open(let open) = dialog(pid) else { return (false, "no dialog in front") }
        func describe(_ window: AXUIElement?) -> (standard: Bool, title: String) {
            (window.flatMap { string($0, "AXSubrole") } == "AXStandardWindow", window.flatMap { string($0, "AXTitle") } ?? "none")
        }
        if string(open, "AXRole") == "AXSheet" {
            let parent = describe(element(attribute(open, "AXParent")))
            return (parent.standard && parent.title == title, "sheet on the window \"\(parent.title)\"")
        }
        let name = string(open, "AXTitle") ?? "untitled"
        guard let windowsBefore else {
            return (false, "dialog window \"\(name)\"; no record of the windows before the test's press")
        }
        if windowsBefore.contains(where: { CFEqual($0, open) }) {
            return (false, "dialog window \"\(name)\" was already open before the test's press")
        }
        return (true, "dialog window \"\(name)\" opened after the test's press")
    }

    /// The app's windows right now (front to back), for `dialogBelongs`.
    static func windows(_ pid: pid_t) -> [AXUIElement] {
        attribute(application(pid), "AXWindows") as? [AXUIElement] ?? []
    }

    enum DialogReading {
        case open(AXUIElement)
        case none
        /// Excel did not answer. This is never the same as "no dialog": a press Excel has
        /// not got round to yet may still open one.
        case unknown
    }

    /// The dialog or sheet that has keyboard focus in Excel, if Excel says so.
    static func dialog(_ pid: pid_t) -> DialogReading {
        let focused = read(application(pid), "AXFocusedWindow")
        if focused.error == .noValue { return .none }
        guard focused.error == .success, let window = element(focused.value) else { return .unknown }
        let subrole = read(window, "AXSubrole")
        switch subrole.error {
        case .success: if subrole.value as? String != "AXStandardWindow" { return .open(window) }
        case .noValue, .attributeUnsupported: return .open(window)
        default: return .unknown
        }
        let inside = read(window, "AXChildren")
        guard inside.error == .success, let inside = inside.value as? [AXUIElement] else { return .unknown }
        for child in inside {
            let role = read(child, "AXRole")
            guard role.error == .success else { return .unknown }
            if role.value as? String == "AXSheet" { return .open(child) }
        }
        return .none
    }

    enum Dismissal: Equatable {
        /// Excel said twice in a row that no dialog is open. `sawDialog`: one was open and was cancelled.
        case gone(sawDialog: Bool)
        case stillOpen
        /// Excel never answered: a dialog may be open, or may still open.
        case unknown
    }

    /// Closes the dialog that has the focus by its Cancel button (or its close button, or
    /// the cancel action) and keeps at it until `deadline`: "no answer from Excel" is not
    /// taken for "no dialog".
    static func dismissDialog(_ pid: pid_t, until deadline: TimeInterval) -> Dismissal {
        var sawDialog = false, answeredNone = 0, last = Dismissal.unknown
        while mayWait(until: deadline) {
            switch dialog(pid) {
            case .none:
                answeredNone += 1
                if answeredNone == 2 { return .gone(sawDialog: sawDialog) }
                Thread.sleep(forTimeInterval: 0.1)
            case .unknown:
                answeredNone = 0
                last = .unknown
                Thread.sleep(forTimeInterval: 0.05)
            case .open(let dialog):
                answeredNone = 0
                sawDialog = true
                last = .stillOpen
                if let cancel = find(title: "Cancel", roles: ["AXButton"], under: dialog) {
                    try? perform("AXPress", on: cancel)
                } else if let close = element(attribute(dialog, "AXCloseButton")) {
                    try? perform("AXPress", on: close)
                } else {
                    try? perform("AXCancel", on: dialog)
                }
                Thread.sleep(forTimeInterval: 0.15)
            }
        }
        return last
    }

    /// Shows the named ribbon tab in the focused workbook window and returns the ribbon.
    @discardableResult
    static func selectRibbonTab(_ pid: pid_t, tab: String, gate: ActionGate? = nil, stillWanted: () -> Bool = { true }) throws -> AXUIElement {
        guard let window = focusedWindow(pid), string(window, "AXSubrole") == "AXStandardWindow" else {
            throw AXFailure(message: "No workbook window has the focus")
        }
        guard let ribbon = children(window).first(where: { string($0, "AXRole") == "AXTabGroup" }) else {
            throw AXFailure(message: "The ribbon could not be found in the workbook window")
        }
        let tabButton = try only(
            children(ribbon).filter { string($0, "AXRole") == "AXRadioButton" && string($0, "AXTitle") == tab }, "ribbon tab \"\(tab)\"")
        // A collapsed ribbon (tab names only) may report its tab as selected while its commands
        // are hidden: it is pressed anyway, as Windows' KeyTips open a collapsed ribbon. On a
        // ribbon showing commands, pressing the selected tab could collapse it, so never then.
        let selected = (attribute(tabButton, "AXValue") as? NSNumber)?.intValue == 1
        let collapsed = ribbonIsCollapsed(ribbon)
        if collapsed {
            // At most once in 4 s per window, whichever path asks; AltPath never folds it back.
            if !selected || tabAreas(pid, ribbon: ribbon, tab: tab).isEmpty, mayPressCollapsedTab(pid, window: window, tab: tab) {
                try pressTab(pid, tabButton, gate: gate, stillWanted: stillWanted)
                notePressedCollapsedTab(pid, window: window, tab: tab)
            }
        } else if !selected {
            try pressTab(pid, tabButton, gate: gate, stillWanted: stillWanted)
        }
        return ribbon
    }

    /// Presses a ribbon tab. Showing a tab changes nothing in the workbook: it does not count as
    /// the command's press. A badge reading (no gate) asks `stillWanted` last, with nothing
    /// that waits on the app in between: a superseded reading must not change the ribbon.
    private static func pressTab(_ pid: pid_t, _ tabButton: AXUIElement, gate: ActionGate?, stillWanted: () -> Bool) throws {
        // Never in an app that is not in front (its focused window still answers).
        guard isFrontmost(pid) else { throw AXFailure(message: "The app is not in front; no tab was pressed") }
        if let gate {
            try gate.press("AXPress", on: tabButton, isTheCommand: false)
        } else {
            guard stillWanted() else { throw AXFailure(message: "No longer wanted") }
            try perform("AXPress", on: tabButton)
        }
    }

    /// What a drop-down button holds right now. `answered` false: Excel did not say.
    private static func menu(in button: AXUIElement) -> (menu: AXUIElement?, answered: Bool) {
        let inside = read(button, "AXChildren")
        guard inside.error == .success || inside.error == .noValue else { return (nil, false) }
        for child in inside.value as? [AXUIElement] ?? [] {
            let role = read(child, "AXRole")
            guard role.error == .success else { return (nil, false) }
            if role.value as? String == "AXMenu" { return (child, true) }
        }
        return (nil, true)
    }

    /// The commands areas of `tab` among these ribbon children.
    private static func areas(of tab: String, among items: [AXUIElement]) -> [AXUIElement] {
        items.filter { string($0, "AXRole") == "AXScrollArea" && (string($0, "AXDescription") ?? "").hasPrefix(tab + " Tab") }
    }

    /// True only when Excel says, twice 0.15 s apart, that the ribbon is tabs-only high
    /// (`NarrowRibbon.collapsedHeight`) and holds its tabs and no commands area at all: the
    /// ribbon is collapsed to its tab names. A moment without a commands area while tabs swap
    /// is never taken for collapsed, and neither is no answer.
    static func ribbonIsCollapsed(_ ribbon: AXUIElement) -> Bool {
        func once() -> Bool {
            // The height first: one question, and enough for any ribbon showing its commands.
            let height = Double(frame(attribute(ribbon, "AXFrame")).height)
            guard height > 0, height < NarrowRibbon.collapsedHeight else { return false }
            let inside = read(ribbon, "AXChildren")
            guard inside.error == .success, let items = inside.value as? [AXUIElement] else { return false }
            var roles: [String] = []
            for item in items {
                let role = read(item, "AXRole")
                guard role.error == .success, let name = role.value as? String else { return false }
                roles.append(name)
            }
            return NarrowRibbon.ribbonLooksCollapsed(height: height, childRoles: roles)
        }
        guard once() else { return false }
        Thread.sleep(forTimeInterval: 0.15)
        return once()
    }

    /// The shown commands of `tab`: its area in the ribbon or, when the ribbon is collapsed
    /// and the area is not in it, one shown in another window of the app (a flyout).
    private static func tabAreas(_ pid: pid_t, ribbon: AXUIElement, tab: String) -> [AXUIElement] {
        let items = children(ribbon)
        let inRibbon = areas(of: tab, among: items)
        // Another tab's area: the ribbon is showing commands, just not this tab's yet.
        if !inRibbon.isEmpty || items.contains(where: { string($0, "AXRole") == "AXScrollArea" }) { return inRibbon }
        var found: [AXUIElement] = []
        // Never a document window: another workbook's ribbon is not this one's flyout.
        for window in windows(pid) where string(window, "AXSubrole") != "AXStandardWindow" {
            var level = children(window)
            for _ in 0..<2 where found.isEmpty {
                found += areas(of: tab, among: level)
                level = level.flatMap(children)
            }
            if !found.isEmpty { break }
        }
        return found
    }

    /// Every control in these commands areas that fits this name and these roles.
    private static func ribbonControls(_ areas: [AXUIElement], control: String, roles: Set<String>) -> [AXUIElement] {
        let name = RibbonControlName(control)
        var level = areas
        var found: [AXUIElement] = []
        for _ in 0...3 {
            var next: [AXUIElement] = []
            for element in level {
                let role = string(element, "AXRole") ?? ""
                if roles.contains(role), name.matches(
                    title: string(element, "AXTitle") ?? "", description: string(element, "AXDescription") ?? "",
                    help: string(element, "AXHelp") ?? "") {
                    found.append(element)
                }
                if role == "AXGroup" || role == "AXScrollArea" { next += children(element) }
            }
            level = next
        }
        return found
    }

    /// One element of a tab's commands, with what it is called.
    struct TabItem {
        let element: AXUIElement
        let role: String, title: String, description: String, help: String
    }

    /// Everything in these commands areas, walked exactly as `ribbonControls` walks them.
    static func tabItems(_ areas: [AXUIElement]) -> [TabItem] {
        var level = areas
        var items: [TabItem] = []
        for _ in 0...3 {
            var next: [AXUIElement] = []
            for element in level {
                let role = string(element, "AXRole") ?? ""
                items.append(TabItem(element: element, role: role, title: string(element, "AXTitle") ?? "",
                                     description: string(element, "AXDescription") ?? "", help: string(element, "AXHelp") ?? ""))
                if role == "AXGroup" || role == "AXScrollArea" { next += children(element) }
            }
            level = next
        }
        return items
    }

    private static func roles(for role: String?) -> Set<String> {
        role.map { [$0] } ?? pressableRoles.union(["AXMenuButton", "AXComboBox", "AXPopUpButton", "AXIncrementor", "AXTextField"])
    }

    // MARK: - Narrow window and collapsed ribbon

    /// A collapsed ribbon group (a narrow window's single button for a whole group) that was
    /// opened to reach a control inside it.
    struct OpenedGroup: @unchecked Sendable {
        let pid: pid_t
        let button: AXUIElement
        let name: String
        /// What opening it showed: a menu or popover in the button, or a new window or
        /// element of the app.
        let container: AXUIElement
        let isWindow: Bool
    }

    /// A control found on a tab, and the collapsed group opened to reach it (nil: shown on the tab).
    struct RibbonHit {
        let control: AXUIElement
        let group: OpenedGroup?
    }

    /// Longest the search through collapsed groups may go on (an action's own deadline still applies).
    static let fallbackBudget: TimeInterval = 2.5

    private struct Parked: @unchecked Sendable {
        let id: String
        let group: OpenedGroup
    }

    /// A group the badges opened for a drop-down in it, handed to the action its letters fire.
    private static let parked = OSAllocatedUnfairLock<Parked?>(initialState: nil)

    /// The badge reading hands a group it opened (with the drop-down in it) to the action
    /// fired for that drop-down; `id` is "tab|control". Any group parked before is closed.
    static func parkGroup(_ group: OpenedGroup, for id: String) {
        let old = parked.withLock { slot -> Parked? in
            defer { slot = Parked(id: id, group: group) }
            return slot
        }
        if let old { closeGroup(old.group) }
    }

    /// Closes a parked group nobody took.
    static func closeParkedGroup() {
        if let old = parked.withLock({ slot -> Parked? in defer { slot = nil }; return slot }) { closeGroup(old.group) }
    }

    private static func takeParkedGroup(id: String, control: String, roles: Set<String>) -> RibbonHit? {
        guard let taken = parked.withLock({ slot -> Parked? in defer { slot = nil }; return slot }) else { return nil }
        if taken.id == id {
            let inside = controls(in: taken.group.container, control: control, roles: roles)
            if inside.count == 1 { return RibbonHit(control: inside[0], group: taken.group) }
        }
        closeGroup(taken.group)
        return nil
    }

    /// "excel", "word" or "powerpoint", for `NarrowRibbon`.
    static func appKey(_ pid: pid_t) -> String {
        OfficeApp(bundleID: NSRunningApplication(processIdentifier: pid)?.bundleIdentifier)?.rawValue ?? OfficeApp.excel.rawValue
    }

    private static let bundledTables = OSAllocatedUnfairLock<[String: SequenceTable]>(initialState: [:])

    /// The control names the bundled sequence file uses on `tab`: buttons with such a name
    /// are commands, never collapsed groups. The bundle's file is the one the keyboard runs,
    /// and the self-test and the probe refuse to run unless it equals Resources/. Nil when it
    /// cannot be read: then no group is ever opened (fail closed).
    static func commandNames(app: String, tab: String) -> Set<String>? {
        let table = bundledTables.withLock { cache -> SequenceTable? in
            if let known = cache[app] { return known }
            guard let office = OfficeApp(rawValue: app),
                  let url = Bundle.main.url(forResource: office.sequencesResource, withExtension: "json"),
                  let data = try? Data(contentsOf: url), let loaded = try? SequenceTable(jsonData: data) else { return nil }
            cache[app] = loaded
            return loaded
        }
        return table?.ribbonControlNames(onTab: tab)
    }

    /// The tab's buttons as `NarrowRibbon` sees them, with their elements.
    static func groupButtons(_ items: [TabItem]) -> [(element: AXUIElement, button: NarrowRibbon.Button)] {
        items.filter { NarrowRibbon.buttonRoles.contains($0.role) }.map { item in
            let value = (string(item.element, "AXValue") ?? "").isEmpty == false
            return (item.element, NarrowRibbon.Button(role: item.role, title: item.title, description: item.description, help: item.help, hasValue: value))
        }
    }

    static func actionNames(_ element: AXUIElement) -> [String] {
        var names: CFArray?
        guard AXUIElementCopyActionNames(element, &names) == .success else { return [] }
        return names as? [String] ?? []
    }

    /// Controls inside an opened group that are the wanted one, by the tab's own rules
    /// (`NarrowRibbon.matchesInGroup`: same roles, strict name first). Walked as the tab is:
    /// only through containers (groups, scroll areas, and the popover, window or menu that
    /// holds them), never into a control, one level deeper than on the tab for that holder.
    static func controls(in container: AXUIElement, control: String, roles: Set<String>) -> [AXUIElement] {
        let holders: Set<String> = ["AXGroup", "AXScrollArea", "AXPopover", "AXWindow", "AXMenu"]
        var elements: [AXUIElement] = []
        var facts: [(role: String, title: String, description: String, help: String)] = []
        var level = [container]
        for depth in 0...4 {
            var next: [AXUIElement] = []
            for element in level {
                let role = string(element, "AXRole") ?? ""
                if depth > 0 {
                    elements.append(element)
                    facts.append((role, string(element, "AXTitle") ?? "", string(element, "AXDescription") ?? "", string(element, "AXHelp") ?? ""))
                }
                if holders.contains(role) { next += children(element) }
            }
            guard !next.isEmpty else { break }
            level = next
        }
        return NarrowRibbon.matchesInGroup(facts, wanted: RibbonControlName(control), roles: roles).map { elements[$0] }
    }

    /// One question asked whatever the action's deadline (cleanup must see what it closes).
    private static func readNow(_ element: AXUIElement, _ name: String, timeout: Float = 0.3) -> (error: AXError, value: Any?) {
        AXUIElementSetMessagingTimeout(element, timeout)
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, name as CFString, &value)
        return (error, error == .success ? value : nil)
    }

    /// Subroles of a new window that may be a group's popover or panel. A document window
    /// or a dialog is never taken for a group.
    private static let groupWindowSubroles: Set<String> = ["", "AXFloatingWindow", "AXSystemFloatingWindow", "AXUnknown"]

    private enum Appeared {
        case group(OpenedGroup)
        case dialog
    }

    /// Whatever opening `button` has shown since the `before` lists were taken.
    private static func appeared(
        _ pid: pid_t, button: AXUIElement, name: String, document: AXUIElement?,
        windowsBefore: [AXUIElement], appBefore: [AXUIElement], documentBefore: [AXUIElement]
    ) -> Appeared? {
        func isNew(_ element: AXUIElement, _ before: [AXUIElement]) -> Bool { !before.contains { CFEqual($0, element) } }
        let popupRoles: Set<String> = ["AXMenu", "AXPopover"]
        let focused = focusedWindow(pid)
        for window in windows(pid) where isNew(window, windowsBefore) {
            let subrole = string(window, "AXSubrole") ?? ""
            if subrole == "AXStandardWindow" { continue }
            // A new window holding the focus, or one that says it is a dialog, is a dialog.
            if focused.map({ CFEqual($0, window) }) == true || subrole == "AXDialog" || subrole == "AXSystemDialog" { return .dialog }
            if groupWindowSubroles.contains(subrole) { return .group(OpenedGroup(pid: pid, button: button, name: name, container: window, isWindow: true)) }
        }
        for child in children(application(pid)) where isNew(child, appBefore) && popupRoles.contains(string(child, "AXRole") ?? "") {
            return .group(OpenedGroup(pid: pid, button: button, name: name, container: child, isWindow: false))
        }
        if let document {
            for child in children(document) where isNew(child, documentBefore) {
                let role = string(child, "AXRole") ?? ""
                if role == "AXSheet" { return .dialog }
                if popupRoles.contains(role) { return .group(OpenedGroup(pid: pid, button: button, name: name, container: child, isWindow: false)) }
            }
        }
        if let inside = children(button).first(where: { popupRoles.contains(string($0, "AXRole") ?? "") }) {
            return .group(OpenedGroup(pid: pid, button: button, name: name, container: inside, isWindow: false))
        }
        return nil
    }

    /// Opens a collapsed group's button and returns what that showed: a new popover-like
    /// window of the app, a new menu or popover of the app or of the document window, or a
    /// menu or popover inside the button. Only buttons named after a group come here
    /// (`NarrowRibbon.candidates`). A plain button is pressed; a drop-down gets its menu
    /// action when it offers one.
    /// Every other outcome throws, and ends with nothing of ours open: a dialog the press
    /// opened instead is cancelled; when nothing showed in time the button is cancelled and,
    /// within the cleanup time (keys held), anything that shows late is closed. Once cleanup
    /// has begun, no further group is tried.
    static func openGroup(
        _ pid: pid_t, button: AXUIElement, name: String, gate: ActionGate?, until: TimeInterval, stillWanted: () -> Bool = { true }
    ) throws -> OpenedGroup {
        // Nothing is opened without time to watch it open (and close it), nor without a full
        // record of what was open before: an unread list would make an old window look new.
        guard mayWait(until: now + 0.3) else { throw AXFailure(message: "No time left to open the collapsed \(name) group") }
        func list(_ element: AXUIElement, _ name: String) -> [AXUIElement]? {
            let answer = read(element, name)
            if answer.error == .noValue { return [] }
            guard answer.error == .success else { return nil }
            return answer.value as? [AXUIElement] ?? []
        }
        let document = focusedWindow(pid)
        guard let windowsBefore = list(application(pid), "AXWindows"), let appBefore = list(application(pid), "AXChildren"),
              let documentBefore = document.map({ list($0, "AXChildren") }) ?? [] else {
            throw AXFailure(message: "What was open before the collapsed \(name) group could not be read; it was not opened")
        }
        let offered = actionNames(button)
        let role = string(button, "AXRole") ?? ""
        let action = role == "AXButton" && offered.contains("AXPress") ? "AXPress"
            : offered.contains("AXShowMenu") ? "AXShowMenu" : "AXPress"
        // Showing a group's controls changes nothing in the document: not the command's press.
        // A badge reading asks whether it is still wanted last, right before the press.
        if let gate {
            try gate.press(action, on: button, isTheCommand: false)
        } else {
            guard stillWanted() else { throw AXFailure(message: "No longer wanted") }
            try perform(action, on: button)
        }

        func look() -> Appeared? {
            appeared(pid, button: button, name: name, document: document, windowsBefore: windowsBefore, appBefore: appBefore, documentBefore: documentBefore)
        }
        func dialogInstead() throws -> Never {
            if let gate {
                gate.beginCleanup()
            } else {
                let extended = now + 1.6
                giveUpAt.withLock { $0 = max($0, extended) }
            }
            let closed = cancelNewDialog(pid, windowsBefore: windowsBefore, documentBefore: documentBefore, until: gate?.cleanupDeadline ?? now + 1.5)
            throw AXFailure(message: "Opening the collapsed \(name) group opened a dialog instead" + (closed ? "; it was cancelled" : "; ATTENTION: it could not be closed"),
                            unsure: !closed)
        }
        let deadline = min(until, now + 0.8)
        repeat {
            switch look() {
            case .group(let group): return group
            case .dialog: try dialogInstead()
            case nil: Thread.sleep(forTimeInterval: 0.04)
            }
        } while mayWait(until: deadline)

        // Nothing showed: keys held from here, cancel, then keep watching a little for anything
        // that shows late. A badge reading (no gate) gets the same watch on its own allowance.
        if let gate {
            gate.beginCleanup()
        } else {
            let extended = now + 1.1
            giveUpAt.withLock { $0 = max($0, extended) }
        }
        try? perform("AXCancel", on: button)
        let watchUntil = min(gate?.cleanupDeadline ?? .infinity, now + 1.0)
        while now < watchUntil {
            switch look() {
            case .group(let late):
                if !closeGroup(late) {
                    throw AXFailure(message: "The collapsed \(name) group opened late and could not be closed", unsure: true)
                }
                throw AXFailure(message: "The collapsed \(name) group opened too late and was closed again")
            case .dialog: try dialogInstead()
            case nil: Thread.sleep(forTimeInterval: 0.05)
            }
        }
        throw AXFailure(message: "Opening the collapsed \(name) group showed nothing")
    }

    /// Cancels a dialog a group button's press opened. Only a dialog that was not there
    /// before the press is touched. True: none of ours is left.
    private static func cancelNewDialog(_ pid: pid_t, windowsBefore: [AXUIElement], documentBefore: [AXUIElement], until deadline: TimeInterval) -> Bool {
        guard case .open(let open) = dialog(pid) else { return true }
        guard !windowsBefore.contains(where: { CFEqual($0, open) }), !documentBefore.contains(where: { CFEqual($0, open) }) else { return true }
        if case .gone = dismissDialog(pid, until: deadline) { return true }
        return false
    }

    /// Whether a group opened by `openGroup` is still showing. A window by the app's window
    /// list; a popover by still existing; a menu by the window server (Excel keeps answering
    /// for a closed menu's items, so Accessibility alone cannot tell).
    static func groupIsShown(_ group: OpenedGroup) -> Bool {
        if group.isWindow {
            let listed = readNow(application(group.pid), "AXWindows")
            guard listed.error == .success else { return true }
            return (listed.value as? [AXUIElement] ?? []).contains { CFEqual($0, group.container) }
        }
        let role = readNow(group.container, "AXRole")
        if role.error == .invalidUIElement { return false }
        guard role.error == .success else { return true }
        if role.value as? String == "AXPopover" { return true }
        // A menu: is a menu window of the app on screen where it says it is?
        return isOnScreen(group.container, pid: group.pid)
    }

    /// Closes a group opened by `openGroup` with its cancel action (never a key press, which
    /// could reach the document) and checks it is gone: twice on what opened, then on the
    /// button. Runs regardless of the action's deadline. False: still showing after all that.
    @discardableResult
    static func closeGroup(_ group: OpenedGroup) -> Bool {
        for attempt in 0..<3 {
            try? perform("AXCancel", on: attempt < 2 ? group.container : group.button)
            let deadline = now + 0.4
            repeat {
                if !groupIsShown(group) { return true }
                Thread.sleep(forTimeInterval: 0.05)
            } while now < deadline
        }
        return !groupIsShown(group)
    }

    /// Everything inside an opened group, with frames, for the badges of its controls: walked as
    /// `controls(in:)` walks it (through holders only, never into a control). Reads draw on
    /// `giveUpAt`.
    static func groupElements(_ group: OpenedGroup, tab: String) -> [RibbonElement] {
        let holders: Set<String> = ["AXGroup", "AXScrollArea", "AXPopover", "AXWindow", "AXMenu"]
        var result: [RibbonElement] = []
        var level = [group.container]
        for depth in 0...4 {
            var next: [AXUIElement] = []
            for element in level {
                let role = string(element, "AXRole") ?? ""
                if holders.contains(role) {
                    next += children(element)
                } else if depth > 0 {
                    result.append(RibbonElement(
                        title: string(element, "AXTitle") ?? "", description: string(element, "AXDescription") ?? "",
                        help: string(element, "AXHelp") ?? "", role: role, frame: frame(attribute(element, "AXFrame")), tab: tab,
                        hasValue: !(string(element, "AXValue") ?? "").isEmpty))
                }
            }
            guard !next.isEmpty else { break }
            level = next
        }
        return result
    }

    /// Opens the collapsed group `name` on `tab` because its KeyTip was typed, for its
    /// controls' badges: only a button named after one of the tab's groups (`NarrowRibbon`),
    /// shown exactly once, with no value, and not a name the sequence file uses on the tab.
    /// Opening shows the group and changes nothing in the document (`openGroup`, no gate:
    /// `stillWanted` is asked right before the press). Every question ends within `allowance`
    /// (closing what it opened excepted). Nil: not opened, and nothing of ours left open.
    static func openGroupForBadges(
        _ pid: pid_t, tab: String, name: String, within allowance: TimeInterval, stillWanted: () -> Bool
    ) -> (group: OpenedGroup, elements: [RibbonElement])? {
        let limit = now + allowance
        giveUpAt.withLock { $0 = limit }
        defer { giveUpAt.withLock { $0 = .infinity } }
        let app = appKey(pid)
        guard NarrowRibbon.groupNames(app: app, tab: tab).contains(name), let commands = commandNames(app: app, tab: tab),
              !commands.contains(name), stillWanted(), let ribbon = try? selectRibbonTab(pid, tab: tab, stillWanted: stillWanted) else { return nil }
        // Counted by the same filter as the badges (`NarrowRibbon.isGroupButton`): a zero-size
        // leftover with the same name is neither counted nor opened.
        let buttons = groupButtons(tabItems(tabAreas(pid, ribbon: ribbon, tab: tab))).filter {
            $0.button.label == name && !$0.button.hasValue && NarrowRibbon.hasButtonSize(frame(attribute($0.element, "AXFrame")))
        }
        guard buttons.count == 1, attribute(buttons[0].element, "AXEnabled") as? Bool != false,
              let group = try? openGroup(pid, button: buttons[0].element, name: name, gate: nil, until: limit, stillWanted: stillWanted)
        else { return nil }
        // Let it finish drawing its controls.
        var elements = groupElements(group, tab: tab)
        let settle = min(limit, now + 0.3)
        // A superseded reading stops waiting at once; the caller still keeps or closes the group.
        while !elements.contains(where: { $0.frame.width >= 4 }), mayWait(until: settle), stillWanted() {
            Thread.sleep(forTimeInterval: 0.05)
            elements = groupElements(group, tab: tab)
        }
        return (group, elements)
    }

    /// `groupElements` within `allowance`, for a later level's badges in a group still open.
    static func groupElements(_ group: OpenedGroup, tab: String, within allowance: TimeInterval) -> [RibbonElement] {
        let limit = now + allowance
        giveUpAt.withLock { $0 = limit }
        defer { giveUpAt.withLock { $0 = .infinity } }
        return groupElements(group, tab: tab)
    }

    /// When the tab shows no control by that name, its collapsed groups are opened one at a
    /// time (best guess first, at most `NarrowRibbon.candidateCap`) and searched; the first
    /// that holds the control exactly once is left open and returned. Every other one is
    /// closed again, with the keys held (`beginCleanup`) while it closes. No group is opened
    /// once the action may no longer press, nor past `deadline`. Before each group the tab is
    /// searched again (`onTab`), so a control that shows up late on the tab is found as before.
    /// Nil: there were no collapsed groups to try, or `commands` could not be read.
    private static func searchCollapsedGroups(
        _ pid: pid_t, buttons: [(element: AXUIElement, button: NarrowRibbon.Button)], tab: String, control: String, role: String?,
        roles: Set<String>, gate: ActionGate?, until deadline: TimeInterval, stillWanted: () -> Bool, onTab: () -> [AXUIElement]
    ) throws -> RibbonHit? {
        let app = appKey(pid)
        // Without the sequence file nothing tells a group from a command of the same name: open nothing.
        guard let commands = commandNames(app: app, tab: tab) else { return nil }
        let order = NarrowRibbon.candidates(buttons.map(\.button), wanted: RibbonControlName(control), role: role, app: app, tab: tab, commands: commands)
        guard !order.isEmpty else { return nil }
        let openUntil = min(deadline, gate?.deadline ?? .infinity)
        var tried: [String] = []
        for index in order {
            guard mayWait(until: openUntil), stillWanted(), gate?.mayPress ?? true else { break }
            let late = onTab()
            if !late.isEmpty { return RibbonHit(control: try only(late, "\"\(control)\" on the \(tab) tab"), group: nil) }
            let (element, button) = buttons[index]
            guard attribute(element, "AXEnabled") as? Bool != false else { continue }
            tried.append(button.label)
            let group = try openGroup(pid, button: element, name: button.label, gate: gate, until: openUntil, stillWanted: stillWanted)
            // Let the group finish drawing its controls.
            var inside = controls(in: group.container, control: control, roles: roles)
            let settle = min(openUntil, now + 0.3)
            while inside.isEmpty, mayWait(until: settle) {
                Thread.sleep(forTimeInterval: 0.05)
                inside = controls(in: group.container, control: control, roles: roles)
            }
            if inside.count == 1 { return RibbonHit(control: inside[0], group: group) }
            // The keys stay held while it closes, however late that is; after that the action
            // only closes what it opened, so a keyboard action tries no further group.
            gate?.beginCleanup()
            if !closeGroup(group) {
                throw AXFailure(message: "The collapsed \(button.label) group on the \(tab) tab could not be closed again", unsure: true)
            }
            if inside.count > 1 {
                throw AXFailure(message: "The collapsed \(button.label) group on the \(tab) tab shows \(inside.count) things that match \"\(control)\"; nothing was pressed")
            }
            if gate != nil {
                throw AXFailure(message: "The \(tab) tab shows no \"\(control)\" control, nor does its collapsed \(button.label) group; no other group was tried")
            }
        }
        let late = onTab()
        if !late.isEmpty { return RibbonHit(control: try only(late, "\"\(control)\" on the \(tab) tab"), group: nil) }
        throw AXFailure(message: "The \(tab) tab shows no \"\(control)\" control, nor do its collapsed groups tried (\(tried.joined(separator: ", ")))")
    }

    /// The one control the name points at on `tab`, which is shown first. Nothing is pressed
    /// on it. Throws unless exactly one control fits. When the tab's commands are hidden (a
    /// collapsed ribbon) the tab is pressed once more; when the window is so narrow that
    /// Office collapsed groups into single buttons, those are opened in turn and searched,
    /// and the one holding the control is left open (`RibbonHit.group`: close it when done).
    /// `wait`: how long the tab may take to show the control (as before: 1.5 s); `budget`
    /// bounds the whole search; `stillWanted` (badge readings) stops it early and is asked
    /// right before every press.
    static func findRibbonControl(
        _ pid: pid_t, tab: String, control: String, role: String?, gate: ActionGate? = nil,
        wait: TimeInterval = 1.5, budget: TimeInterval = fallbackBudget, stillWanted: () -> Bool = { true }
    ) throws -> RibbonHit {
        let wanted = roles(for: role)
        if let hit = takeParkedGroup(id: "\(tab)|\(control)", control: control, roles: wanted) { return hit }
        let ribbon = try selectRibbonTab(pid, tab: tab, gate: gate, stillWanted: stillWanted)
        let started = now
        let deadline = started + wait
        var found: [AXUIElement] = [], areas: [AXUIElement] = []
        var areaSince: TimeInterval?, pressedAgain = false, checkedSqueeze = false
        let app = appKey(pid)
        repeat {
            areas = tabAreas(pid, ribbon: ribbon, tab: tab)
            found = ribbonControls(areas, control: control, roles: wanted)
            if !found.isEmpty { break }
            if areas.isEmpty {
                // Still no commands for the tab: a collapsed ribbon that the first press did not open.
                if !pressedAgain, now - started > 0.4, ribbonIsCollapsed(ribbon) {
                    pressedAgain = true
                    let window = focusedWindow(pid)
                    // Not within 4 s of any press of this tab in this window (the first one included).
                    if mayPressCollapsedTab(pid, window: window, tab: tab) {
                        let tabButton = try only(
                            children(ribbon).filter { string($0, "AXRole") == "AXRadioButton" && string($0, "AXTitle") == tab }, "ribbon tab \"\(tab)\"")
                        try pressTab(pid, tabButton, gate: gate, stillWanted: stillWanted)
                        notePressedCollapsedTab(pid, window: window, tab: tab)
                    }
                }
            } else {
                // The tab's own area has been showing for 0.25 s and the name is not on it.
                // Only if the very group the control is known to sit in shows collapsed is
                // that group tried without waiting out the rest of the 1.5 s (a keyboard
                // action has 1.7 s in all); otherwise the old wait stands. The tab is searched
                // again right before the group opens, before any cleanup, so a control that
                // drew meanwhile is pressed on the tab. Checked once, on a fresh walk.
                let since = areaSince ?? now
                areaSince = since
                if !checkedSqueeze, now - since > 0.25 {
                    checkedSqueeze = true
                    if let commands = commandNames(app: app, tab: tab), NarrowRibbon.startsEarly(
                        groupButtons(tabItems(areas)).map(\.button), wanted: RibbonControlName(control), role: role, app: app, tab: tab, commands: commands) { break }
                }
            }
            Thread.sleep(forTimeInterval: 0.05)
        } while mayWait(until: deadline) && stillWanted()
        guard !areas.isEmpty, stillWanted() else {
            throw AXFailure(message: "The \(tab) tab shows no \"\(control)\" control (is the ribbon collapsed or the window narrow?)")
        }
        // One fresh walk for what follows.
        let items = found.isEmpty ? tabItems(areas) : []
        // An icon-only button in a narrow window may carry its name as help text only.
        if found.isEmpty {
            let name = RibbonControlName(control)
            found = items.filter {
                wanted.contains($0.role) && name.matchesLoosely(title: $0.title, description: $0.description, help: $0.help)
            }.map(\.element)
        }
        if !found.isEmpty { return RibbonHit(control: try only(found, "\"\(control)\" on the \(tab) tab"), group: nil) }
        let onTab = { ribbonControls(tabAreas(pid, ribbon: ribbon, tab: tab), control: control, roles: wanted) }
        if let hit = try searchCollapsedGroups(
            pid, buttons: groupButtons(items), tab: tab, control: control, role: role, roles: wanted, gate: gate,
            until: started + budget, stillWanted: stillWanted, onTab: onTab) {
            return hit
        }
        throw AXFailure(message: "The \(tab) tab shows no \"\(control)\" control (is the ribbon collapsed or the window narrow?)")
    }

    /// Opens a ribbon drop-down so its items can get KeyTip badges, as typing the
    /// drop-down's letters does on Windows. Returns the open menu and its items, and the
    /// collapsed group opened to reach it, if any; nil when the control is not found exactly
    /// once or the drop-down does not show as a menu (any group opened is closed again).
    /// It shares the queue with the actions, so every question it asks ends within
    /// `allowance` (closing what it opened excepted): a drop-down item's letter typed next
    /// must not wait behind it.
    static func openDropDown(
        _ pid: pid_t, tab: String, control: String, role: String?, within allowance: TimeInterval = 1.0,
        stillWanted: () -> Bool = { true }
    ) -> (menu: AXUIElement, items: [RibbonElement], group: OpenedGroup?)? {
        let limit = now + allowance
        giveUpAt.withLock { $0 = limit }
        defer { giveUpAt.withLock { $0 = .infinity } }
        guard let hit = try? findRibbonControl(pid, tab: tab, control: control, role: role, wait: allowance, budget: allowance, stillWanted: stillWanted)
        else { return nil }
        let target = hit.control
        func giveUp() -> (menu: AXUIElement, items: [RibbonElement], group: OpenedGroup?)? {
            if let group = hit.group { closeGroup(group) }
            return nil
        }
        guard attribute(target, "AXEnabled") as? Bool != false, stillWanted() else { return giveUp() }
        if menu(in: target).menu == nil { try? perform("AXShowMenu", on: target) }
        let deadline = now + 0.8
        var reading = menu(in: target)
        while reading.menu == nil, mayWait(until: deadline) {
            Thread.sleep(forTimeInterval: 0.03)
            reading = menu(in: target)
        }
        guard let open = reading.menu else { return giveUp() }
        let items = children(open).compactMap { item -> RibbonElement? in
            guard let title = string(item, "AXTitle"), !title.isEmpty else { return nil }
            return RibbonElement(title: title, role: "AXMenuItem", frame: frame(attribute(item, "AXFrame")), tab: tab)
        }
        return (open, items, hit.group)
    }

    /// Opens the sub-menu of the line titled `item` in an open drop-down so its choices can
    /// get badges. Nil unless exactly one line has that title and it holds a sub-menu.
    static func openSubmenu(_ menu: AXUIElement, item: String, tab: String) -> [RibbonElement]? {
        let lines = children(menu).filter { string($0, "AXTitle") == item }
        guard lines.count == 1, let line = lines.first,
              let sub = children(line).first(where: { string($0, "AXRole") == "AXMenu" }) else { return nil }
        func choices() -> [RibbonElement] {
            children(sub).compactMap { choice in
                guard let title = string(choice, "AXTitle"), !title.isEmpty else { return nil }
                return RibbonElement(title: title, role: "AXMenuItem", frame: frame(attribute(choice, "AXFrame")), tab: tab)
            }
        }
        // A closed sub-menu's choices have no size yet; opening it only shows them.
        if !choices().contains(where: { $0.frame.width > 4 }) { try? perform("AXPress", on: line) }
        let deadline = now + 0.6
        var found = choices()
        while !found.contains(where: { $0.frame.width > 4 }), mayWait(until: deadline) {
            Thread.sleep(forTimeInterval: 0.03)
            found = choices()
        }
        return found
    }

    static func closeMenu(_ menu: AXUIElement) {
        try? perform("AXCancel", on: menu)
    }

    static func pressRibbon(_ pid: pid_t, tab: String, control: String, role: String?, use: RibbonUse, gate: ActionGate) throws {
        let hit = try findRibbonControl(pid, tab: tab, control: control, role: role, gate: gate)
        guard let group = hit.group else {
            return try pressRibbonControl(hit.control, control: control, use: use, gate: gate)
        }
        // A drop-down or box the user asked for inside the group: kept open, owned until the
        // user is done with it (`inUseIsOver`).
        func keepInUse() {
            switch use {
            case .openMenu, .focus: noteInUse(InUse(pid: pid, group: group, target: hit.control, isMenu: use == .openMenu))
            case .press, .chooseItem: break
            }
        }
        do {
            try pressRibbonControl(hit.control, control: control, use: use, gate: gate)
        } catch {
            // Never leave a collapsed group open behind a failed action; the keys stay held meanwhile.
            gate.beginCleanup()
            guard closeGroup(group) else {
                let why = (error as? AXFailure)?.message ?? String(describing: error)
                throw AXFailure(message: why + "; ATTENTION: the collapsed \(group.name) group could not be closed", unsure: true)
            }
            throw error
        }
        switch use {
        case .press, .chooseItem:
            // As on Windows, the group closes after its command. Office usually closes it
            // itself; if it is still open a moment later, it is cancelled, with the keys
            // held while it closes.
            Thread.sleep(forTimeInterval: 0.1)
            if groupIsShown(group) { gate.beginCleanup() }
            guard closeGroup(group) else {
                throw AXFailure(message: "\"\(control)\" was pressed, but the collapsed \(group.name) group it is in could not be closed", unsure: true)
            }
        case .openMenu, .focus:
            // The drop-down or box the user asked for lives in the group: it stays open.
            keepInUse()
        }
    }

    private static func pressRibbonControl(_ target: AXUIElement, control: String, use: RibbonUse, gate: ActionGate) throws {
        guard attribute(target, "AXEnabled") as? Bool != false else {
            throw AXFailure(message: "\"\(control)\" is greyed out right now")
        }
        switch use {
        case .press:
            try gate.press("AXPress", on: target)
        case .openMenu:
            // Already open (its letters were just typed): leave it open.
            if menu(in: target).menu == nil { try gate.press("AXShowMenu", on: target) }
        case .focus:
            guard gate.mayPress else {
                throw AXFailure(message: "Excel was not ready in time (or the wait was ended), so nothing more was pressed")
            }
            gate.markCommandSent()
            let result = AXUIElementSetAttributeValue(target, "AXFocused" as CFString, kCFBooleanTrue)
            guard result == .success else { throw AXFailure(message: "Excel did not put the keyboard in \"\(control)\" (\(result.rawValue))") }
        case .chooseItem(let title):
            // The drop-down is usually open already: typing its letters opened it to show
            // the items' badges. Pressing it again would close it.
            var reading = menu(in: target)
            if reading.menu == nil {
                try gate.press("AXShowMenu", on: target)
                reading = menu(in: target)
            }
            // The open drop-down appears as a menu inside its button.
            let menuDeadline = now + 1.5
            while reading.menu == nil, mayWait(until: menuDeadline) {
                Thread.sleep(forTimeInterval: 0.03)
                reading = menu(in: target)
            }
            guard let menu = reading.menu else {
                if reading.answered { throw AXFailure(message: "The \"\(control)\" drop-down did not open") }
                // Excel has the press but has not answered since: the drop-down may open
                // any moment, and keys typed into an open drop-down choose from it.
                gate.beginCleanup()
                var saidNoMenu = 0
                while mayWait(until: gate.cleanupDeadline) {
                    let late = Self.menu(in: target)
                    if let opened = late.menu {
                        try? perform("AXCancel", on: opened)
                        throw AXFailure(message: "The \"\(control)\" drop-down opened too late and was closed again")
                    }
                    saidNoMenu = late.answered ? saidNoMenu + 1 : 0
                    if saidNoMenu == 2 { throw AXFailure(message: "The \"\(control)\" drop-down did not open") }
                    Thread.sleep(forTimeInterval: 0.1)
                }
                throw AXFailure(message: "Excel stopped answering after the \"\(control)\" drop-down was asked for; it may be open", unsure: true)
            }
            do {
                // "Line>Choice" picks a choice in the sub-menu of a line.
                let path = title.components(separatedBy: ">")
                var item = try only(children(menu).filter { string($0, "AXTitle") == path[0] }, "\"\(path[0])\" in the \"\(control)\" drop-down")
                if path.count == 2 {
                    guard let sub = children(item).first(where: { string($0, "AXRole") == "AXMenu" }) else {
                        throw AXFailure(message: "\"\(path[0])\" in the \"\(control)\" drop-down has no sub-menu")
                    }
                    let shown = children(sub).contains { (frame(attribute($0, "AXFrame"))).width > 4 }
                    if !shown { try gate.press("AXPress", on: item, isTheCommand: false) }
                    item = try only(children(sub).filter { string($0, "AXTitle") == path[1] }, "\"\(path[1])\" under \"\(path[0])\"")
                }
                guard attribute(item, "AXEnabled") as? Bool == true else {
                    throw AXFailure(message: "\"\(title)\" in the \"\(control)\" drop-down is greyed out right now")
                }
                try gate.press("AXPress", on: item)
            } catch {
                // Never leave a drop-down open behind a failed action.
                try? perform("AXCancel", on: menu)
                throw error
            }
        }
    }

    // MARK: - A collapsed ribbon's tab pressed by the app; a group in use

    /// Which collapsed ribbon tabs the app pressed, in which window, and when (uptime). A
    /// collapsed ribbon's tab is pressed at most once in `collapsedTabPressInterval` per
    /// window, by any path (badges, actions, the second press): pressing it again could fold
    /// back what the first press showed. AltPath never folds a collapsed ribbon back itself.
    private struct TabPress: @unchecked Sendable {
        let pid: pid_t
        let window: AXUIElement
        let tab: String
        let at: TimeInterval
    }

    static let collapsedTabPressInterval: TimeInterval = 4
    private static let tabPresses = OSAllocatedUnfairLock<[TabPress]>(initialState: [])

    /// False when this collapsed ribbon's `tab` in `window` was pressed by the app less than
    /// 4 s ago (or the window is unknown).
    static func mayPressCollapsedTab(_ pid: pid_t, window: AXUIElement?, tab: String) -> Bool {
        guard let window else { return false }
        let probe = TabPress(pid: pid, window: window, tab: tab, at: now)
        return tabPresses.withLock { presses in
            presses.removeAll { probe.at - $0.at >= collapsedTabPressInterval }
            return !presses.contains { $0.pid == probe.pid && $0.tab == probe.tab && CFEqual($0.window, probe.window) }
        }
    }

    static func notePressedCollapsedTab(_ pid: pid_t, window: AXUIElement?, tab: String) {
        guard let window else { return }
        let record = TabPress(pid: pid, window: window, tab: tab, at: now)
        tabPresses.withLock { $0.append(record) }
    }

    /// A drop-down or box the user asked for (openMenu, focus) inside a collapsed group: the
    /// group stays open, owned here, until the user is done.
    private struct InUse: @unchecked Sendable {
        let pid: pid_t
        let group: OpenedGroup
        let target: AXUIElement
        let isMenu: Bool
    }

    private static let inUse = OSAllocatedUnfairLock<InUse?>(initialState: nil)

    static var hasGroupInUse: Bool { inUse.withLock { $0 != nil } }

    private static func noteInUse(_ held: InUse) {
        let old = inUse.withLock { slot -> InUse? in defer { slot = held }; return slot }
        if let old, !CFEqual(old.group.container, held.group.container) { closeGroup(old.group) }
    }

    /// Whether the user is done with the drop-down or box in use: the drop-down's menu is no
    /// longer on screen, the keyboard has left the box, or Office closed the group itself.
    static func inUseIsOver() -> Bool {
        guard let held = inUse.withLock({ $0 }) else { return true }
        if !groupIsShown(held.group) { return true }
        if held.isMenu {
            guard let menu = (readNow(held.target, "AXChildren").value as? [AXUIElement] ?? []).first(where: {
                readNow($0, "AXRole").value as? String == "AXMenu"
            }) else { return true }
            return !isOnScreen(menu, pid: held.pid)
        }
        var focused = element(readNow(application(held.pid), "AXFocusedUIElement").value)
        for _ in 0..<8 {
            guard let current = focused else { return true }
            if CFEqual(current, held.target) { return false }
            focused = element(readNow(current, "AXParent").value)
        }
        return true
    }

    /// Closes the group in use: the user is done with it, has started new letters, pressed
    /// Esc, or another action fired.
    static func releaseInUse() {
        if let held = inUse.withLock({ slot -> InUse? in defer { slot = nil }; return slot }) { closeGroup(held.group) }
    }

    private static let inUseWatch = OSAllocatedUnfairLock(initialState: 0)

    /// Starts watching the drop-down or box in use (after an action that left one) on
    /// `queue`, twice a second, until the user is done with it or it is released otherwise.
    static func watchInUse(on queue: DispatchQueue) {
        let generation = inUseWatch.withLock { value -> Int in value += 1; return value }
        @Sendable func check() {
            guard inUseWatch.withLock({ $0 == generation }), hasGroupInUse else { return }
            if inUseIsOver() { releaseInUse() } else { queue.asyncAfter(deadline: .now() + 0.5, execute: check) }
        }
        queue.asyncAfter(deadline: .now() + 0.5, execute: check)
    }

    /// A menu's own window is on screen where it (or its first item) says it is (Excel keeps
    /// answering for a closed menu, so Accessibility alone cannot tell).
    static func isOnScreen(_ menu: AXUIElement, pid: pid_t) -> Bool {
        var box = frame(readNow(menu, "AXFrame").value)
        if box.width < 2 || box.height < 2, let first = (readNow(menu, "AXChildren").value as? [AXUIElement])?.first {
            box = frame(readNow(first, "AXFrame").value)
        }
        guard box.width > 2, box.height > 2 else { return false }
        let middle = CGPoint(x: box.midX, y: box.midY)
        let shown = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[CFString: Any]] ?? []
        return shown.contains { window in
            guard window[kCGWindowOwnerPID] as? pid_t == pid, (window[kCGWindowLayer] as? Int ?? 0) > 0,
                  (window[kCGWindowAlpha] as? Double ?? 0) > 0,
                  let bounds = window[kCGWindowBounds] as? NSDictionary, let rect = CGRect(dictionaryRepresentation: bounds) else { return false }
            return rect.contains(middle)
        }
    }

    struct RibbonSnapshot {
        /// Screen coordinates with the origin at the top left, as Accessibility reports them.
        let window: CGRect
        let ribbon: CGRect
        let elements: [RibbonElement]
    }

    private static func frame(_ value: Any?) -> CGRect {
        var rect = CGRect.zero
        if let value, CFGetTypeID(value as CFTypeRef) == AXValueGetTypeID() {
            AXValueGetValue(value as! AXValue, .cgRect, &rect)
        }
        return rect
    }

    /// Reads the ribbon's tabs with their frames and, when `tab` is given, shows that tab
    /// (as typing its letter does on Windows) and reads its controls, for the KeyTip badges.
    /// Every call to Excel made here draws on the one time allowance; nil when the ribbon
    /// cannot be read within it. `stillWanted` is asked before every question to Excel and
    /// right before the tab is pressed: a reading nobody is waiting for any more stops at
    /// once and must not change what Excel shows. It has to answer without waiting on anything.
    static func ribbonSnapshot(
        _ pid: pid_t, showing tab: String?, within allowance: TimeInterval, stillWanted: () -> Bool = { true }
    ) -> RibbonSnapshot? {
        let deadline = Date().addingTimeInterval(allowance)
        func read(_ element: AXUIElement, _ names: [String]) -> [Any]? {
            // A question to Excel cannot be taken back once asked, so a reading that has
            // been superseded stops before its next one, and no single one may take long.
            guard stillWanted() else { return nil }
            let left = deadline.timeIntervalSinceNow
            guard left > 0.01 else { return nil }
            AXUIElementSetMessagingTimeout(element, Float(min(left, HintTiming.longestSingleRead)))
            var values: CFArray?
            guard AXUIElementCopyMultipleAttributeValues(element, names as CFArray, [], &values) == .success,
                  let values = values as? [Any], values.count == names.count else { return nil }
            return values
        }
        func elements(_ value: Any) -> [AXUIElement] { value as? [AXUIElement] ?? [] }
        let facts = ["AXRole", "AXTitle", "AXDescription", "AXFrame", "AXChildren", "AXValue", "AXHelp"]

        guard stillWanted() else { return nil }
        let app = AXUIElementCreateApplication(pid)
        guard let appFacts = read(app, ["AXFrontmost", "AXFocusedWindow"]), appFacts[0] as? Bool == true,
              let window = element(appFacts[1]), let windowFacts = read(window, ["AXSubrole", "AXFrame", "AXChildren"]),
              windowFacts[0] as? String == "AXStandardWindow" else { return nil }
        var found: (ribbon: AXUIElement, facts: [Any])?
        for child in elements(windowFacts[2]) {
            guard let childFacts = read(child, facts) else { return nil }
            if childFacts[0] as? String == "AXTabGroup" {
                found = (child, childFacts)
                break
            }
        }
        guard let (ribbon, ribbonFacts) = found else { return nil }

        var result: [RibbonElement] = []
        var areas: [AXUIElement] = []
        var wantedTabIsShowing = false
        var ribbonChildren: [(element: AXUIElement, facts: [Any])] = []
        for child in elements(ribbonFacts[4]) {
            guard let childFacts = read(child, facts) else { return nil }
            ribbonChildren.append((child, childFacts))
        }
        // Tabs-only high, tabs and no commands area, and still so 0.15 s later (never a moment
        // mid-swap): the ribbon is collapsed, and even the selected tab is pressed so that its
        // commands show, as on Windows.
        var collapsed = NarrowRibbon.ribbonLooksCollapsed(
            height: Double(frame(ribbonFacts[3]).height), childRoles: ribbonChildren.map { $0.facts[0] as? String ?? "" })
        if collapsed, tab != nil {
            Thread.sleep(forTimeInterval: 0.15)
            guard let again = read(ribbon, ["AXChildren", "AXFrame"]) else { return nil }
            var roles: [String] = []
            for child in elements(again[0]) {
                guard let role = read(child, ["AXRole"]) else { return nil }
                roles.append(role[0] as? String ?? "")
            }
            collapsed = NarrowRibbon.ribbonLooksCollapsed(height: Double(frame(again[1]).height), childRoles: roles)
        }
        // A collapsed ribbon may show the tab's commands somewhere this reading does not look
        // (a flyout window); pressing again for every key would toggle that flyout, so the
        // same tab is pressed at most once in 4 s per window, by any path (`mayPressCollapsedTab`),
        // and otherwise only the tabs are read.
        // Nor is it pressed while the tab's commands already show in a flyout window (the user
        // may have opened them): pressing would toggle them closed. Read within the allowance.
        func flyoutShows(_ tab: String) -> Bool {
            guard stillWanted() else { return false }
            let limit = ExcelAX.now + max(0, min(deadline.timeIntervalSinceNow, HintTiming.longestSingleRead))
            giveUpAt.withLock { $0 = limit }
            defer { giveUpAt.withLock { $0 = .infinity } }
            return !tabAreas(pid, ribbon: ribbon, tab: tab).isEmpty
        }
        if collapsed, let tab, !mayPressCollapsedTab(pid, window: window, tab: tab) || flyoutShows(tab) {
            return RibbonSnapshot(window: frame(windowFacts[1]), ribbon: frame(ribbonFacts[3]),
                                  elements: result + ribbonChildren.compactMap { child in
                                      guard child.facts[0] as? String == "AXRadioButton" else { return nil }
                                      return RibbonElement(title: child.facts[1] as? String ?? "", role: "AXRadioButton", frame: frame(child.facts[3]), isTab: true)
                                  })
        }
        for (child, childFacts) in ribbonChildren {
            let role = childFacts[0] as? String ?? "", title = childFacts[1] as? String ?? ""
            if role == "AXRadioButton" {
                result.append(RibbonElement(title: title, role: role, frame: frame(childFacts[3]), isTab: true))
                guard title == tab else { continue }
                if (childFacts[5] as? NSNumber)?.intValue == 1 && !collapsed {
                    wantedTabIsShowing = true
                } else {
                    guard let front = read(app, ["AXFrontmost"]), front[0] as? Bool == true else { return nil }
                    let left = deadline.timeIntervalSinceNow
                    guard left > 0.05 else { return nil }
                    AXUIElementSetMessagingTimeout(child, Float(min(HintTiming.longestSingleRead, left)))
                    // Asked last, with nothing that waits on Excel between the answer and the
                    // press: a reading superseded during the question above must not flip the ribbon.
                    guard stillWanted() else { return nil }
                    AXUIElementPerformAction(child, "AXPress" as CFString)
                    if collapsed {
                        notePressedCollapsedTab(pid, window: window, tab: title)
                    }
                }
            } else if role == "AXScrollArea", (childFacts[2] as? String ?? "").hasPrefix((tab ?? "") + " Tab") {
                areas.append(child)
            }
        }
        guard let tab else {
            return RibbonSnapshot(window: frame(windowFacts[1]), ribbon: frame(ribbonFacts[3]), elements: result)
        }

        // After a tab press the commands area is replaced; wait until it is the right one.
        while !wantedTabIsShowing {
            guard stillWanted(), deadline.timeIntervalSinceNow > 0.05 else { return nil }
            Thread.sleep(forTimeInterval: 0.04)
            guard let children = read(ribbon, ["AXChildren"]) else { return nil }
            areas = []
            for child in elements(children[0]) {
                guard let childFacts = read(child, ["AXRole", "AXDescription"]) else { return nil }
                if childFacts[0] as? String == "AXScrollArea", (childFacts[1] as? String ?? "").hasPrefix(tab + " Tab") { areas.append(child) }
            }
            wantedTabIsShowing = !areas.isEmpty
        }

        var level = areas
        for _ in 0..<3 {
            var next: [AXUIElement] = []
            for element in level {
                guard let elementFacts = read(element, facts) else { return nil }
                let role = elementFacts[0] as? String ?? ""
                if role == "AXGroup" || role == "AXScrollArea" {
                    next += elements(elementFacts[4])
                } else {
                    result.append(RibbonElement(
                        title: elementFacts[1] as? String ?? "", description: elementFacts[2] as? String ?? "",
                        help: elementFacts[6] as? String ?? "", role: role, frame: frame(elementFacts[3]), tab: tab,
                        hasValue: !(elementFacts[5] as? String ?? "").isEmpty))
                }
            }
            level = next
        }
        return RibbonSnapshot(window: frame(windowFacts[1]), ribbon: frame(ribbonFacts[3]), elements: result)
    }

    enum DialogSnapshot {
        case read(RibbonSnapshot)
        /// Read in full, and it is not the dialog the letters are for: another title, or no `marker`.
        case wrongDialog
        /// Not read in the time allowed, or not wanted any more.
        case unreadable
    }

    /// Reads the controls of the dialog titled `title` that has the focus, with their frames,
    /// for the KeyTip badges of the letters typed in it. Same rules as `ribbonSnapshot`: one
    /// time allowance for every question, each question asked only while still wanted,
    /// nothing pressed. Nil when that dialog is not the one in front or cannot be read in time.
    /// The result's `window` and `ribbon` are both the dialog's frame.
    static func dialogSnapshot(
        _ pid: pid_t, title: String, marker: String?, within allowance: TimeInterval, stillWanted: () -> Bool = { true }
    ) -> DialogSnapshot {
        let deadline = Date().addingTimeInterval(allowance)
        func read(_ element: AXUIElement, _ names: [String]) -> [Any]? {
            guard stillWanted() else { return nil }
            let left = deadline.timeIntervalSinceNow
            guard left > 0.01 else { return nil }
            AXUIElementSetMessagingTimeout(element, Float(min(left, HintTiming.longestSingleRead)))
            var values: CFArray?
            guard AXUIElementCopyMultipleAttributeValues(element, names as CFArray, [], &values) == .success,
                  let values = values as? [Any], values.count == names.count else { return nil }
            return values
        }
        func elements(_ value: Any) -> [AXUIElement] { value as? [AXUIElement] ?? [] }
        let facts = ["AXRole", "AXTitle", "AXFrame", "AXChildren"]

        guard let appFacts = read(AXUIElementCreateApplication(pid), ["AXFrontmost", "AXFocusedWindow"]), appFacts[0] as? Bool == true,
              let window = element(appFacts[1]), let windowFacts = read(window, ["AXSubrole", "AXTitle", "AXFrame", "AXChildren"]) else { return .unreadable }
        // The dialog: the focused window itself, or a sheet on a document window.
        var dialog: AXUIElement?
        if windowFacts[0] as? String != "AXStandardWindow" {
            dialog = window
        } else {
            for child in elements(windowFacts[3]) {
                guard let childFacts = read(child, ["AXRole"]) else { return .unreadable }
                if childFacts[0] as? String == "AXSheet" {
                    dialog = child
                    break
                }
            }
        }
        guard let dialog, let dialogFacts = read(dialog, ["AXTitle", "AXFrame"]) else { return .unreadable }
        guard dialogFacts[0] as? String == title else { return .wrongDialog }
        let dialogFrame = frame(dialogFacts[1])
        var result: [RibbonElement] = []
        // The same elements, in the same order and limits, as the press and the arming check.
        let complete = DialogSearch.walk(dialog) { item in
            guard let itemFacts = read(item, facts) else { return nil }
            let role = itemFacts[0] as? String ?? ""
            if pressableRoles.contains(role), let name = itemFacts[1] as? String, !name.isEmpty {
                result.append(RibbonElement(title: name, role: role, frame: frame(itemFacts[2]), tab: title, inDialog: true))
            }
            return elements(itemFacts[3])
        }
        guard complete else { return .unreadable }
        if let marker, !result.contains(where: { $0.title == marker }) { return .wrongDialog }
        return .read(RibbonSnapshot(window: dialogFrame, ribbon: dialogFrame, elements: result))
    }

    private static func undoItem(_ pid: pid_t) -> AXUIElement? {
        guard let bar = element(attribute(application(pid), "AXMenuBar")),
              let edit = children(bar).first(where: { string($0, "AXTitle") == "Edit" }),
              let menu = children(edit).first else { return nil }
        return children(menu).first
    }

    /// The title of the first item of the Edit menu: "Undo ..." names the last undoable action.
    static func undoMenuTitle(_ pid: pid_t) -> String? {
        undoItem(pid).flatMap { string($0, "AXTitle") }
    }

    /// Chooses Edit > Undo and returns the item's title ("Undo Bold"). Throws when Excel
    /// offers nothing to undo.
    static func pressUndo(_ pid: pid_t) throws -> String {
        // Excel updates the Edit menu a moment after a change; give it that moment.
        let deadline = now + 1
        while undoMenuTitle(pid)?.hasPrefix("Undo") != true, mayWait(until: deadline) { Thread.sleep(forTimeInterval: 0.1) }
        guard let item = undoItem(pid), let title = string(item, "AXTitle") else {
            throw AXFailure(message: "the Edit menu could not be read")
        }
        guard title.hasPrefix("Undo"), attribute(item, "AXEnabled") as? Bool == true else {
            throw AXFailure(message: "the Edit menu offers \"\(title)\"")
        }
        try perform("AXPress", on: item)
        return title
    }
}
