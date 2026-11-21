import AppKit
import ApplicationServices
import WinKeysCore

/// `WinKeysForExcel --self-test [--failed | --keytips] [keys ...]`: runs each sequence's action, through the same
/// `ActionRunner.perform` the keyboard uses, against a scratch workbook it creates itself,
/// and checks the effect. It never acts unless that scratch workbook is the one in front,
/// and closes it without saving at the end.
@MainActor
enum SelfTest {
    struct Row {
        let sequence: KeySequence
        var result: String
        var detail: String
    }

    static let passed = "pass", dialogVerified = "dialog verified", unverified = "unverified", failed = "FAIL", notRun = "not run"

    /// `onlyKeys`: run only these sequences (a prefix such as "H V" matches all below it).
    /// `onlyFailed`: run only those SELFTEST.md does not show as passed. Either way the rows
    /// that were not rerun are kept as they are in SELFTEST.md. `keyTipsOnly`: run no
    /// sequence at all, only the hint and KeyTip checks.
    static func run(onlyKeys: [String], onlyFailed: Bool, keyTipsOnly: Bool) -> Int32 {
        let table: SequenceTable
        do {
            let url = Bundle.main.url(forResource: "sequences", withExtension: "json")
                ?? URL(fileURLWithPath: "Resources/sequences.json")
            table = try SequenceTable(jsonData: Data(contentsOf: url))
        } catch {
            print("The sequence file could not be loaded: \(error)")
            return 2
        }
        guard let excel = NSRunningApplication.runningApplications(withBundleIdentifier: "com.microsoft.Excel").first else {
            print("Excel is not running. Open Excel and run the self-test again.")
            return 2
        }
        let earlier = earlierResults()
        let filters = onlyKeys.map { $0.uppercased() }
        let sequences = table.sequences.filter { sequence in
            let keys = sequence.keys.joined(separator: " ")
            if keyTipsOnly { return false }
            if onlyFailed, let old = earlier[keys], old.result != failed, old.result != notRun { return false }
            return filters.isEmpty || filters.contains { keys == $0 || keys.hasPrefix($0 + " ") }
        }
        guard !sequences.isEmpty || keyTipsOnly else {
            print("Nothing to run.")
            return 0
        }

        guard case .success(let before) = workbookNames() else {
            print("Excel did not answer the question \"which workbooks are open?\". Nothing was run.")
            return 2
        }
        print("Open workbooks before: \(before)")

        var session = Session(excelPID: excel.processIdentifier)
        guard session.createScratchWorkbook(existing: before) else { return 2 }
        print("Scratch workbook: \(session.workbook)")

        let hintCheck = session.checkHintPanel(table: table)
        print("Hint panel: \(hintCheck)")
        let keyTips = session.keyTipReport(table: table)
        print(keyTips.summary)

        var rows: [Row] = []
        for sequence in sequences {
            var row = session.test(sequence)
            if row.result == failed, !session.aborted {
                // One retry: a failure is often the user's Mac doing something else at that moment.
                let second = session.test(sequence)
                row = second.result == failed
                    ? Row(sequence: sequence, result: failed, detail: "First try: \(row.detail). Second try: \(second.detail)")
                    : second
            }
            print("\(row.result.padding(toLength: 16, withPad: " ", startingAt: 0)) \(sequence.keys.joined(separator: " ").padding(toLength: 8, withPad: " ", startingAt: 0)) \(sequence.name)\(row.detail.isEmpty ? "" : "  [\(row.detail)]")")
            rows.append(row)
        }

        let closed = session.closeScratchWorkbook()
        let after = (try? workbookNames().get()) ?? "(Excel did not answer)"
        print("Open workbooks after:  \(after)")
        let untouched = closed && after == before
        print(untouched ? "The scratch workbook is closed (not saved); the list of open workbooks is as before."
            : "ATTENTION: the list of open workbooks is not as before. Look at Excel: \(session.workbook) may still be open; close it without saving.")

        // Rows not run this time keep their earlier result, as long as the sequence still exists.
        let rerun = Dictionary(uniqueKeysWithValues: rows.map { ($0.sequence.keys, $0) })
        let allRows = table.sequences.compactMap { sequence in
            rerun[sequence.keys] ?? earlier[sequence.keys.joined(separator: " ")].map {
                Row(sequence: sequence, result: $0.result, detail: $0.detail)
            }
        }
        let report = markdown(rows: allRows, before: before, after: after, scratch: session.workbook, hintCheck: hintCheck, untouched: untouched)
            + "\n" + keyTips.lines.joined(separator: "\n") + "\n"
        do {
            try report.write(toFile: "SELFTEST.md", atomically: true, encoding: .utf8)
            print("Wrote SELFTEST.md")
        } catch {
            print("SELFTEST.md could not be written: \(error.localizedDescription)")
        }
        let counts = Dictionary(grouping: rows, by: \.result).mapValues(\.count)
        if !rows.isEmpty {
            print("Summary: " + counts.sorted { $0.key < $1.key }.map { "\($0.value) \($0.key)" }.joined(separator: ", "))
        }
        return untouched ? 0 : 1
    }

