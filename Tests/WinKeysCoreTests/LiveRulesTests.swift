import Foundation
import Testing
@testable import WinKeysCore

@Suite struct ActionTimeBudget {
    private let engine = AltModeEngine(table: .empty)

    @Test func anActionsLastPressComesBeforeTheKeyHoldEndsWhenCountedFromTheFiringKey() {
        for firedAt in [0.0, 12.5, 86_400.25] {
            let deadline = ActionTiming.pressDeadline(firedAt: firedAt, holdLimit: engine.actionHoldLimit)
            #expect(deadline < firedAt + engine.actionHoldLimit)
            #expect(deadline > firedAt + 1, "an ordinary action needs about a second")
            #expect(ActionTiming.cleanupDeadline(firedAt: firedAt, cleanupLimit: engine.actionCleanupLimit) < firedAt + engine.actionCleanupLimit)
        }
    }

    /// Waiting behind a ribbon reading comes out of the action's time, not on top of it:
    /// however late the action gets its turn, no wait on Excel may pass the deadline.
    @Test func noWaitOnExcelRunsPastTheDeadlineHoweverLateTheActionStarts() {
        let deadline = ActionTiming.pressDeadline(firedAt: 10, holdLimit: engine.actionHoldLimit)
        for start in stride(from: 10.0, through: 13.0, by: 0.05) {
            if let allowance = ActionTiming.callAllowance(now: start, deadline: deadline, atMost: 1.5) {
                #expect(start + allowance <= deadline)
                #expect(allowance <= 1.5)
            } else {
                #expect(start > deadline - 0.03)
            }
        }
        #expect(ActionTiming.callAllowance(now: 10, deadline: deadline, atMost: 1.5) == 1.5)
        #expect(ActionTiming.callAllowance(now: deadline, deadline: deadline, atMost: 1.5) == nil)
        #expect(ActionTiming.callAllowance(now: 0, deadline: .infinity, atMost: 1.5) == 1.5)
    }

    @Test func aRibbonReadingNobodyWantsCanDelayAnActionByOneQuestionAtMost() {
        #expect(HintTiming.longestSingleRead < HintTiming.ribbonReadAllowance)
        // Even then the action still has most of its time.
        let left = engine.actionHoldLimit - ActionTiming.margin - HintTiming.longestSingleRead
        #expect(left > 1)
    }

    @Test func aPressNeedsTheHoldToBelongToThisVeryAction() {
        let action = HeldAction(token: 3, firedAt: 10)
        #expect(ActionTiming.mayPress(action, held: action, now: 10.5, holdLimit: 2))
        #expect(!ActionTiming.mayPress(action, held: nil, now: 10.5, holdLimit: 2))
        #expect(!ActionTiming.mayPress(action, held: HeldAction(token: 4, firedAt: 10.2), now: 10.5, holdLimit: 2))
        #expect(!ActionTiming.mayPress(action, held: action, now: 11.7, holdLimit: 2))
        #expect(ActionTiming.mayPress(action, held: action, now: 11.69, holdLimit: 2))
    }
}

@Suite struct LiveDecisions {
    @Test func aTicketMakesEveryEarlierRequestStale() {
        let ticket = RequestTicket()
        let first = ticket.advance()
        #expect(ticket.isCurrent(first))
        let second = ticket.advance()
        #expect(!ticket.isCurrent(first))
        #expect(ticket.isCurrent(second))
    }

    @Test func aSecondActionIsNeverQueuedBehindARunningOne() {
        #expect(FireDecision.decide(runsAction: true, excelInFront: true, actionRunning: false) == .run)
        #expect(FireDecision.decide(runsAction: true, excelInFront: true, actionRunning: true) == .excelBusy)
        #expect(FireDecision.decide(runsAction: true, excelInFront: false, actionRunning: false) == .excelNotInFront)
        #expect(FireDecision.decide(runsAction: false, excelInFront: true, actionRunning: false) == .nothingToRun)
    }

    @Test func aLateFailureMessageIsNotShownWhilePausedOverAnotherAppOrOverNewHints() {
        func text(_ trouble: ActionTrouble = .failed, paused: Bool = false, inAltMode: Bool = false, front: Bool = true) -> String? {
            ActionNotice.text(for: trouble, name: "Bold", paused: paused, inAltMode: inAltMode, sameExcelStillInFront: front)
        }
        #expect(text() == "Did not work: Bold")
        #expect(text(.notRun) == "Did not run: Bold")
        #expect(text(.unsure)?.contains("may be open") == true)
        #expect(text(paused: true) == nil)
        #expect(text(.unsure, paused: true) == nil)
        #expect(text(inAltMode: true) == nil)
        #expect(text(front: false) == nil)
        #expect(ActionNotice.duration(for: .unsure) > ActionNotice.duration(for: .failed))
    }

    @Test func theHintPanelStaysOnTheScreenHoldingMostOfExcelsWindow() {
        let primary = CGRect(x: 0, y: 0, width: 1710, height: 1107), second = CGRect(x: 1710, y: 0, width: 1920, height: 1080)
        // A window on the second display that pokes a few points onto the primary.
        #expect(HintPlacement.screen(for: CGRect(x: 1700, y: 100, width: 1200, height: 800), among: [primary, second]) == second)
        #expect(HintPlacement.screen(for: CGRect(x: 100, y: 100, width: 1200, height: 800), among: [primary, second]) == primary)
        #expect(HintPlacement.screen(for: CGRect(x: 9000, y: 0, width: 100, height: 100), among: [primary, second]) == nil)
    }
}
