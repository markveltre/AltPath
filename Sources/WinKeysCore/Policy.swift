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

    public init() {}

    static let textEntryRoles: Set<String> = ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField"]

    public var allowsAltMode: Bool {
        // Unknown focus is not proof of the grid.
        guard !timedOut, !mouseButtonDown, !focusOwnedByAnotherApp else { return false }
        // Only an ordinary document window: dialogs, sheets, popovers and unknown windows are refused.
        guard windowRole == "AXWindow", windowSubrole == "AXStandardWindow" else { return false }
        if let focusedElementRole, Self.textEntryRoles.contains(focusedElementRole) { return false }
        return true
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