    /// Results by keys from the SELFTEST.md of an earlier run, if there is one.
    private static func earlierResults() -> [String: (result: String, detail: String)] {
        guard let report = try? String(contentsOfFile: "SELFTEST.md", encoding: .utf8) else { return [:] }
        var results: [String: (String, String)] = [:]
        for line in report.split(separator: "\n") where line.hasPrefix("| ") {
            let cells = line.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            if cells.count >= 6, cells[1] != "Keys" { results[cells[1]] = (cells[4], cells[5]) }
        }
        return results
    }

    static func workbookNames() -> Result<String, ActionRunner.ScriptFailure> {
        ActionRunner.runAppleScript(ExcelScript.source(lines: [
            "set AppleScript's text item delimiters to \", \"",
            "return (name of workbooks) as text",
        ]))
    }

    private static func markdown(rows: [Row], before: String, after: String, scratch: String, hintCheck: String, untouched: Bool) -> String {
        func cell(_ text: String) -> String { text.replacingOccurrences(of: "|", with: "/").replacingOccurrences(of: "\n", with: " ") }
        let version = (try? ActionRunner.runAppleScript(ExcelScript.source(lines: ["return version"])).get()) ?? "unknown"
        let counts = Dictionary(grouping: rows, by: \.result).mapValues(\.count)
        var lines = [
            "# Self-test results",
            "",
            "Last written by `WinKeysForExcel --self-test` on \(Date().formatted(date: .abbreviated, time: .shortened)), Excel \(version). " +
                "A run of only some sequences replaces just their rows; the workbook lists below are from the last run.",
            "Every action was run through the same code the keyboard uses, on a scratch workbook the test created itself.",
            "",
            "- Open workbooks before: \(before)",
            "- Scratch workbook created by the test: \(scratch)",
            "- Open workbooks after: \(after)",
            "- \(untouched ? "The scratch workbook was closed without saving and the list of open workbooks is unchanged." : "ATTENTION: the list of open workbooks changed. Check Excel.")",
            "- Hint panel and KeyTip overlay: \(hintCheck)",
            "- Totals: " + counts.sorted { $0.key < $1.key }.map { "\($0.value) \($0.key)" }.joined(separator: ", "),
            "",
            "What the results mean: **pass** = the effect was read back from the scratch workbook and was right. " +
                "**dialog verified** = the expected dialog, menu or edit box opened and was closed again without changing anything. " +
                "**unverified** = the action ran without an error and changed no cell, but Excel offers no way to read its effect back. " +
                "**FAIL**, **unverified** and **not run** = the sequence must stay switched off.",
            "",
            "| Keys | What it does | Route | Result | Detail |",
            "|------|--------------|-------|--------|--------|",
        ]
        for row in rows {
            let route = row.sequence.action.route?.summary ?? "?"
            lines.append("| \(row.sequence.keys.joined(separator: " ")) | \(cell(row.sequence.name)) | \(route) | \(row.result) | \(cell(row.detail)) |")
        }
        return lines.joined(separator: "\n") + "\n"
    }
}

