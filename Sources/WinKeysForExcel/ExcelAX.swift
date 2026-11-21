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

    /// A press that opens a modal dialog or a drop-down does not return until that closes,
    /// so a timeout here means "sent", not "failed".
    static func perform(_ action: String, on element: AXUIElement, waitingAtMost timeout: Float = 0.5) throws {
        AXUIElementSetMessagingTimeout(element, timeout)
        let error = AXUIElementPerformAction(element, action as CFString)
        guard error == .success || error == .cannotComplete else {
            throw AXFailure(message: "Excel refused the press (Accessibility error \(error.rawValue))")
        }
    }

    static func pressMenu(_ pid: pid_t, path: [String]) throws {
        guard var current = element(attribute(application(pid), "AXMenuBar")) else {
            throw AXFailure(message: "Excel's menu bar could not be read")
        }
        for title in path {
            // A menu bar item or submenu item holds its items inside one AXMenu child.
            let candidates = children(current).flatMap { string($0, "AXRole") == "AXMenu" ? children($0) : [$0] }
            guard let next = candidates.first(where: { string($0, "AXTitle") == title }) else {
                throw AXFailure(message: "Excel has no menu item \"\(title)\" under \(path.joined(separator: " > "))")
            }
            current = next
        }
        guard attribute(current, "AXEnabled") as? Bool == true else {
            throw AXFailure(message: "\(path.joined(separator: " > ")) is greyed out right now")
        }
        try perform("AXPress", on: current)
    }

    /// First element under `root` with this title and one of these roles, nearest first.
    static func find(title: String, roles: Set<String>, under root: AXUIElement, maxDepth: Int = 8) -> AXUIElement? {
        var level = [root]
        for _ in 0...maxDepth {
            var next: [AXUIElement] = []
            for element in level {
                if string(element, "AXTitle") == title, roles.contains(string(element, "AXRole") ?? "") { return element }
                // The worksheet grid has a cell per child; nothing to press is inside it.
                if string(element, "AXRole") != "AXLayoutArea" { next += children(element) }
            }
            guard !next.isEmpty, next.count < 3000 else { return nil }
            level = next
        }
        return nil
    }

    static let pressableRoles: Set<String> = ["AXButton", "AXRadioButton", "AXCheckBox"]

    /// Waits for a window other than the plain workbook window (a dialog or a sheet on it)
    /// to take focus and presses the named control in it.
    static func pressInDialog(_ pid: pid_t, title: String, timeout: TimeInterval = 2.5) throws {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if let dialog = openDialog(pid), let control = find(title: title, roles: pressableRoles, under: dialog) {
                try perform("AXPress", on: control)
                return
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

    /// Shows the named ribbon tab in the focused workbook window and returns the ribbon.
    @discardableResult
    static func selectRibbonTab(_ pid: pid_t, tab: String) throws -> AXUIElement {
        guard let window = focusedWindow(pid), string(window, "AXSubrole") == "AXStandardWindow" else {
            throw AXFailure(message: "No workbook window has the focus")
        }
        guard let ribbon = children(window).first(where: { string($0, "AXRole") == "AXTabGroup" }) else {
            throw AXFailure(message: "The ribbon could not be found in the workbook window")
        }
        guard let tabButton = children(ribbon).first(where: {
            string($0, "AXRole") == "AXRadioButton" && string($0, "AXTitle") == tab
        }) else {
            throw AXFailure(message: "The ribbon has no \"\(tab)\" tab")
        }
        if (attribute(tabButton, "AXValue") as? NSNumber)?.intValue != 1 {
            try perform("AXPress", on: tabButton)
        }
        return ribbon
    }

    static func pressRibbon(_ pid: pid_t, tab: String, control: String, use: RibbonUse) throws {
        let ribbon = try selectRibbonTab(pid, tab: tab)

        let roles = pressableRoles.union(["AXMenuButton"])
        let deadline = Date().addingTimeInterval(1.5)
        var target: AXUIElement?
        repeat {
            let commands = children(ribbon).filter { string($0, "AXRole") == "AXScrollArea" }
            target = commands.lazy.compactMap { find(title: control, roles: roles, under: $0, maxDepth: 3) }.first
            if target == nil { Thread.sleep(forTimeInterval: 0.05) }
        } while target == nil && Date() < deadline
        guard let target else {
            throw AXFailure(message: "The \(tab) tab shows no \"\(control)\" control (is the ribbon collapsed or the window narrow?)")
        }
        guard attribute(target, "AXEnabled") as? Bool != false else {
            throw AXFailure(message: "\"\(control)\" is greyed out right now")
        }
        switch use {
        case .press:
            try perform("AXPress", on: target)
        case .openMenu:
            try perform("AXShowMenu", on: target, waitingAtMost: 0.2)
        case .chooseItem(let title):
            try perform("AXShowMenu", on: target, waitingAtMost: 0.2)
            // The open drop-down appears as a menu inside its button.
            var menu: AXUIElement?
            let menuDeadline = Date().addingTimeInterval(1.5)
            repeat {
                menu = children(target).first { string($0, "AXRole") == "AXMenu" }
                if menu == nil { Thread.sleep(forTimeInterval: 0.03) }
            } while menu == nil && Date() < menuDeadline
            guard let menu else { throw AXFailure(message: "The \"\(control)\" drop-down did not open") }
            guard let item = children(menu).first(where: { string($0, "AXTitle") == title }),
                  attribute(item, "AXEnabled") as? Bool == true else {
                // Never leave a drop-down open behind a failed action.
                try? perform("AXCancel", on: menu)
                throw AXFailure(message: "\"\(title)\" is missing from the \"\(control)\" drop-down or greyed out right now")
            }
            try perform("AXPress", on: item)
        }
    }

    /// The title of the first item of the Edit menu: "Undo ..." names the last undoable action.
    static func undoMenuTitle(_ pid: pid_t) -> String? {
        guard let bar = element(attribute(application(pid), "AXMenuBar")),
              let edit = children(bar).first(where: { string($0, "AXTitle") == "Edit" }),
              let menu = children(edit).first, let first = children(menu).first else { return nil }
        return string(first, "AXTitle")
    }
}
