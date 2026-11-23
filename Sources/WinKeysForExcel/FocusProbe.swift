import ApplicationServices
import Foundation
import WinKeysCore

/// Reads, through Accessibility, where keyboard focus is right now. It runs inside the
/// key-event callback, so all its calls share one short allowance (`ProbeBudget`); if that
/// runs out the context is marked `timedOut`, which refuses Alt mode.
enum FocusProbe {
    /// `documentRoles`: the roles of the app's document area (`OfficeApp.documentFocusRoles`),
    /// where no dialog can hold the focus. `markers`: for each listed dialog that has one, the
    /// title of the control it must show; looked for in that dialog within the same allowance.
    static func armingContext(excelPID: pid_t, documentRoles: Set<String>, markers: [String: String] = [:]) -> ArmingContext {
        let budget = ProbeBudget(start: ProcessInfo.processInfo.systemUptime)
        var context = ArmingContext()
        context.mouseButtonDown = [CGMouseButton.left, .right, .center].contains {
            CGEventSource.buttonState(.combinedSessionState, button: $0)
        }

        /// One Accessibility round trip, given whatever time is left. False when the call
        /// failed; the context is flagged only if the allowance is what ran out.
        func call(_ element: AXUIElement, _ body: () -> AXError) -> Bool {
            guard let remaining = budget.remaining(at: ProcessInfo.processInfo.systemUptime) else {
                context.timedOut = true
                return false
            }
            AXUIElementSetMessagingTimeout(element, Float(remaining))
            let error = body()
            if error != .success, budget.remaining(at: ProcessInfo.processInfo.systemUptime) == nil {
                context.timedOut = true
            }
            return error == .success
        }

        func read(_ element: AXUIElement, _ attributes: [String]) -> [Any]? {
            var values: CFArray?
            guard call(element, { AXUIElementCopyMultipleAttributeValues(element, attributes as CFArray, [], &values) }),
                  let values = values as? [Any], values.count == attributes.count else { return nil }
            // A missing attribute comes back as an error placeholder; the casts below turn it into nil.
            return values
        }

        // Who owns keyboard focus? Only a definite "someone else" counts: on this Mac the
        // system-wide query sometimes fails outright with nothing wrong, and it does not
        // support the multi-attribute call.
        let system = AXUIElementCreateSystemWide()
        var focusedApp: CFTypeRef?
        var focusedPID: pid_t = 0
        if call(system, { AXUIElementCopyAttributeValue(system, "AXFocusedApplication" as CFString, &focusedApp) }),
           let focusedApp = axElement(focusedApp), AXUIElementGetPid(focusedApp, &focusedPID) == .success {
            context.focusOwnedByAnotherApp = focusedPID != excelPID
        }
        guard !context.timedOut, !context.focusOwnedByAnotherApp else { return context }

        guard let focus = read(AXUIElementCreateApplication(excelPID), ["AXFocusedWindow", "AXFocusedUIElement"]),
              let window = axElement(focus[0]),
              let windowState = read(window, ["AXRole", "AXSubrole", "AXFocused", "AXTitle"]) else {
            return context
        }
        context.windowRole = windowState[0] as? String
        context.windowSubrole = windowState[1] as? String
        context.windowReportsFocused = windowState[2] as? Bool
        context.windowTitle = windowState[3] as? String

        // The focused element's role and, in the same question, its top-level element: a
        // sheet-style dialog keeps the document window as the focused window, but owns the
        // focused element. Asking costs nothing extra.
        var topLevel: AXUIElement?
        if let focused = axElement(focus[1]), let facts = read(focused, ["AXRole", "AXTopLevelUIElement"]) {
            context.focusedElementRole = facts[0] as? String
            topLevel = axElement(facts[1])
        }
        // One more question only when the top level is something other than the focused
        // window and the focus is not on the document itself or in a text box. Its failure
        // (or no time left for it) changes nothing: the decision is then the one made before
        // dialogs had letters. It never marks the check as timed out.
        // Its parent comes in the same question: only a sheet on the focused window is "the
        // dialog" for the code that presses and badges letters (`ExcelAX.dialog`).
        var dialog: (element: AXUIElement, title: String?)?
        if let topLevel, !CFEqual(topLevel, window),
           ArmingContext.asksTopLevel(focusedRole: context.focusedElementRole, documentRoles: documentRoles),
           let values = lenientRead(topLevel, ["AXRole", "AXSubrole", "AXTitle", "AXParent"]) {
            context.topLevelRole = values[0] as? String
            context.topLevelSubrole = values[1] as? String
            context.topLevelTitle = values[2] as? String
            if context.topLevelRole == "AXSheet", let parent = axElement(values[3]), CFEqual(parent, window) {
                context.topLevelOnFocusedWindow = true
                dialog = (topLevel, context.topLevelTitle)
            }
        }
        // The focused window is itself the dialog. Excel may hand back another element for
        // the same window as the top level: the same role, subrole and title count as the
        // same dialog. A top level not read (or not asked) leaves the window as the dialog.
        if dialog == nil, context.windowSubrole != "AXStandardWindow" {
            if context.topLevelIsTheFocusedWindow { dialog = (window, context.windowTitle) }
        }

        // A listed dialog with a marker: is that control in it? Looked for breadth-first,
        // within `ExcelAX.DialogSearch` and only in the time left. Not found in time:
        // `markerConfirmed` stays false, which refuses that dialog's letters (not Alt mode on
        // the grid: no dialog with a marker is in front then). Never marks the check timed out.
        if let dialog, let title = dialog.title, let marker = markers[title] {
            context.markerConfirmed = contains(marker, under: dialog.element)
        }
        return context

        /// One question that never flags the check as timed out: what it decides is only ever
        /// whether a dialog gets its letters, and a failure there refuses them.
        func lenientRead(_ element: AXUIElement, _ names: [String]) -> [Any]? {
            guard let remaining = budget.remaining(at: ProcessInfo.processInfo.systemUptime) else { return nil }
            AXUIElementSetMessagingTimeout(element, Float(remaining))
            var values: CFArray?
            guard AXUIElementCopyMultipleAttributeValues(element, names as CFArray, [], &values) == .success,
                  let values = values as? [Any], values.count == names.count else { return nil }
            return values
        }

        /// Within the same limits as the badge read and the press (`ExcelAX.DialogSearch`).
        func contains(_ marker: String, under root: AXUIElement) -> Bool {
            var found = false
            _ = ExcelAX.DialogSearch.walk(root) { element in
                guard !found, let values = lenientRead(element, ["AXRole", "AXTitle", "AXChildren"]) else { return nil }
                if let role = values[0] as? String, ExcelAX.pressableRoles.contains(role), values[1] as? String == marker {
                    found = true
                    return nil
                }
                return values[2] as? [AXUIElement] ?? []
            }
            return found
        }
    }

    private static func axElement(_ value: Any?) -> AXUIElement? {
        guard let value, CFGetTypeID(value as CFTypeRef) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }
}