@MainActor
struct Session {
    let excelPID: pid_t
    private(set) var workbook = ""
    private(set) var aborted = false
    private var sheetNumber = 0
    /// Text in the title of the ordinary (non-dialog) window the current check expects to open.
    private var expectedWindowTitle: String?
    /// An action ran and failed while Excel was not in front, so a dialog it opened could
    /// not be looked for. It is looked for again before anything else is done.
    private var mayHaveLeftDialogOpen = false

    init(excelPID: pid_t) {
        self.excelPID = excelPID
    }

    private func excel(_ lines: [String]) -> Result<String, ActionRunner.ScriptFailure> {
        ActionRunner.runAppleScript(ExcelScript.source(lines: lines))
    }

    mutating func createScratchWorkbook(existing: String) -> Bool {
        guard case .success(let name) = excel(["activate", "set wb to make new workbook", "return name of wb"]), !name.isEmpty else {
            print("Excel could not create a new workbook. Nothing was run.")
            return false
        }
        guard !existing.components(separatedBy: ", ").contains(name) else {
            print("Excel returned a workbook name that was already open (\(name)). Nothing was run.")
            return false
        }
        workbook = name
        return true
    }

    /// Excel answers no AppleScript while a dialog is open, so a dialog left by an earlier
    /// action has to go first. Only a dialog is touched (Cancel/Close), never a workbook window.
    private mutating func closeLeftoverDialog() {
        guard mayHaveLeftDialogOpen else { return }
        NSRunningApplication(processIdentifier: excelPID)?.activate()
        Thread.sleep(forTimeInterval: 0.5)
        if let window = ExcelAX.focusedWindow(excelPID), ExcelAX.string(window, "AXSubrole") != "AXStandardWindow" {
            _ = dismissAnything(preferring: nil)
        }
        mayHaveLeftDialogOpen = ExcelAX.focusedWindow(excelPID).map { ExcelAX.string($0, "AXSubrole") != "AXStandardWindow" } ?? true
    }

    mutating func closeScratchWorkbook() -> Bool {
        closeLeftoverDialog()
        let quoted = ExcelScript.quoted(workbook)
        guard case .success(let left) = excel([
            "if exists workbook \(quoted) then close workbook \(quoted) saving no",
            "return (exists workbook \(quoted)) as text",
        ]) else { return false }
        return left == "false"
    }

    // MARK: - One sequence

    mutating func test(_ sequence: KeySequence) -> SelfTest.Row {
        func row(_ result: String, _ detail: String) -> SelfTest.Row {
            SelfTest.Row(sequence: sequence, result: result, detail: detail)
        }
        let keys = sequence.keys.joined(separator: " ")
        guard let route = sequence.action.route, route != .unavailable else {
            return row(SelfTest.notRun, sequence.reason ?? "No Mac equivalent")
        }
        guard !aborted else { return row(SelfTest.notRun, "The self-test stopped early: an earlier dialog could not be closed") }
        guard let check = Check.all.first(where: { $0.keys.contains(keys) }) else {
            return row(SelfTest.notRun, "No check has been written for this sequence")
        }
        let first = run(check, of: sequence, route: route)
        guard first.result != SelfTest.failed, let offCheck = Check.offChecks.first(where: { $0.keys.contains(keys) }) else {
            return first
        }
        let second = run(offCheck, of: sequence, route: route)
        return second.result == SelfTest.failed
            ? row(SelfTest.failed, "Switching on worked, switching off did not. \(second.detail)")
            : row(first.result, "on: \(first.detail); off: \(second.detail)")
    }

