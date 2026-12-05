import ApplicationServices
import Foundation
import os
import WinKeysCore

enum ActionOutcome: Equatable, Sendable {
    case done
    /// Given up before the command was pressed: nothing happened in Excel.
    case notRun(String)
    case failed(String)
    /// Excel stopped answering after a press: a dialog or menu may be open.
    case unsure(String)

    var problem: String? {
        switch self {
        case .done: nil
        case .notRun(let why), .failed(let why), .unsure(let why): why
        }
    }
}

/// Asked before every press an action makes. In the live app it says no once the key
/// hold for this action is over; its time limits count from the firing key.
final class ActionGate {
    /// No press is sent, and no wait on Excel goes on, after this (uptime clock).
    let deadline: TimeInterval
    /// How long closing a dialog left by a failed action may go on.
    let cleanupDeadline: TimeInterval
    private let stillWanted: () -> Bool
    private let cleanupBegins: () -> Void
    private(set) var pressedTheCommand = false
    private var cleaningUp = false

    init(deadline: TimeInterval, cleanupDeadline: TimeInterval, stillWanted: @escaping () -> Bool, cleanupBegins: @escaping () -> Void) {
        self.deadline = deadline
        self.cleanupDeadline = cleanupDeadline
        self.stillWanted = stillWanted
        self.cleanupBegins = cleanupBegins
    }

    /// The self-test's gate: the same time limits as a key press gets, counted from now.
    static func timedLikeTheKeyboard() -> ActionGate {
        let engine = AltModeEngine(table: .empty), now = ExcelAX.now
        return ActionGate(
            deadline: ActionTiming.pressDeadline(firedAt: now, holdLimit: engine.actionHoldLimit),
            cleanupDeadline: ActionTiming.cleanupDeadline(firedAt: now, cleanupLimit: engine.actionCleanupLimit),
            stillWanted: { true }, cleanupBegins: {})
    }

    /// Never once cleanup has begun: from then on the action only closes what it opened.
    var mayPress: Bool { !cleaningUp && stillWanted() && ExcelAX.now < deadline }

    func press(_ action: String, on element: AXUIElement, isTheCommand: Bool = true) throws {
        // Nothing that waits on Excel may come between this question and the press.
        guard mayPress else {
            throw AXFailure(message: "Excel was not ready in time (or the wait was ended), so nothing more was pressed")
        }
        if isTheCommand { pressedTheCommand = true }
        try ExcelAX.perform(action, on: element)
    }

    func markCommandSent() {
        pressedTheCommand = true
    }

    /// From here on the action only tries to close what it opened; the keys stay held meanwhile.
    func beginCleanup() {
        guard !cleaningUp else { return }
        cleaningUp = true
        cleanupBegins()
        let limit = cleanupDeadline
        ExcelAX.giveUpAt.withLock { $0 = limit }
    }
}

/// Runs one sequence's action against Excel. The live app and the self-test both go
/// through `perform`, so what the self-test passes is what the keyboard runs.
/// Everything here blocks; the live app calls it off the main thread.
enum ActionRunner {
    /// Part of every self-test fingerprint. Bump it whenever this file or ExcelAX.swift
    /// changes how an action is run: every earlier pass then stops counting until the
    /// self-test has been run again.
    static let version = "2"
    /// Ribbon routes are on their own version: "3" reuses a drop-down already open (its
    /// letters opened it for the badges), finds controls by description or help text too,
    /// and can put the keyboard in a box.
    static let ribbonVersion = "4"
    /// Letters typed inside an open dialog (`ActionRoute.dialog`) are on their own version
    /// too: "1" presses the one control of that title in the focused dialog of that title.
    static let dialogVersion = "1"

    /// How the self-test last made sure a dialog belonged to its scratch workbook, for its report.
    static let lastScratchCheck = OSAllocatedUnfairLock(initialState: "")

    static func version(for sequence: KeySequence) -> String {
        switch sequence.action.route {
        case .ribbon?: ribbonVersion
        case .dialog?: dialogVersion
        default: version
        }
    }

