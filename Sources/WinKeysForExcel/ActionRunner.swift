import Foundation
import WinKeysCore

enum ActionOutcome: Equatable, Sendable {
    case done
    case failed(String)
}

/// Runs one sequence's action against Excel. The live app and the self-test both go
/// through `perform`, so what the self-test passes is what the keyboard runs.
/// Everything here blocks; the live app calls it off the main thread.
enum ActionRunner {
    /// `requireWorkbook` is only set by the self-test: nothing is done unless the workbook
    /// in front has exactly this name.
    static func perform(_ route: ActionRoute, excelPID: pid_t, requireWorkbook: String? = nil) -> ActionOutcome {
        guard ExcelAX.isFrontmost(excelPID) else { return .failed("Excel is not the front app") }

        switch route {
        case .log, .unavailable:
            return .done

        case .appleScript(let lines):
            switch runAppleScript(ExcelScript.source(lines: lines, requireActiveWorkbook: requireWorkbook)) {
            case .success: return .done
            case .failure(let failure): return .failed(failure.message)
            }

        case .menu(let path, let then):
            return pressing(excelPID: excelPID, requireWorkbook: requireWorkbook) {
                try ExcelAX.pressMenu(excelPID, path: path)
                for title in then { try ExcelAX.pressInDialog(excelPID, title: title) }
            }

        case .ribbon(let tab, let control, let use):
            return pressing(excelPID: excelPID, requireWorkbook: requireWorkbook) {
                try ExcelAX.pressRibbon(excelPID, tab: tab, control: control, use: use)
            }
        }
    }

    private static func pressing(excelPID: pid_t, requireWorkbook: String?, _ body: () throws -> Void) -> ActionOutcome {
        if let requireWorkbook {
            let window = ExcelAX.focusedWindow(excelPID)
            guard window.flatMap({ ExcelAX.string($0, "AXTitle") }) == requireWorkbook,
                  window.flatMap({ ExcelAX.string($0, "AXSubrole") }) == "AXStandardWindow" else {
                return .failed(ExcelScript.wrongWorkbookMarker)
            }
        }
        do {
            try body()
            return .done
        } catch {
            return .failed((error as? AXFailure)?.message ?? String(describing: error))
        }
    }

    struct ScriptFailure: Error {
        let message: String
    }

    /// Runs the script in a separate `osascript` process: NSAppleScript is main-thread
    /// only and cannot be interrupted, a process can be killed. `hardTimeout` must be
    /// longer than the script's own `with timeout`.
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