    private mutating func run(_ check: Check, of sequence: KeySequence, route: ActionRoute) -> SelfTest.Row {
        func row(_ result: String, _ detail: String) -> SelfTest.Row {
            SelfTest.Row(sequence: sequence, result: result, detail: detail)
        }
        closeLeftoverDialog()
        sheetNumber += 1
        let sheet = "T\(sheetNumber)"
        let wb = ExcelScript.quoted(workbook)
        // The sheet may be gone by the time the result is read (Delete sheet), hence the try.
        let bind = ["set wb to workbook \(wb)", "try", "set ws to worksheet \"\(sheet)\" of wb", "end try"]

        // Prepare: bring the scratch workbook to the front, refuse to go on if it is not,
        // and seed a fresh sheet. Everything is addressed to the scratch workbook by name.
        let setup = excel([
            "activate",
            "activate object window 1 of workbook \(wb)",
            "if name of active workbook is not \(wb) then error \"\(ExcelScript.wrongWorkbookMarker)\"",
            "set wb to workbook \(wb)",
            "set ws to make new worksheet at end of wb",
            "set name of ws to \"\(sheet)\"",
        ] + check.setup)
        if case .failure(let failure) = setup {
            // Excel refuses scripts while a cell of the scratch sheet is being edited or a
            // dialog is open (a stray key press or click can cause either). Clear that for the next try.
            if scratchOrItsDialogHasFocus(), !dismissAnything(preferring: nil) { mayHaveLeftDialogOpen = true }
            return row(SelfTest.failed, "Setting up the test sheet failed: \(failure.message)")
        }
        guard waitUntilScratchHasFocus() else {
            return row(SelfTest.failed, "The scratch workbook was not the window in front, so the action was not run")
        }

        if case .ribbon(let tab, _, _) = route {
            // Start from another tab, so the action has to find its own way to the right one.
            _ = try? ExcelAX.selectRibbonTab(excelPID, tab: tab == "Data" ? "Home" : "Data")
            Thread.sleep(forTimeInterval: 0.3)
        }
        expectedWindowTitle = check.opens?.kind == .dialog ? check.opens?.expectedWindowTitle : nil
        defer { expectedWindowTitle = nil }
        let outcome = ActionRunner.perform(route, excelPID: excelPID, requireWorkbook: workbook)
        if case .failed(let why) = outcome {
            // If the scratch workbook lost the front, whatever is open now is the user's: leave it alone.
            guard scratchOrItsDialogHasFocus() else {
                mayHaveLeftDialogOpen = true
                return row(SelfTest.failed, "The action reported: \(why); the scratch workbook is no longer in front")
            }
            let opened = describeOpen()
            cancelRibbonMenus()
            if !dismissAnything(preferring: nil) { aborted = true }
            return row(SelfTest.failed, "The action reported: \(why)" + (opened.map { ". Open afterwards: \($0)" } ?? ""))
        }

        var notes: [String] = []
        if let opens = check.opens {
            switch verify(opens) {
            case .success(let note): notes.append(note)
            case .failure(let failure):
                if !dismissAnything(preferring: nil) { aborted = true }
                return row(SelfTest.failed, failure.message)
            }
            guard dismissAnything(preferring: opens.confirm) else {
                aborted = true
                return row(SelfTest.failed, "It opened, but could not be closed again")
            }
        } else if let unexpected = waitForOpen(timeout: 0.4) {
            if !dismissAnything(preferring: nil) { aborted = true }
            return row(SelfTest.failed, "Something unexpected opened: \(unexpected)")
        } else {
            // As on Windows, typing straight after a command must still go to the worksheet.
            let focus = focusedElement().flatMap { ExcelAX.string($0, "AXRole") } ?? "nothing"
            guard focus == "AXLayoutArea" else {
                return row(SelfTest.failed, "The keyboard focus left the worksheet (it is on \(focus))")
            }
            // Excel updates the Edit menu a moment after the change; give it that moment.
            var undo = ExcelAX.undoMenuTitle(excelPID)
            let deadline = Date().addingTimeInterval(0.8)
            while undo?.hasPrefix("Undo") != true, Date() < deadline {
                Thread.sleep(forTimeInterval: 0.1)
                undo = ExcelAX.undoMenuTitle(excelPID)
            }
            if let undo { notes.append("Edit menu then offers \"\(undo)\"") }
        }

        if !check.read.isEmpty {
            let expected = check.expect.replacingOccurrences(of: "$SHEET", with: sheet)
            switch excel(bind + check.read) {
            case .failure(let failure):
                return row(SelfTest.failed, "Reading the result back failed: \(failure.message)")
            case .success(let actual) where actual != expected:
                return row(SelfTest.failed, "Read back \"\(actual)\", expected \"\(expected)\"")
            case .success(let actual):
                notes.append("read back \"\(actual)\"")
            }
        }
        if let unverifiable = check.unverifiable {
            return row(SelfTest.unverified, (["ran without an error", unverifiable] + notes).joined(separator: "; "))
        }
        // A dialog that was only opened and cancelled has no effect to read back.
        let effectChecked = !check.read.isEmpty && (check.opens == nil || check.opens?.confirm != nil)
        return row(effectChecked ? SelfTest.passed : SelfTest.dialogVerified, notes.joined(separator: "; "))
    }

