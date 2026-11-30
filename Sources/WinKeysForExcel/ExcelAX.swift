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
    static func selectRibbonTab(_ pid: pid_t, tab: String, gate: ActionGate? = nil) throws -> AXUIElement {
        guard let window = focusedWindow(pid), string(window, "AXSubrole") == "AXStandardWindow" else {
            throw AXFailure(message: "No workbook window has the focus")
        }
        guard let ribbon = children(window).first(where: { string($0, "AXRole") == "AXTabGroup" }) else {
            throw AXFailure(message: "The ribbon could not be found in the workbook window")
        }
        let tabButton = try only(
            children(ribbon).filter { string($0, "AXRole") == "AXRadioButton" && string($0, "AXTitle") == tab }, "ribbon tab \"\(tab)\"")
        if (attribute(tabButton, "AXValue") as? NSNumber)?.intValue != 1 {
            if let gate {
                // Showing a tab changes nothing in the workbook: it does not count as the command's press.
                try gate.press("AXPress", on: tabButton, isTheCommand: false)
            } else {
                try perform("AXPress", on: tabButton)
            }
        }
        return ribbon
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

    /// Every control on the shown commands of `tab` that fits this name and these roles.
    private static func ribbonControls(_ ribbon: AXUIElement, tab: String, control: String, roles: Set<String>) -> [AXUIElement] {
        let name = RibbonControlName(control)
        // Only the commands of the wanted tab: the area is swapped a moment after the tab press.
        var level = children(ribbon).filter {
            string($0, "AXRole") == "AXScrollArea" && (string($0, "AXDescription") ?? "").hasPrefix(tab + " Tab")
        }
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

    private static func roles(for role: String?) -> Set<String> {
        role.map { [$0] } ?? pressableRoles.union(["AXMenuButton", "AXComboBox", "AXPopUpButton", "AXIncrementor", "AXTextField"])
    }

    /// The one control the name points at on `tab`, which is shown first. Nothing is pressed
    /// on it. Throws unless exactly one control fits.
    static func ribbonControl(_ pid: pid_t, tab: String, control: String, role: String?, gate: ActionGate? = nil) throws -> AXUIElement {
        let ribbon = try selectRibbonTab(pid, tab: tab, gate: gate)
        let deadline = now + 1.5
        var found: [AXUIElement] = []
        repeat {
            found = ribbonControls(ribbon, tab: tab, control: control, roles: roles(for: role))
            if found.isEmpty { Thread.sleep(forTimeInterval: 0.05) }
        } while found.isEmpty && mayWait(until: deadline)
        guard !found.isEmpty else {
            throw AXFailure(message: "The \(tab) tab shows no \"\(control)\" control (is the ribbon collapsed or the window narrow?)")
        }
        return try only(found, "\"\(control)\" on the \(tab) tab")
    }

    /// Opens a ribbon drop-down so its items can get KeyTip badges, as typing the
    /// drop-down's letters does on Windows. Returns the open menu and its items; nil when
    /// the control is not found exactly once or the drop-down does not show as a menu.
    static func openDropDown(_ pid: pid_t, tab: String, control: String, role: String?) -> (menu: AXUIElement, items: [RibbonElement])? {
        guard let target = try? ribbonControl(pid, tab: tab, control: control, role: role),
              attribute(target, "AXEnabled") as? Bool != false else { return nil }
        if menu(in: target).menu == nil { try? perform("AXShowMenu", on: target) }
        let deadline = now + 0.8
        var reading = menu(in: target)
        while reading.menu == nil, mayWait(until: deadline) {
            Thread.sleep(forTimeInterval: 0.03)
            reading = menu(in: target)
        }
        guard let open = reading.menu else { return nil }
        let items = children(open).compactMap { item -> RibbonElement? in
            guard let title = string(item, "AXTitle"), !title.isEmpty else { return nil }
            return RibbonElement(title: title, role: "AXMenuItem", frame: frame(attribute(item, "AXFrame")), tab: tab)
        }
        return (open, items)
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
        let target = try ribbonControl(pid, tab: tab, control: control, role: role, gate: gate)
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
        for child in elements(ribbonFacts[4]) {
            guard let childFacts = read(child, facts) else { return nil }
            let role = childFacts[0] as? String ?? "", title = childFacts[1] as? String ?? ""
            if role == "AXRadioButton" {
                result.append(RibbonElement(title: title, role: role, frame: frame(childFacts[3]), isTab: true))
                guard title == tab else { continue }
                if (childFacts[5] as? NSNumber)?.intValue == 1 {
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
                        help: elementFacts[6] as? String ?? "", role: role, frame: frame(elementFacts[3]), tab: tab))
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
