import Foundation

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
    public var mouseButtonDown = false
    /// The focus check ran out of time before it had the full picture.
    public var timedOut = false
    /// macOS named a different app as the owner of keyboard focus although Excel is
    /// frontmost (e.g. Spotlight). Stays false when macOS could not answer.
    public var focusOwnedByAnotherApp = false
    public var windowRole: String?
    public var windowSubrole: String?
    /// The window's own "focused" flag. Logged only, not part of the decision: it reads
    /// false for some apps' genuinely focused windows, and Excel's value is not yet known.
    public var windowReportsFocused: Bool?
    public var focusedElementRole: String?
    /// The focused window's title (a dialog's, such as "Paste Special").
    public var windowTitle: String?
    /// What the focused element's top-level element is (its "AXTopLevelUIElement"): on a
    /// document window, an AXSheet here is a sheet-style dialog holding the keyboard. All nil
    /// when it was not asked (grid, document area, text box, no focused element) or did not answer.
    public var topLevelRole: String?
    public var topLevelSubrole: String?
    public var topLevelTitle: String?
    /// A top-level sheet whose parent is the focused window: the one place, besides a focused
    /// dialog window, where the code that presses and badges a dialog's letters looks for it
    /// (`ExcelAX.dialog`). A sheet anywhere else is never given letters.
    public var topLevelOnFocusedWindow = false
    /// The listed dialog's marker control (its table's `marker`) was found in that dialog
    /// within the focus check's allowance. Only looked for when the dialog has a marker.
    public var markerConfirmed = false

    public init() {}

    /// The top level is the focused window: not read (the same element, or not asked), or
    /// read back with the window's own role, subrole and title (Excel may hand back another
    /// element for the same window).
    public var topLevelIsTheFocusedWindow: Bool {
        topLevelRole == nil
            || (topLevelRole == windowRole && topLevelSubrole == windowSubrole && topLevelTitle == windowTitle)
    }

    public static let textEntryRoles: Set<String> = ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField"]
    /// The subroles of a separate window that is a real dialog. Any other non-standard top
    /// level (a floating panel, a palette, something unknown) is not.
    public static let dialogSubroles: Set<String> = ["AXDialog", "AXSystemDialog"]

    /// Whether the focused element's top-level element is worth one more question: always,
    /// except on the document's own area (`documentRoles`: the grid, a document's text or
    /// slide area), in a text box (refused anyway) or with no focused element known.
    public static func asksTopLevel(focusedRole: String?, documentRoles: Set<String>) -> Bool {
        guard let focusedRole else { return false }
        return !documentRoles.contains(focusedRole) && !textEntryRoles.contains(focusedRole)
    }

    /// Where Alt mode may start, and with whose letters.
    public enum Decision: Equatable, Sendable {
        case refuse
        /// The worksheet grid: the app's own letters.
        case document
        /// A dialog listed in the sequence file, by its exact title: that dialog's letters.
        case dialog(String)
    }

    /// `listedDialogs`: the titles of the dialogs that have letters of their own;
    /// `needingMarker`: those of them whose letters need their marker control confirmed.
    /// A pure function of what the focus check read, so every case can be unit-tested.
    ///
    /// - The focused window is a dialog (not an ordinary document window): that dialog's
    ///   letters if its title is listed (and its marker confirmed), otherwise refused, as
    ///   every dialog always was.
    /// - The focused window is a document window, but the focused element belongs to a sheet
    ///   (role AXSheet) or to a window whose subrole is AXDialog or AXSystemDialog: a real
    ///   dialog is up. Letters only for a listed sheet on the focused window itself (where
    ///   the press and the badges find it), with its marker confirmed; otherwise refused.
    /// - Any other top level (the document window itself, a floating panel, a palette,
    ///   something unknown) or no answer to the top-level read: the document, as before.
    /// - Text boxes anywhere, unknown focus, a held mouse button or focus in another app: refused.
    public func decision(listedDialogs: Set<String>, needingMarker: Set<String> = []) -> Decision {
        // Unknown focus is not proof of the grid.
        guard !timedOut, !mouseButtonDown, !focusOwnedByAnotherApp else { return .refuse }
        if let focusedElementRole, Self.textEntryRoles.contains(focusedElementRole) { return .refuse }
        func letters(of title: String?) -> Decision {
            guard let title, listedDialogs.contains(title) else { return .refuse }
            if needingMarker.contains(title), !markerConfirmed { return .refuse }
            return .dialog(title)
        }
        if windowRole == "AXWindow", windowSubrole == "AXStandardWindow" {
            if topLevelRole == "AXSheet" { return topLevelOnFocusedWindow ? letters(of: topLevelTitle) : .refuse }
            if topLevelRole == "AXWindow", let topLevelSubrole, Self.dialogSubroles.contains(topLevelSubrole) { return .refuse }
            return .document
        }
        // A dialog window (any window that is not an ordinary document window), by exact title.
        guard windowRole == "AXWindow" || windowRole == "AXSheet" else { return .refuse }
        return letters(of: windowTitle)
    }
}

/// One wall-clock allowance shared by all the Accessibility calls of a single focus check.
public struct ProbeBudget: Sendable {
    public let deadline: TimeInterval

    public init(start: TimeInterval, total: TimeInterval = 0.2) {
        deadline = start + total
    }

    /// Time left for the next call, or nil once the allowance is spent.
    public func remaining(at now: TimeInterval) -> TimeInterval? {
        let left = deadline - now
        return left > 0.005 ? left : nil
    }
}

public enum EventClock {
    /// Event timestamps are expected to be nanoseconds on the uptime clock. If one does not
    /// land close to "now" (e.g. it is in mach ticks instead), it cannot be used to time an
    /// Option tap; `trusted` is false and the caller's own uptime is returned instead.
    public static func eventTime(timestamp: UInt64, uptime: TimeInterval) -> (time: TimeInterval, trusted: Bool) {
        let seconds = TimeInterval(timestamp) / 1_000_000_000
        let age = uptime - seconds
        return age > -0.25 && age < 2 ? (seconds, true) : (uptime, false)
    }
}