    private func waitUntilScratchHasFocus() -> Bool {
        let deadline = Date().addingTimeInterval(2)
        repeat {
            if ExcelAX.isFrontmost(excelPID), let window = ExcelAX.focusedWindow(excelPID),
               ExcelAX.string(window, "AXTitle") == workbook, ExcelAX.string(window, "AXSubrole") == "AXStandardWindow",
               ExcelAX.openDialog(excelPID) == nil {
                return true
            }
            Thread.sleep(forTimeInterval: 0.05)
        } while Date() < deadline
        return false
    }

    /// True when Excel is in front and either the scratch window or a dialog has the focus.
    private func scratchOrItsDialogHasFocus() -> Bool {
        guard ExcelAX.isFrontmost(excelPID), let window = ExcelAX.focusedWindow(excelPID) else { return false }
        return ExcelAX.string(window, "AXTitle") == workbook || openWindow() != nil
    }

    /// What the action opened: a dialog, a sheet on the scratch window, or the ordinary
    /// window the check expects (Find & Replace is one). Any other ordinary window is a
    /// workbook of the user's and is never treated as something to close.
    private func openWindow() -> AXUIElement? {
        guard let window = ExcelAX.focusedWindow(excelPID) else { return nil }
        if ExcelAX.string(window, "AXSubrole") != "AXStandardWindow" { return window }
        let title = ExcelAX.string(window, "AXTitle") ?? ""
        if title == workbook { return ExcelAX.children(window).first { ExcelAX.string($0, "AXRole") == "AXSheet" } }
        if let expectedWindowTitle, title.localizedCaseInsensitiveContains(expectedWindowTitle) { return window }
        return nil
    }

    // MARK: - Dialogs, menus, edit boxes

    private static let textRoles: Set<String> = ["AXTextField", "AXTextArea", "AXComboBox"]

    private func focusedElement() -> AXUIElement? {
        ExcelAX.element(ExcelAX.attribute(ExcelAX.application(excelPID), "AXFocusedUIElement"))
    }

    /// A drop-down opened from the ribbon shows up as a menu holding the keyboard focus.
    private func openPopup() -> AXUIElement? {
        var element = focusedElement()
        for _ in 0..<6 {
            guard let current = element else { return nil }
            if ["AXMenu", "AXPopover"].contains(ExcelAX.string(current, "AXRole") ?? "") { return current }
            element = ExcelAX.element(ExcelAX.attribute(current, "AXParent"))
        }
        return nil
    }

    /// Only ever true for the scratch window: an edit box in any other window is the user's.
    private func isEditingText() -> Bool {
        ExcelAX.focusedWindow(excelPID).flatMap { ExcelAX.string($0, "AXTitle") } == workbook
            && openWindow() == nil && Self.textRoles.contains(focusedElement().flatMap { ExcelAX.string($0, "AXRole") } ?? "")
    }

