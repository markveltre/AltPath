/// What the menu bar shows.
public enum AppStatus: Equatable, Sendable {
    case active, paused, waitingForPermission, sequenceFileProblem

    public init(hasPermission: Bool, hasSequences: Bool, paused: Bool) {
        self = !hasPermission ? .waitingForPermission
            : !hasSequences ? .sequenceFileProblem
            : paused ? .paused
            : .active
    }
}

/// A snapshot of where keyboard focus is, taken when a lone Option tap completes.
/// Alt mode may only start when the keys would otherwise land on the worksheet grid.
public struct ArmingContext: Equatable, Sendable {
    public var mouseButtonDown: Bool
    /// False when something else owns the keyboard although Excel is frontmost (e.g. Spotlight).
    public var excelHasKeyboardFocus: Bool
    public var windowRole: String?
    public var windowSubrole: String?
    public var focusedElementRole: String?

    public init(
        mouseButtonDown: Bool, excelHasKeyboardFocus: Bool,
        windowRole: String?, windowSubrole: String?, focusedElementRole: String?
    ) {
        self.mouseButtonDown = mouseButtonDown
        self.excelHasKeyboardFocus = excelHasKeyboardFocus
        self.windowRole = windowRole
        self.windowSubrole = windowSubrole
        self.focusedElementRole = focusedElementRole
    }

    static let textEntryRoles: Set<String> = ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField"]

    public var allowsAltMode: Bool {
        guard !mouseButtonDown, excelHasKeyboardFocus else { return false }
        // Only an ordinary document window: dialogs, sheets, popovers and unknown windows are refused.
        guard windowRole == "AXWindow", windowSubrole == "AXStandardWindow" else { return false }
        if let focusedElementRole, Self.textEntryRoles.contains(focusedElementRole) { return false }
        return true
    }
}
