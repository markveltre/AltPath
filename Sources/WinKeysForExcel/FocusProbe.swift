import ApplicationServices
import WinKeysCore

/// Reads, through Accessibility, where keyboard focus is right now. Each call to Excel is
/// capped so a busy Excel cannot hold up the keyboard; anything unreadable comes back nil
/// and `ArmingContext.allowsAltMode` treats a missing window as "do not arm".
enum FocusProbe {
    private static let timeout: Float = 0.15

    static func armingContext(excelPID: pid_t) -> ArmingContext {
        var context = ArmingContext(
            mouseButtonDown: [CGMouseButton.left, .right, .center].contains {
                CGEventSource.buttonState(.combinedSessionState, button: $0)
            },
            excelHasKeyboardFocus: false, windowRole: nil, windowSubrole: nil, focusedElementRole: nil
        )

        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, timeout)
        var focusedPID: pid_t = 0
        guard let focusedApp = element(system, "AXFocusedApplication"),
              AXUIElementGetPid(focusedApp, &focusedPID) == .success, focusedPID == excelPID else {
            return context
        }
        context.excelHasKeyboardFocus = true

        let excel = AXUIElementCreateApplication(excelPID)
        AXUIElementSetMessagingTimeout(excel, timeout)
        guard let window = element(excel, "AXFocusedWindow") else { return context }
        context.windowRole = string(window, "AXRole")
        context.windowSubrole = string(window, "AXSubrole")
        if let focused = element(excel, "AXFocusedUIElement") {
            context.focusedElementRole = string(focused, "AXRole")
        }
        return context
    }

    private static func value(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value
    }

    private static func element(_ parent: AXUIElement, _ attribute: String) -> AXUIElement? {
        guard let value = value(parent, attribute), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    private static func string(_ element: AXUIElement, _ attribute: String) -> String? {
        value(element, attribute) as? String
    }
}