    private func texts(in root: AXUIElement) -> [String] {
        var found: [String] = []
        var level = [root]
        for _ in 0..<7 where found.count < 40 && !level.isEmpty {
            var next: [AXUIElement] = []
            for element in level.prefix(400) {
                let role = ExcelAX.string(element, "AXRole") ?? ""
                for name in ["AXTitle", "AXDescription"] {
                    if let text = ExcelAX.string(element, name), !text.isEmpty { found.append(text) }
                }
                if role == "AXStaticText", let value = ExcelAX.string(element, "AXValue"), !value.isEmpty { found.append(value) }
                next += ExcelAX.children(element)
            }
            level = next
        }
        return found
    }

    private func describeOpen() -> String? {
        if let dialog = openWindow() {
            let title = ExcelAX.string(dialog, "AXTitle") ?? ""
            let role = ExcelAX.string(dialog, "AXSubrole") ?? ExcelAX.string(dialog, "AXRole") ?? "window"
            return "\(role) \"\(title)\" showing: \(texts(in: dialog).prefix(12).joined(separator: ", "))"
        }
        if let popup = openPopup() {
            return "drop-down showing: \(texts(in: popup).prefix(8).joined(separator: ", "))"
        }
        if isEditingText() { return "an edit box has the keyboard" }
        return nil
    }

