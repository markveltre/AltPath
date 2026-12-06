import Foundation
import os

/// One firing of a sequence that runs an action: what the key hold belongs to.
public struct HeldAction: Equatable, Sendable {
    public let token: Int
    /// The time of the key that completed the sequence, on the key events' clock.
    public let firedAt: TimeInterval

    public init(token: Int, firedAt: TimeInterval) {
        self.token = token
        self.firedAt = firedAt
    }
}

/// When a running action may still press something in Excel. All times are counted from
/// the firing key, not from when the action got its turn, so waiting behind something
/// else eats into the action's time instead of pushing it past the end of the key hold.
public enum ActionTiming {
    /// How long before the key hold ends an action must have sent its last press.
    public static let margin: TimeInterval = 0.3

    /// The last moment a press may be sent, and the moment every wait on Excel gives up.
    public static func pressDeadline(firedAt: TimeInterval, holdLimit: TimeInterval) -> TimeInterval {
        firedAt + holdLimit - margin
    }

    /// The last moment the app keeps trying to close a dialog a failed action may have left.
    public static func cleanupDeadline(firedAt: TimeInterval, cleanupLimit: TimeInterval) -> TimeInterval {
        firedAt + cleanupLimit - margin
    }

    /// Asked immediately before every press: the keys must still be held back for this very
    /// action (not ended by Esc, pause, an app switch or the time limit) and there must be time left.
    public static func mayPress(_ action: HeldAction, held: HeldAction?, now: TimeInterval, holdLimit: TimeInterval) -> Bool {
        held == action && now < pressDeadline(firedAt: action.firedAt, holdLimit: holdLimit)
    }

    /// How long one question to Excel may wait: never past `deadline`. Nil: no time left, do not ask.
    public static func callAllowance(now: TimeInterval, deadline: TimeInterval, atMost: TimeInterval) -> TimeInterval? {
        let left = min(atMost, deadline - now)
        return left >= 0.02 ? left : nil
    }
}

/// Time limits of the ribbon reading behind the KeyTip badges.
public enum HintTiming {
    /// The whole reading, tab switch included.
    public static let ribbonReadAllowance: TimeInterval = 0.7
    /// One question to Excel. A question cannot be taken back once asked, so this is the
    /// longest a reading nobody wants any more can keep an action waiting.
    public static let longestSingleRead: TimeInterval = 0.25
    /// Opening a collapsed group because its KeyTip was typed, and reading what it shows
    /// (as long as opening a drop-down for its items' badges may take).
    public static let groupOpenAllowance: TimeInterval = 1.0
}

/// Numbers requests so that work started for an older one can tell it has been superseded.
/// Safe to use from any thread.
public final class RequestTicket: Sendable {
    private let count = OSAllocatedUnfairLock(initialState: 0)

    public init() {}

    /// Makes every earlier number stale and returns the new one.
    @discardableResult
    public func advance() -> Int {
        count.withLock {
            $0 += 1
            return $0
        }
    }

    public func isCurrent(_ number: Int) -> Bool {
        count.withLock { $0 == number }
    }
}

/// What the app does with a sequence that has just fired.
public enum FireDecision: Equatable, Sendable {
    case run
    /// Disabled, or nothing to do in Excel.
    case nothingToRun
    case excelNotInFront
    /// The previous action is still working: a second one is never queued behind it,
    /// it would run late, on whatever is selected by then.
    case excelBusy

    public static func decide(runsAction: Bool, excelInFront: Bool, actionRunning: Bool) -> FireDecision {
        if !runsAction { return .nothingToRun }
        if !excelInFront { return .excelNotInFront }
        return actionRunning ? .excelBusy : .run
    }
}

/// How an action that did not simply work ended.
public enum ActionTrouble: Equatable, Sendable {
    /// Given up before anything was pressed.
    case notRun
    case failed
    /// Excel stopped answering after a press: a dialog or menu may be open.
    case unsure
}

public enum ActionNotice {
    /// The line shown over Excel when an action ends badly, or nil when nothing may be
    /// shown: not over another app, not while paused, not over the hints of an Alt mode
    /// started since.
    public static func text(
        for trouble: ActionTrouble, name: String, paused: Bool, inAltMode: Bool, sameExcelStillInFront: Bool
    ) -> String? {
        guard !paused, !inAltMode, sameExcelStillInFront else { return nil }
        return switch trouble {
        case .notRun: "Did not run: \(name)"
        case .failed: "Did not work: \(name)"
        case .unsure: "Check the window: a dialog or menu may be open (\(name))"
        }
    }

    public static func duration(for trouble: ActionTrouble) -> TimeInterval {
        trouble == .unsure ? 6 : 2
    }
}

public enum HintPlacement {
    /// The screen the hint panel is kept inside: the one holding most of Excel's window,
    /// not merely the first one the window touches.
    public static func screen(for window: CGRect, among screens: [CGRect]) -> CGRect? {
        func overlap(_ screen: CGRect) -> CGFloat {
            let common = screen.intersection(window)
            return common.isNull ? 0 : common.width * common.height
        }
        guard let best = screens.max(by: { overlap($0) < overlap($1) }), overlap(best) > 0 else { return nil }
        return best
    }
}