    /// `requireWorkbook` is only set by the self-test: nothing is done unless the workbook
    /// in front has exactly this name. `windowsBefore` (self-test only): the app's windows
    /// recorded before the test's own press, by which a dialog window is known to be its own.
    static func perform(_ route: ActionRoute, excelPID: pid_t, gate: ActionGate, requireWorkbook: String? = nil, windowsBefore: [AXUIElement]? = nil) -> ActionOutcome {
        let limit = gate.deadline
        ExcelAX.giveUpAt.withLock { $0 = limit }
        defer { ExcelAX.giveUpAt.withLock { $0 = .infinity } }
        // A collapsed group the badges opened and handed to this action: if the action did not
        // take it over (it stopped early, or is another route), it is closed on every way out.
        defer { ExcelAX.closeParkedGroup() }
        guard ExcelAX.isFrontmost(excelPID) else { return .notRun("Excel is not the front app") }

        switch route {
        case .log, .unavailable:
            return .done

        case .builtIn(let builtIn):
            // These only change how the window looks (a unit test holds them to that), so
            // one landing late cannot touch a cell; still, none is started late.
            let left = gate.deadline - ExcelAX.now
            guard gate.mayPress, left > 0.3 else { return .notRun("Excel was not ready in time") }
            gate.markCommandSent()
            switch runAppleScript(ExcelScript.source(lines: builtIn.script, requireActiveWorkbook: requireWorkbook), hardTimeout: left) {
            case .success: return .done
            case .failure(let failure): return .failed(failure.message)
            }

        case .menu(let path, let then):
            return pressing(excelPID: excelPID, gate: gate, requireWorkbook: requireWorkbook) {
                try ExcelAX.pressMenu(excelPID, path: path, gate: gate)
                do {
                    for title in then { try ExcelAX.pressInDialog(excelPID, title: title, gate: gate) }
                } catch {
                    // The dialog this action opened must not stay behind half-used: Return
                    // in it would do whatever its default is. And if Excel has stopped
                    // answering, the dialog may only be about to open.
                    gate.beginCleanup()
                    let why = (error as? AXFailure)?.message ?? String(describing: error)
                    switch ExcelAX.dismissDialog(excelPID, until: gate.cleanupDeadline) {
                    case .gone(let sawDialog):
                        throw AXFailure(message: why + (sawDialog ? "; the dialog it had opened was cancelled" : ""))
                    case .stillOpen:
                        throw AXFailure(message: why + "; ATTENTION: its dialog could not be closed", unsure: true)
                    case .unknown:
                        throw AXFailure(message: why + "; ATTENTION: Excel stopped answering, so its dialog may be open or about to open", unsure: true)
                    }
                }
            }

        case .ribbon(let tab, let control, let role, let use):
            return pressing(excelPID: excelPID, gate: gate, requireWorkbook: requireWorkbook) {
                try ExcelAX.pressRibbon(excelPID, tab: tab, control: control, role: role, use: use, gate: gate)
            }

        case .dialog(let title, let press, let marker):
            // Unlike every other route this one needs a dialog open: the very dialog, by
            // title, whose letters were typed. It presses exactly one control in it and
            // nothing else; with that dialog gone, or no single match, nothing is pressed.
            if let requireWorkbook {
                // The self-test: the dialog must belong to the scratch workbook.
                let check = ExcelAX.dialogBelongs(to: requireWorkbook, excelPID, windowsBefore: windowsBefore)
                lastScratchCheck.withLock { $0 = check.how }
                guard check.belongs else { return .notRun("\(ExcelScript.wrongWorkbookMarker) (\(check.how))") }
            }
            do {
                try ExcelAX.pressInOpenDialog(excelPID, title: title, press: press, marker: marker, gate: gate)
                return .done
            } catch {
                let why = (error as? AXFailure)?.message ?? String(describing: error)
                // Out of time (or Esc) before the press: "Did not run". Anything else, such as
                // the dialog gone or no single match: "Did not work".
                return gate.pressedTheCommand || gate.mayPress ? .failed(why) : .notRun(why)
            }
        }
    }

    private static func pressing(excelPID: pid_t, gate: ActionGate, requireWorkbook: String?, _ body: () throws -> Void) -> ActionOutcome {
        if let requireWorkbook {
            let window = ExcelAX.focusedWindow(excelPID)
            guard window.flatMap({ ExcelAX.string($0, "AXTitle") }) == requireWorkbook,
                  window.flatMap({ ExcelAX.string($0, "AXSubrole") }) == "AXStandardWindow" else {
                return .notRun(ExcelScript.wrongWorkbookMarker)
            }
        }
        // Whatever dialog is open after this point was opened by the action itself. No
        // answer from Excel is not "no dialog": then nothing is started.
        switch ExcelAX.dialog(excelPID) {
        case .none: break
        case .open: return .notRun("A dialog is already open in Excel")
        case .unknown: return .notRun("Excel did not answer, so it is not known whether a dialog is open")
        }
        do {
            try body()
            return .done
        } catch {
            let failure = error as? AXFailure
            let why = failure?.message ?? String(describing: error)
            if failure?.unsure == true { return .unsure(why) }
            return gate.pressedTheCommand ? .failed(why) : .notRun(why)
        }
    }

    struct ScriptFailure: Error {
        let message: String
    }

    /// Runs the script in a separate `osascript` process: NSAppleScript is main-thread
    /// only and cannot be interrupted, a process can be killed.
    static func runAppleScript(_ source: String, hardTimeout: TimeInterval = 7) -> Result<String, ScriptFailure> {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-"]
        let input = Pipe(), output = Pipe(), errors = Pipe()
        process.standardInput = input
        process.standardOutput = output
        process.standardError = errors

        let finished = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in finished.signal() }
        do {
            try process.run()
        } catch {
            return .failure(ScriptFailure(message: "osascript could not be started: \(error.localizedDescription)"))
        }
        input.fileHandleForWriting.write(Data(source.utf8))
        input.fileHandleForWriting.closeFile()

        if finished.wait(timeout: .now() + hardTimeout) == .timedOut {
            process.terminate()
            _ = finished.wait(timeout: .now() + 1)
            return .failure(ScriptFailure(message: "Excel did not answer in time"))
        }
        // Results are short (a line or two), so reading after exit cannot fill the pipe.
        let text = { (pipe: Pipe) in
            String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return process.terminationStatus == 0 ? .success(text(output)) : .failure(ScriptFailure(message: text(errors)))
    }
}