    private func waitForOpen(timeout: TimeInterval) -> String? {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if let open = describeOpen() { return open }
            Thread.sleep(forTimeInterval: 0.05)
        } while Date() < deadline
        return nil
    }

    private func verify(_ opens: Opens) -> Result<String, ActionRunner.ScriptFailure> {
        func fail(_ message: String) -> Result<String, ActionRunner.ScriptFailure> { .failure(.init(message: message)) }
        let deadline = Date().addingTimeInterval(4)
        repeat {
            switch opens.kind {
            case .dialog:
                if let dialog = openWindow() {
                    // Let the dialog finish drawing its contents before reading them.
                    Thread.sleep(forTimeInterval: 0.25)
                    let shown = [ExcelAX.string(dialog, "AXTitle") ?? ""] + texts(in: dialog)
                    guard shown.contains(where: { $0.localizedCaseInsensitiveContains(opens.showing) }) else {
                        return fail("A dialog opened but not the expected one (\"\(opens.showing)\"): \(describeOpen() ?? "")")
                    }
                    if let selected = opens.selected {
                        let control = ExcelAX.find(title: selected, roles: ExcelAX.pressableRoles, under: dialog)
                        guard let control, (ExcelAX.attribute(control, "AXValue") as? NSNumber)?.intValue == 1 else {
                            return fail("The dialog opened but \"\(selected)\" was not selected in it")
                        }
                        return .success("\"\(shown[0])\" opened with \"\(selected)\" selected")
                    }
                    return .success("\"\(shown[0].isEmpty ? opens.showing : shown[0])\" opened")
                }
            case .popup:
                if let popup = openPopup() {
                    let shown = texts(in: popup)
                    guard shown.contains(where: { $0.localizedCaseInsensitiveContains(opens.showing) }) else {
                        return fail("A drop-down opened but without \"\(opens.showing)\": \(shown.prefix(8).joined(separator: ", "))")
                    }
                    return .success("drop-down with \"\(opens.showing)\" opened")
                }
            case .textEdit:
                if isEditingText() { return .success("an edit box took the keyboard") }
            case .ribbonToggle:
                if ribbonValue(opens.showing) == 1 { return .success("ribbon button \"\(opens.showing)\" switched on") }
            }
            Thread.sleep(forTimeInterval: 0.05)
        } while Date() < deadline
        return fail("Nothing opened (expected \(opens.kind) \"\(opens.showing)\"). Open now: \(describeOpen() ?? "nothing")")
    }

    /// Closes any ribbon drop-down still open in the scratch window (a plain drop-down
    /// does not take the keyboard focus, so `openPopup` cannot see it).
    private func cancelRibbonMenus() {
        guard let window = ExcelAX.focusedWindow(excelPID), ExcelAX.string(window, "AXTitle") == workbook,
              let ribbon = ExcelAX.children(window).first(where: { ExcelAX.string($0, "AXRole") == "AXTabGroup" }) else { return }
        var level = [ribbon]
        for _ in 0..<4 {
            level = level.flatMap(ExcelAX.children)
            for menu in level where ExcelAX.string(menu, "AXRole") == "AXMenu" {
                try? ExcelAX.perform("AXCancel", on: menu)
            }
        }
    }

    private func ribbonValue(_ title: String) -> Int? {
        guard let window = ExcelAX.focusedWindow(excelPID),
              let ribbon = ExcelAX.children(window).first(where: { ExcelAX.string($0, "AXRole") == "AXTabGroup" }),
              let control = ExcelAX.find(title: title, roles: ["AXCheckBox"], under: ribbon, maxDepth: 4) else { return nil }
        return (ExcelAX.attribute(control, "AXValue") as? NSNumber)?.intValue
    }

    private func nothingIsOpen() -> Bool {
        openWindow() == nil && openPopup() == nil && !isEditingText() && ribbonValue("Format") != 1
    }

    /// Closes whatever the action opened: the named button if there is one, otherwise
    /// Cancel/Close, otherwise Esc. Never presses anything else.
    private func dismissAnything(preferring button: String?) -> Bool {
        for attempt in 0..<5 {
            if nothingIsOpen() {
                // Give a second dialog (e.g. the one behind Go To Special) a moment to come back.
                Thread.sleep(forTimeInterval: 0.2)
                if nothingIsOpen() { return true }
            }
            let titles = (attempt == 0 ? [button].compactMap { $0 } : []) + ["Cancel", "Close", "Done"]
            if let dialog = openWindow(),
               let target = titles.lazy.compactMap({ ExcelAX.find(title: $0, roles: ["AXButton"], under: dialog) }).first {
                try? ExcelAX.perform("AXPress", on: target)
            } else if let popup = openPopup() {
                // A drop-down ignores a posted Esc; it has its own cancel action.
                try? ExcelAX.perform("AXCancel", on: popup)
            } else {
                for keyDown in [true, false] {
                    CGEvent(keyboardEventSource: nil, virtualKey: 53, keyDown: keyDown)?.postToPid(excelPID)
                }
            }
            Thread.sleep(forTimeInterval: 0.4)
        }
        return nothingIsOpen()
    }

    // MARK: - KeyTips

    /// Reads the real ribbon, tab by tab, and reports for every key that has a ribbon home
    /// whether its control was found and where. Keys not found are the ones the floating
    /// panel has to show.
    func keyTipReport(table: SequenceTable) -> (summary: String, lines: [String]) {
        var paths: [[String]] = []
        for sequence in table.sequences where sequence.enabled {
            for length in 1...sequence.keys.count {
                let path = Array(sequence.keys.prefix(length))
                if table.tipAnchor(for: path) != nil, !paths.contains(path) { paths.append(path) }
            }
        }
        var lines = [
            "## KeyTip positions",
            "",
            "Where the letter badges go on Excel's ribbon, read from the real ribbon through Accessibility with the scratch workbook in front. " +
                "Frames are x,y of the top-left corner and width x height, in screen points. " +
                "\"Not found\" keys are listed in the floating panel instead. Keys that have no ribbon home at all " +
                "(drop-down items such as Alt H O I, and the Excel 2003 menu keys) are always in the panel and are not listed here.",
            "",
            "| Keys so far | Badge goes on | Result |",
            "|-------------|---------------|--------|",
        ]
        guard waitUntilScratchHasFocus() else {
            return ("KeyTips: not checked (Excel was not in front)", lines + ["| - | - | not checked: Excel was not in front |"])
        }
        var found = 0
        var tabs: [String] = []
        for path in paths { if let tab = table.tipAnchor(for: path)?.tab, !tabs.contains(tab) { tabs.append(tab) } }
        for tab in tabs {
            let snapshot = ExcelAX.ribbonSnapshot(excelPID, showing: tab, within: 2)
            for path in paths {
                guard let anchor = table.tipAnchor(for: path), anchor.tab == tab else { continue }
                let item = HintItem(key: path.last!, label: "", kind: .command)
                let placed = snapshot.map {
                    KeyTipLayout.place(items: [item], after: Array(path.dropLast()), table: table, elements: $0.elements, visible: $0.ribbon)
                }
                let target: String = switch anchor {
                case .tab(let name): "the \(name) tab"
                case .control(let tab, let title, _): "\(title) (\(tab) tab)"
                }
                let result: String
                if let badge = placed?.badges.first, let snapshot,
                   let element = snapshot.elements.first(where: { CGPoint(x: $0.frame.midX, y: $0.frame.maxY) == badge.anchor }) {
                    found += 1
                    let f = element.frame
                    result = "found at \(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))"
                } else {
                    result = snapshot == nil ? "NOT FOUND: the ribbon could not be read" : "NOT FOUND on the ribbon"
                }
                lines.append("| \(path.joined(separator: " ")) | \(target) | \(result) |")
            }
        }
        _ = ExcelAX.ribbonSnapshot(excelPID, showing: "Home", within: 2)
        let summary = "KeyTips: \(found) of \(paths.count) badge positions found on the ribbon; the other \(paths.count - found) fall back to the floating panel"
        return (summary, lines + ["", summary + "."])
    }

    // MARK: - Hint panel

    /// Shows the real hint panel over Excel and checks that Excel keeps the keyboard.
    func checkHintPanel(table: SequenceTable) -> String {
        _ = excel(["activate", "activate object window 1 of workbook \(ExcelScript.quoted(workbook))"])
        guard waitUntilScratchHasFocus() else { return "not checked (Excel was not in front)" }
        let focusBefore = focusedElement().flatMap { ExcelAX.string($0, "AXRole") } ?? "none"

        NSApplication.shared.setActivationPolicy(.accessory)
        let panel = HintPanel()
        panel.show(typed: ["H"], items: table.hints(after: ["H"]), excelPID: excelPID)
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        let shown = panel.isVisible
        let excelStillFront = ExcelAX.isFrontmost(excelPID)
        let windowStill = ExcelAX.focusedWindow(excelPID).flatMap { ExcelAX.string($0, "AXTitle") } == workbook
        let focusAfter = focusedElement().flatMap { ExcelAX.string($0, "AXRole") } ?? "none"
        // The KeyTip overlay, with badges on whatever the Home tab shows right now.
        let overlay = KeyTipOverlay()
        var badgeCount = 0
        if let snapshot = ExcelAX.ribbonSnapshot(excelPID, showing: "Home", within: 2) {
            let placed = KeyTipLayout.place(
                items: table.hints(after: ["H"]), after: ["H"], table: table, elements: snapshot.elements, visible: snapshot.ribbon)
            badgeCount = placed.badges.count
            overlay.show(placed.badges, over: snapshot.window)
            RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        }
        let overlayShown = overlay.isVisible
        let focusWithOverlay = focusedElement().flatMap { ExcelAX.string($0, "AXRole") } ?? "none"
        let stoleFocus = panel.isKeyOrMain || overlay.isKeyOrMain || NSApp.isActive
            || !ExcelAX.isFrontmost(excelPID) || focusWithOverlay != focusBefore
        overlay.hide()
        panel.flash("Paste values", for: 0.2, excelPID: excelPID)
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        let hidItself = !panel.isVisible
        panel.hide()

        let ok = shown && overlayShown && excelStillFront && windowStill && focusAfter == focusBefore && !stoleFocus && hidItself
        return "\(ok ? "OK" : "PROBLEM"): panel shown=\(shown), overlay shown=\(overlayShown) with \(badgeCount) badges, Excel still the front app=\(excelStillFront), "
            + "same Excel window focused=\(windowStill), Excel's focused element before/after=\(focusBefore)/\(focusAfter), "
            + "a hint window became key or the app became active=\(stoleFocus), flash hid itself=\(hidItself)"
    }
}
