import ApplicationServices
import Foundation
import WinKeysCore

/// Reads, through Accessibility, where keyboard focus is right now. It runs inside the
/// key-event callback, so all its calls share one short allowance (`ProbeBudget`); if that
/// runs out the context is marked `timedOut`, which refuses Alt mode.
enum FocusProbe {
    static func armingContext(excelPID: pid_t) -> ArmingContext {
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
              let windowState = read(window, ["AXRole", "AXSubrole", "AXFocused"]) else {
            return context
        }
        context.windowRole = windowState[0] as? String
        context.windowSubrole = windowState[1] as? String
        context.windowReportsFocused = windowState[2] as? Bool

        if let focused = axElement(focus[1]) {
            context.focusedElementRole = read(focused, ["AXRole"])?[0] as? String
        }
        return context
    }

    private static func axElement(_ value: Any?) -> AXUIElement? {
        guard let value, CFGetTypeID(value as CFTypeRef) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }
}
