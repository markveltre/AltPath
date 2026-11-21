import ApplicationServices
import Foundation
import WinKeysCore

struct AXFailure: Error {
    let message: String
}

/// Presses things in Excel through Accessibility. Every function blocks while Excel
/// answers, so none of this may run on the main thread of the live app.
enum ExcelAX {
    /// Longest a single Accessibility call may wait on Excel.
    private static let callTimeout: Float = 1.5

    static func application(_ pid: pid_t) -> AXUIElement {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, callTimeout)
        return app
    }

    static func attribute(_ element: AXUIElement, _ name: String) -> Any? {
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success ? value : nil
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
            AXUIElementSetMessagingTimeout(app, 0.25)
            let deadline = Date().addingTimeInterval(3)
            while attribute(app, "AXFrontmost") == nil, Date() < deadline { Thread.sleep(forTimeInterval: 0.02) }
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

    static func pressMenu(_ pid: pid_t, path: [String]) throws {
        let item = try menuItem(pid, path: path)
        guard attribute(item, "AXEnabled") as? Bool == true else {
            throw AXFailure(message: "\(path.joined(separator: " > ")) is greyed out right now")
        }
        try perform("AXPress", on: item)
    }

    static let pressableRoles: Set<String> = ["AXButton", "AXRadioButton", "AXCheckBox"]

    /// Waits for a window other than the plain workbook window (a dialog or a sheet on it)
    /// to take focus and presses the named control in it.
    static func pressInDialog(_ pid: pid_t, title: String, timeout: TimeInterval = 2) throws {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if let dialog = openDialog(pid) {
                let found = matches(title: title, roles: pressableRoles, under: dialog)
                if !found.isEmpty {
                    try perform("AXPress", on: only(found, "\"\(title)\" in the dialog"))
                    return
                }
            }
            Thread.sleep(forTimeInterval: 0.05)
        } while Date() < deadline
        throw AXFailure(message: "No dialog with \"\(title)\" appeared")
    }

    /// The dialog or sheet that has keyboard focus in Excel, if any.
    static func openDialog(_ pid: pid_t) -> AXUIElement? {
        guard let window = focusedWindow(pid) else { return nil }
        if string(window, "AXSubrole") != "AXStandardWindow" { return window }
        return children(window).first { string($0, "AXRole") == "AXSheet" }
    }

    /// Closes the dialog that has the focus by its Cancel button (or its close button, or
    /// the cancel action), and says whether no dialog is open afterwards.
    static func dismissDialog(_ pid: pid_t) -> Bool {
        for _ in 0..<3 {
            guard let dialog = openDialog(pid) else { return true }
            if let cancel = find(title: "Cancel", roles: ["AXButton"], under: dialog) {
                try? perform("AXPress", on: cancel)
            } else if let close = element(attribute(dialog, "AXCloseButton")) {
                try? perform("AXPress", on: close)
            } else {
                try? perform("AXCancel", on: dialog)
            }
            let deadline = Date().addingTimeInterval(1)
            while openDialog(pid) != nil, Date() < deadline { Thread.sleep(forTimeInterval: 0.05) }
        }
        return openDialog(pid) == nil
    }

    /// Shows the named ribbon tab in the focused workbook window and returns the ribbon.
    @discardableResult
    static func selectRibbonTab(_ pid: pid_t, tab: String) throws -> AXUIElement {
        guard let window = focusedWindow(pid), string(window, "AXSubrole") == "AXStandardWindow" else {
            throw AXFailure(message: "No workbook window has the focus")
        }
        guard let ribbon = children(window).first(where: { string($0, "AXRole") == "AXTabGroup" }) else {
            throw AXFailure(message: "The ribbon could not be found in the workbook window")
        }
        let tabButton = try only(
            children(ribbon).filter { string($0, "AXRole") == "AXRadioButton" && string($0, "AXTitle") == tab }, "ribbon tab \"\(tab)\"")
        if (attribute(tabButton, "AXValue") as? NSNumber)?.intValue != 1 {
            try perform("AXPress", on: tabButton)
        }
        return ribbon
    }

    static func pressRibbon(_ pid: pid_t, tab: String, control: String, role: String?, use: RibbonUse) throws {
        let ribbon = try selectRibbonTab(pid, tab: tab)

        let roles: Set<String> = role.map { [$0] } ?? pressableRoles.union(["AXMenuButton"])
        let deadline = Date().addingTimeInterval(1.5)
        var found: [AXUIElement] = []
        repeat {
            // Only the commands of the wanted tab: the area is swapped a moment after the tab press.
            let commands = children(ribbon).filter {
                string($0, "AXRole") == "AXScrollArea" && (string($0, "AXDescription") ?? "").hasPrefix(tab + " Tab")
            }
            found = commands.flatMap { matches(title: control, roles: roles, under: $0, maxDepth: 3) }
            if found.isEmpty { Thread.sleep(forTimeInterval: 0.05) }
        } while found.isEmpty && Date() < deadline
        guard !found.isEmpty else {
            throw AXFailure(message: "The \(tab) tab shows no \"\(control)\" control (is the ribbon collapsed or the window narrow?)")
        }
        let target = try only(found, "\"\(control)\" on the \(tab) tab")
        guard attribute(target, "AXEnabled") as? Bool != false else {
            throw AXFailure(message: "\"\(control)\" is greyed out right now")
        }
        switch use {
        case .press:
            try perform("AXPress", on: target)
        case .openMenu:
            try perform("AXShowMenu", on: target)
        case .chooseItem(let title):
            try perform("AXShowMenu", on: target)
            // The open drop-down appears as a menu inside its button.
            var menu: AXUIElement?
            let menuDeadline = Date().addingTimeInterval(1.5)
            repeat {
                menu = children(target).first { string($0, "AXRole") == "AXMenu" }
                if menu == nil { Thread.sleep(forTimeInterval: 0.03) }
            } while menu == nil && Date() < menuDeadline
            guard let menu else { throw AXFailure(message: "The \"\(control)\" drop-down did not open") }
            do {
                let item = try only(children(menu).filter { string($0, "AXTitle") == title }, "\"\(title)\" in the \"\(control)\" drop-down")
                guard attribute(item, "AXEnabled") as? Bool == true else {
                    throw AXFailure(message: "\"\(title)\" in the \"\(control)\" drop-down is greyed out right now")
                }
                try perform("AXPress", on: item)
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
    /// cannot be read within it. `stillWanted` is asked right before the tab is pressed:
    /// a reading nobody is waiting for any more must not change what Excel shows.
    static func ribbonSnapshot(
        _ pid: pid_t, showing tab: String?, within allowance: TimeInterval, stillWanted: () -> Bool = { true }
    ) -> RibbonSnapshot? {
        let deadline = Date().addingTimeInterval(allowance)
        func read(_ element: AXUIElement, _ names: [String]) -> [Any]? {
            let left = deadline.timeIntervalSinceNow
            guard left > 0.01 else { return nil }
            AXUIElementSetMessagingTimeout(element, Float(left))
            var values: CFArray?
            guard AXUIElementCopyMultipleAttributeValues(element, names as CFArray, [], &values) == .success,
                  let values = values as? [Any], values.count == names.count else { return nil }
            return values
        }
        func elements(_ value: Any) -> [AXUIElement] { value as? [AXUIElement] ?? [] }
        let facts = ["AXRole", "AXTitle", "AXDescription", "AXFrame", "AXChildren", "AXValue"]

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
                    guard stillWanted(), let now = read(app, ["AXFrontmost"]), now[0] as? Bool == true else { return nil }
                    let left = deadline.timeIntervalSinceNow
                    guard left > 0.05 else { return nil }
                    AXUIElementSetMessagingTimeout(child, Float(min(0.3, left)))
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
            guard deadline.timeIntervalSinceNow > 0.05 else { return nil }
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
                        role: role, frame: frame(elementFacts[3]), tab: tab))
                }
            }
            level = next
        }
        return RibbonSnapshot(window: frame(windowFacts[1]), ribbon: frame(ribbonFacts[3]), elements: result)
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
        let deadline = Date().addingTimeInterval(1)
        while undoMenuTitle(pid)?.hasPrefix("Undo") != true, Date() < deadline { Thread.sleep(forTimeInterval: 0.1) }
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
