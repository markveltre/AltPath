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

    /// The project folder this binary was built in: the nearest folder above it that
    /// holds Package.swift and Resources/sequences.json. Everything the self-test reads
    /// or writes on disk is inside it.
    static func projectRoot() -> URL? {
        guard var folder = Bundle.main.executableURL?.resolvingSymlinksInPath() else { return nil }
        for _ in 0..<8 {
            folder.deleteLastPathComponent()
            let fm = FileManager.default
            if fm.fileExists(atPath: folder.appendingPathComponent("Package.swift").path),
               fm.fileExists(atPath: folder.appendingPathComponent("Resources/sequences.json").path) {
                return folder
            }
        }
        return nil
    }

    /// Seconds since a real key press or mouse click (events the test posts itself do not
    /// count). Zero while the screen is locked or asleep: Excel does nothing then.
    static func secondsSinceUserInput() -> TimeInterval {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        if session?["CGSSessionScreenIsLocked"] != nil || CGDisplayIsAsleep(CGMainDisplayID()) != 0 { return 0 }
        return [CGEventType.keyDown, .leftMouseDown, .rightMouseDown, .scrollWheel]
            .map { CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: $0) }.min() ?? 0
    }

    /// The test brings Excel to the front, so anything typed meanwhile lands in the scratch
    /// workbook and spoils the row being tried. It therefore only starts, and only carries
    /// on after an interruption, once the keyboard and mouse have been left alone for
    /// `quiet` seconds. False: that did not happen within `patience` seconds.
    static func waitUntilMacIsLeftAlone(quiet: TimeInterval = 30, patience: TimeInterval = 900) -> Bool {
        guard secondsSinceUserInput() < quiet else { return true }
        print("The keyboard or mouse is in use, or the screen is locked. Waiting until the Mac is unlocked and has been left alone for \(Int(quiet)) seconds...")
        let deadline = Date().addingTimeInterval(patience)
        while secondsSinceUserInput() < quiet {
            guard Date() < deadline else { return false }
            Thread.sleep(forTimeInterval: 1)
        }
        return true
    }

    /// `onlyKeys`: run only these sequences (a prefix such as "H V" matches all below it).
    /// `onlyFailed`: run only those without a result for the entry as it is now, or whose
    /// result is a failure. Either way the results of the rows not rerun are kept, as long
    /// as their entry has not changed since. `keyTipsOnly`: run no sequence at all, only
    /// the hint, KeyTip and locator checks.
    /// `reportOnly`: touch nothing, just write SELFTEST.md again from the results file.
    static func run(onlyKeys: [String], onlyFailed: Bool, keyTipsOnly: Bool, reportOnly: Bool = false, app: OfficeApp = .excel) -> Int32 {
        guard let root = projectRoot() else {
            print("The self-test only runs from inside the project folder (dist/ or .build/), where it keeps its results. Nothing was run.")
            return 2
        }
        let resultsURL = root.appendingPathComponent("Resources/\(app.resultsResource).json")
        let reportURL = root.appendingPathComponent(app == .excel ? "SELFTEST.md" : "SELFTEST-\(app.rawValue).md")
        let table: SequenceTable
        do {
            let data = try Data(contentsOf: root.appendingPathComponent("Resources/\(app.sequencesResource).json"))
            if (Bundle.main.url(forResource: app.sequencesResource, withExtension: "json").flatMap { try? Data(contentsOf: $0) }) != data {
                print("This app was built from a different Resources/\(app.sequencesResource).json. Run ./build.sh, then the self-test again. Nothing was run.")
                return 2
            }
            table = try SequenceTable(jsonData: data)
        } catch {
            print("The sequence file could not be loaded: \(error)")
            return 2
        }
        if reportOnly {
            guard let data = try? Data(contentsOf: resultsURL), let results = try? JSONDecoder().decode(SelfTestResults.self, from: data),
                  (try? markdown(results, table: table, app: app).write(to: reportURL, atomically: true, encoding: .utf8)) != nil else {
                print("Resources/selftest-results.json could not be read, or SELFTEST.md could not be written.")
                return 1
            }
            print("Wrote SELFTEST.md from Resources/selftest-results.json.")
            return 0
        }
        guard let excel = NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleID).first else {
            print("\(app.name) is not running. Open \(app.name) and run the self-test again.")
            return 2
        }
        let earlier = (try? Data(contentsOf: resultsURL)).flatMap { try? JSONDecoder().decode(SelfTestResults.self, from: $0) } ?? SelfTestResults()
        let filters = onlyKeys.map { $0.uppercased() }
        // The letters of each listed dialog too, named "<dialog>: <keys>" ("Paste Special: V";
        // the filter "Paste Special" runs all of that dialog's).
        let sequences = table.allSequences.filter { sequence in
            let keys = sequence.recordKey.uppercased()
            if keyTipsOnly { return false }
            if onlyFailed, let old = record(in: earlier, for: sequence, app: app), old.result != failed, old.result != notRun { return false }
            return filters.isEmpty || filters.contains { keys == $0 || keys.hasPrefix($0 + " ") || keys.hasPrefix($0 + ":") }
        }
        guard !sequences.isEmpty || keyTipsOnly else {
            print("Nothing to run.")
            return 0
        }

        guard waitUntilMacIsLeftAlone() else {
            print("The Mac stayed in use. Nothing was run; try again when you can leave it alone for a few minutes.")
            return 2
        }
        let appInFront = NSWorkspace.shared.frontmostApplication
        guard case .success(let before) = workbookNames(app) else {
            print("Excel did not answer the question \"which workbooks are open?\". Nothing was run.")
            return 2
        }
        print("Open workbooks before: \(before)")

        var session = Session(excelPID: excel.processIdentifier, app: app)
        session.dialogTables = table.dialogs
        guard session.createScratchWorkbook(existing: before) else { return 2 }
        print("Scratch workbook: \(session.workbook)")

        let hintCheck = session.checkHintPanel(table: table)
        print("Hint panel: \(hintCheck)")
        let snapshots = session.ribbonSnapshots(table: table)
        let keyTips = session.keyTipReport(table: table, snapshots: snapshots)
        print(keyTips.summary)
        let locators = session.locatorReport(table: table, snapshots: snapshots)
        print(locators.summary)

        var rows: [Row] = []
        var stoppedEarly = false
        /// One undisturbed try. A row during which the user typed or clicked proves nothing
        /// either way, so it is tried again once the Mac has been left alone. Nil: it never was.
        func attempt(_ sequence: KeySequence) -> Row? {
            for _ in 0..<4 {
                guard waitUntilMacIsLeftAlone(quiet: secondsSinceUserInput() < 20 ? 30 : 0) else { return nil }
                let started = Date()
                let row = session.test(sequence)
                if session.excelIsBusy { return nil }
                if secondsSinceUserInput() > Date().timeIntervalSince(started) || session.aborted { return row }
            }
            return nil
        }
        for sequence in sequences {
            guard var row = attempt(sequence) else {
                stoppedEarly = true
                break
            }
            if row.result == failed, !session.aborted {
                // One retry: a failure is often the Mac doing something else at that moment.
                guard let second = attempt(sequence) else {
                    stoppedEarly = true
                    break
                }
                row = second.result == failed
                    ? Row(sequence: sequence, result: failed, detail: "First try: \(row.detail). Second try: \(second.detail)")
                    : second
            }
            print("\(row.result.padding(toLength: 16, withPad: " ", startingAt: 0)) \(sequence.recordKey.padding(toLength: 8, withPad: " ", startingAt: 0)) \(sequence.name)\(row.detail.isEmpty ? "" : "  [\(row.detail)]")")
            rows.append(row)
            // A stopped run goes no further: the rows not reached keep their earlier records
            // rather than being written over with "not run".
            if session.aborted {
                stoppedEarly = true
                print("The test stopped: \(session.stopReason). The rows not reached keep whatever result they had.")
                break
            }
        }

        if stoppedEarly, !session.aborted {
            print(session.excelIsBusy
                ? "Excel is in the middle of something else (a cell being edited, or a dialog open?), so the test stopped early. The rows not reached keep whatever result they had."
                : "The Mac stayed in use, so the test stopped early. The rows not reached keep whatever result they had.")
        }
        let closed = session.closeScratchWorkbook()
        // Hand the screen back the way it was found.
        if let appInFront, appInFront.bundleIdentifier != app.bundleID { appInFront.activate() }
        let after = (try? workbookNames(app).get()) ?? "(\(app.name) did not answer)"
        print("Open workbooks after:  \(after)")
        let untouched = closed && after == before
        print(untouched ? "The scratch workbook is closed (not saved); the list of open workbooks is as before."
            : "ATTENTION: the list of open workbooks is not as before. Look at Excel: \(session.workbook) may still be open; close it without saving.")

        // A row not run this time keeps its earlier result only if its entry is still exactly the same.
        // Keys are unique by the file's rules; should two rows ever share one, the later wins rather than trap.
        let rerun = Dictionary(rows.map { ($0.sequence.recordKey, $0) }, uniquingKeysWith: { _, later in later })
        let records = table.allSequences.map { sequence in
            func record(_ result: String, _ detail: String) -> SelfTestResults.Record {
                let check = app.checkSignature(sequence)
                return SelfTestResults.Record(
                    keys: sequence.recordKey, fingerprint: sequence.fingerprint(check: check, runner: ActionRunner.version(for: sequence)),
                    check: check, runner: ActionRunner.version(for: sequence), result: result, detail: detail)
            }
            if let row = rerun[sequence.recordKey] { return record(row.result, row.detail) }
            return Self.record(in: earlier, for: sequence, app: app) ?? record(notRun, "Not tested since this entry, its check or the action-running code last changed")
        }
        let version = (try? ActionRunner.runAppleScript(app.script(["return version"])).get()) ?? "unknown"
        let results = SelfTestResults(records: records, notes: [
            "run": [
                "Last written by `AltPath --self-test\(app == .excel ? "" : " --app \(app.rawValue)")` on \(Date().formatted(date: .abbreviated, time: .shortened)), \(app.name) \(version). " +
                    "A run of only some sequences replaces just their rows; the workbook lists below are from the last run.",
                "- Open workbooks before: \(before)",
                "- Scratch workbook created by the test: \(session.workbook)",
                "- Open workbooks after: \(after)",
                "- \(untouched ? "The scratch workbook was closed without saving and the list of open workbooks is unchanged." : "ATTENTION: the list of open workbooks changed. Check Excel.")",
                "- Hint panel and KeyTip overlay: \(hintCheck)",
            ],
            "keytips": keyTips.lines,
            "locators": locators.lines,
            // Written when a dialog check opened its dialog this run; otherwise the last one stands.
            "dialogs": session.dialogReport.isEmpty ? earlier.notes["dialogs"] ?? []
                : session.dialogReport.keys.sorted().flatMap { session.dialogReport[$0]! + [""] },
        ])
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            try encoder.encode(results).write(to: resultsURL, options: .atomic)
            try markdown(results, table: table, app: app).write(to: reportURL, atomically: true, encoding: .utf8)
            print("Wrote Resources/\(app.resultsResource).json and \(reportURL.lastPathComponent) in \(root.path). Run ./build.sh so the app picks the results up.")
        } catch {
            print("The results could not be written: \(error.localizedDescription)")
            return 1
        }
        let counts = Dictionary(grouping: rows, by: \.result).mapValues(\.count)
        if !rows.isEmpty {
            print("Summary: " + counts.sorted { $0.key < $1.key }.map { "\($0.value) \($0.key)" }.joined(separator: ", "))
        }
        return untouched ? 0 : 1
    }

    /// The result earned by this entry, its check and the action-running code as they all are now.
    private static func record(in results: SelfTestResults, for sequence: KeySequence, app: OfficeApp) -> SelfTestResults.Record? {
        results.record(for: sequence, check: app.checkSignature(sequence), runner: ActionRunner.version(for: sequence))
    }

    static func workbookNames(_ app: OfficeApp = .excel) -> Result<String, ActionRunner.ScriptFailure> {
        ActionRunner.runAppleScript(app.script([
            "set AppleScript's text item delimiters to \", \"",
            "return (name of \(app.fileKind)s) as text",
        ]))
    }

    /// SELFTEST.md is nothing but selftest-results.json made readable.
    static func markdown(_ results: SelfTestResults, table: SequenceTable, app: OfficeApp = .excel) -> String {
        func cell(_ text: String) -> String { text.replacingOccurrences(of: "|", with: "/").replacingOccurrences(of: "\n", with: " ") }
        let counts = Dictionary(grouping: results.records, by: \.result).mapValues(\.count)
        let run = results.notes["run"] ?? []
        var lines = ["# Self-test results", ""] + run.prefix(1) + [
            "Every action was run through the same code the keyboard uses, on a scratch workbook the test created itself. " +
                "This page is written from `Resources/selftest-results.json`, the file the app itself consults: " +
                "a sequence is only switched on if that file holds a pass for the entry exactly as it is written in `sequences.json`.",
            "",
        ] + run.dropFirst() + [
            "- Totals: " + counts.sorted { $0.key < $1.key }.map { "\($0.value) \($0.key)" }.joined(separator: ", "),
            "",
            "What the results mean: **pass** = the effect was read back from the scratch workbook, was right, was not there before the action, " +
                "and (for everything Excel can undo) Edit > Undo put the sheet back as it was. " +
                "**dialog verified** = the expected dialog, menu or edit box opened and was closed again without changing anything. " +
                "**unverified** = the action ran without an error and changed no cell, but Excel offers no way to read its effect back. " +
                "**FAIL**, **unverified** and **not run** = the sequence stays switched off.",
            "",
            "| Keys | What it does | Route | Result | Detail |",
            "|------|--------------|-------|--------|--------|",
        ]
        for sequence in table.allSequences {
            guard let record = record(in: results, for: sequence, app: app) else { continue }
            lines.append("| \(record.keys) | \(cell(sequence.name)) | \(sequence.action.route?.summary ?? "?") | \(record.result) | \(cell(record.detail)) |")
        }
        return (lines + [""] + (results.notes["locators"] ?? []) + [""] + (results.notes["keytips"] ?? []) + [""] + (results.notes["dialogs"] ?? []))
            .joined(separator: "\n") + "\n"
    }
}

@MainActor
struct Session {
    let excelPID: pid_t
    /// The Office app under test; `excelPID` and `workbook` are its pid and scratch file.
    let app: OfficeApp
    private(set) var workbook = ""
    private(set) var aborted = false
    /// Why the run stopped early, when it did; shown on every row not run after that.
    private(set) var stopReason = "an earlier dialog could not be closed"
    /// Excel refused to add a sheet to the scratch workbook: it is in the middle of something else.
    private(set) var excelIsBusy = false
    private var sheetNumber = 0
    /// The exact title of the ordinary (non-dialog) window the current check expects to open.
    private var expectedWindowTitle: String?
    /// An action ran and failed while Excel was not in front, so a dialog it opened could
    /// not be looked for. It is looked for again before anything else is done.
    private var mayHaveLeftDialogOpen = false
    /// Set by `openDialog` when the dialog in front turned out not to be the scratch
    /// workbook's: it is the user's, and is never cancelled.
    private var dialogInFrontIsNotOurs = false
    /// The app's windows recorded just before this check's own press, with the scratch
    /// document in front and no dialog open: a dialog window not among them is the test's own.
    /// Nil between checks once nothing of ours is left open, so a dialog already there when a
    /// check starts is never taken for the test's.
    private var windowsBeforePress: [AXUIElement]?
    /// The letters of each listed dialog, so that the first check to open a dialog can
    /// report whether each letter's control and badge are found in it.
    var dialogTables: [String: SequenceTable] = [:]
    /// Per dialog title: the report written the first time a check opened that dialog.
    private(set) var dialogReport: [String: [String]] = [:]
    /// The narrow-window probe's "the user is back" test. When it answers true the check
    /// stops before its next step that brings the app forward or presses anything, and the
    /// run stops. Nil for the self-test, which repeats a disturbed row instead.
    var userIsBack: (() -> Bool)?

    /// True (and the run stopped) once `userIsBack` says so.
    private mutating func stopIfUserIsBack() -> Bool {
        guard let userIsBack, userIsBack() else { return false }
        aborted = true
        stopReason = "the keyboard or mouse was used, so the run stopped at once"
        return true
    }

    init(excelPID: pid_t, app: OfficeApp = .excel) {
        self.excelPID = excelPID
        self.app = app
    }

    private func excel(_ lines: [String]) -> Result<String, ActionRunner.ScriptFailure> {
        ActionRunner.runAppleScript(app.script(lines))
    }

    mutating func createScratchWorkbook(existing: String) -> Bool {
        guard case .success(let name) = excel(["activate", "set wb to make new \(app.fileKind)", "delay 1", "return name of wb"]), !name.isEmpty else {
            print("\(app.name) could not create a new \(app.fileKind). Nothing was run.")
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
    /// action has to go first. Only a dialog of the scratch workbook's is touched
    /// (Cancel/Close), never a workbook window and never anyone else's dialog: with one of
    /// those in front, the run stops and leaves it as it is.
    private mutating func closeLeftoverDialog() {
        guard mayHaveLeftDialogOpen else { return }
        NSRunningApplication(processIdentifier: excelPID)?.activate()
        Thread.sleep(forTimeInterval: 0.5)
        switch frontDialog() {
        case .none: mayHaveLeftDialogOpen = false
        case .unknown: break
        case .foreign(let how): stopForForeignDialog(how)
        case .ours:
            _ = dismissAnything(preferring: nil)
            if case .ours = frontDialog() { mayHaveLeftDialogOpen = true } else { mayHaveLeftDialogOpen = false }
        }
    }

    enum FrontDialog {
        case none, unknown, ours
        /// A dialog that is not the scratch workbook's: the user's. `how`: why, for the message.
        case foreign(String)
    }

    /// The dialog holding Excel's focus, if any, and whether it is the scratch workbook's,
    /// decided by `ExcelAX.dialogBelongs` (a sheet by its window, a dialog window by being
    /// new since this check's press), never by its subrole alone.
    private func frontDialog() -> FrontDialog {
        switch ExcelAX.dialog(excelPID) {
        case .none: return .none
        case .unknown: return .unknown
        case .open(let dialog):
            // The ordinary window a check expects (Find & Replace) is the scratch workbook's too.
            if let expectedWindowTitle, ExcelAX.string(dialog, "AXSubrole") == "AXStandardWindow",
               ExcelAX.string(dialog, "AXTitle") == expectedWindowTitle { return .ours }
            let belongs = ExcelAX.dialogBelongs(to: workbook, excelPID, windowsBefore: windowsBeforePress)
            return belongs.belongs ? .ours : .foreign(belongs.how)
        }
    }

    /// Someone else's dialog is in front: leave it exactly as it is and stop the run, rather
    /// than carry on (every later check would have to work around, or over, that dialog).
    private mutating func stopForForeignDialog(_ how: String) {
        aborted = true
        mayHaveLeftDialogOpen = false
        stopReason = "a dialog that is not the scratch \(app.fileKind)'s is open in \(app.name) (\(how)); it was left as it is. Close it and run the self-test again"
        print("STOPPED: \(stopReason).")
    }

    /// `mayActivate` false (the narrow-window probe after the user was seen at the Mac): no
    /// leftover dialog is looked for, since that brings the app to the front.
    mutating func closeScratchWorkbook(mayActivate: Bool = true) -> Bool {
        if mayActivate { closeLeftoverDialog() }
        let quoted = ExcelScript.quoted(workbook)
        let kind = app.fileKind
        guard case .success(let left) = excel([
            "if exists \(kind) \(quoted) then close \(kind) \(quoted) saving no",
            "return (exists \(kind) \(quoted)) as text",
        ]) else { return false }
        return left == "false"
    }

    // MARK: - One sequence

    mutating func test(_ sequence: KeySequence) -> SelfTest.Row {
        // No app timer watches a drop-down or box left open in a collapsed group here (the
        // live app has one): it is let go at the end of every check, on every way out.
        defer { ExcelAX.releaseInUse() }
        func row(_ result: String, _ detail: String) -> SelfTest.Row {
            SelfTest.Row(sequence: sequence, result: result, detail: detail)
        }
        let keys = sequence.recordKey
        guard let route = sequence.action.route, route != .unavailable else {
            return row(SelfTest.notRun, sequence.reason ?? "No Mac equivalent")
        }
        guard !aborted else { return row(SelfTest.notRun, "The self-test stopped early: \(stopReason)") }
        if stopIfUserIsBack() { return row(SelfTest.notRun, stopReason) }
        let checks = Check.checks(for: app)
        guard let check = checks.all.first(where: { $0.keys.contains(keys) }) else {
            // A plain ribbon button, drop-down or box with no check of its own: the badge is
            // on that control and the action presses it, so finding it exactly once is the test.
            if case .ribbon(let tab, let control, let role, let use) = route {
                if case .chooseItem = use { return row(SelfTest.notRun, "No check has been written for this drop-down item") }
                guard waitUntilScratchHasFocus() else { return row(SelfTest.notRun, "The scratch workbook was not in front") }
                do {
                    let hit = try ExcelAX.findRibbonControl(excelPID, tab: tab, control: control, role: role)
                    guard let group = hit.group else {
                        return row(SelfTestResults.located, "\"\(control)\" found exactly once on the \(tab) tab; not pressed")
                    }
                    ExcelAX.closeGroup(group)
                    return row(SelfTestResults.located, "\"\(control)\" found exactly once in the collapsed \(group.name) group on the \(tab) tab; not pressed")
                } catch {
                    return row(SelfTest.failed, (error as? AXFailure)?.message ?? "\(error)")
                }
            }
            return row(SelfTest.notRun, "No check has been written for this sequence")
        }
        let first = run(check, of: sequence, route: route)
        guard first.result != SelfTest.failed, let offCheck = checks.off.first(where: { $0.keys.contains(keys) }) else {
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
        if stopIfUserIsBack() { return row(SelfTest.notRun, stopReason) }
        closeLeftoverDialog()
        guard !aborted else { return row(SelfTest.notRun, "The self-test stopped early: \(stopReason)") }
        // Nothing of ours is left open: whatever dialog shows from here on, until this check's
        // press, was not opened by the test.
        if !mayHaveLeftDialogOpen { windowsBeforePress = nil }
        sheetNumber += 1
        let sheet = "T\(sheetNumber)"
        let wb = ExcelScript.quoted(workbook)
        // The sheet may be gone by the time the result is read (Delete sheet), hence the try.
        let bind: [String] = switch app {
        case .excel: ["set wb to workbook \(wb)", "try", "set ws to worksheet \"\(sheet)\" of wb", "end try"]
        case .word: ["set doc to document \(wb)"]
        case .powerpoint: ["set pres to presentation \(wb)", "set sld to slide (count of slides of pres) of pres"]
        }
        let expected = check.expect.replacingOccurrences(of: "$SHEET", with: sheet)
        // An effect is only claimed when something is read back after the action went through.
        let effectChecked = !check.read.isEmpty && (check.opens == nil || check.opens?.confirm != nil) && check.unverifiable == nil

        // Prepare: bring the scratch workbook to the front, refuse to go on if it is not,
        // and seed a fresh sheet. Everything is addressed to the scratch workbook by name.
        // The script ends by reading the sheet the way the result will be read.
        let prepare: [String] = switch app {
        case .excel: [
            "activate",
            "activate object window 1 of workbook \(wb)",
            "if name of active workbook is not \(wb) then error \"\(ExcelScript.wrongWorkbookMarker)\"",
            "set wb to workbook \(wb)",
            "set ws to make new worksheet at end of wb",
            "set name of ws to \"\(sheet)\"",
            // `ws` still points at the sheet by its old name; point it at the new one.
            "set ws to worksheet \"\(sheet)\" of wb",
        ]
        // An empty document each time; the check's setup types and selects what it needs.
        case .word: [
            "activate",
            "if name of active document is not \(wb) then error \"\(ExcelScript.wrongWorkbookMarker)\"",
            "set doc to document \(wb)",
            "set content of text object of doc to \"\"",
        ]
        // A fresh title-and-content slide at the end of the scratch presentation each time.
        case .powerpoint: [
            "activate",
            "if name of active presentation is not \(wb) then error \"\(ExcelScript.wrongWorkbookMarker)\"",
            "set pres to presentation \(wb)",
            "set sld to make new slide at end of pres with properties {layout:slide layout text slide}",
            "set sld to slide (count of slides of pres) of pres",
        ]
        }
        if stopIfUserIsBack() { return row(SelfTest.notRun, stopReason) }
        let setup = excel(prepare + check.setup + (check.read.isEmpty ? ["return \"\""] : check.read))
        let before: String
        switch setup {
        case .success(let read):
            before = read
        case .failure(let failure):
            // Excel refuses scripts while a cell of the scratch sheet is being edited or a
            // dialog is open (a stray key press or click can cause either). Clear that for the next try.
            if scratchOrItsDialogHasFocus(), !dismissAnything(preferring: nil) { mayHaveLeftDialogOpen = true }
            if case .foreign(let how) = frontDialog() { stopForForeignDialog(how) }
            // Excel answers "Parameter error" to everything while a cell is being edited
            // anywhere in it: somebody is working in Excel, and the test has to get out of the way.
            if failure.message.contains("(-50)") { excelIsBusy = true }
            return row(SelfTest.failed, "Setting up the test sheet failed: \(failure.message)")
        }
        if effectChecked, before == expected {
            return row(SelfTest.failed, "This check proves nothing: the sheet already read \"\(before)\" before the action")
        }
        guard waitUntilScratchHasFocus() else {
            return row(SelfTest.failed, "The scratch workbook was not the window in front, so the action was not run")
        }
        if app == .powerpoint, !selectSlideText(shape: check.selectShape ?? 2) {
            return row(SelfTest.failed, "The text of shape \(check.selectShape ?? 2) on the test slide could not be selected")
        }
        // The scratch document is in front with no dialog open: any dialog window that is
        // not in this list afterwards was opened by the press below.
        windowsBeforePress = ExcelAX.windows(excelPID)

        if case .ribbon(let tab, _, _, _) = route {
            // Start from another tab, so the action has to find its own way to the right one.
            _ = try? ExcelAX.selectRibbonTab(excelPID, tab: app.otherTab(than: tab))
            Thread.sleep(forTimeInterval: 0.3)
        }
        if case .dialog(let title, let press, let marker) = route {
            // The letters of an open dialog: the dialog is opened on the scratch workbook
            // first, the way the user would have it open, and the option must not be on yet.
            guard let opener = check.dialogOpenedBy else {
                return row(SelfTest.failed, "This check for a dialog's letter names no menu path that opens the dialog")
            }
            if let problem = openDialog(title, by: opener, preset: check.dialogPreset, press: press, marker: marker, mustSwitchOn: check.opens?.selected != nil) {
                // Cancel only what is the scratch workbook's; a dialog of the user's stays open.
                if dialogInFrontIsNotOurs, case .foreign(let how) = frontDialog() {
                    stopForForeignDialog(how)
                    return row(SelfTest.failed, problem + "; it was left open and the run stopped")
                }
                guard scratchOrItsDialogHasFocus() else {
                    mayHaveLeftDialogOpen = true
                    return row(SelfTest.failed, problem + "; nothing was closed, as what is in front may not be the scratch workbook's")
                }
                if !dismissAnything(preferring: nil) { aborted = true }
                return row(SelfTest.failed, problem)
            }
        }
        expectedWindowTitle = check.opens?.standardWindow == true ? check.opens?.showing : nil
        defer { expectedWindowTitle = nil }
        // Under the time limits a key press gets, so a pass here is a pass at the keyboard's pace.
        ActionRunner.lastScratchCheck.withLock { $0 = "" }
        if stopIfUserIsBack() { return row(SelfTest.notRun, stopReason) }
        let outcome = ActionRunner.perform(route, excelPID: excelPID, gate: .timedLikeTheKeyboard(), requireWorkbook: workbook, windowsBefore: windowsBeforePress)
        if let why = outcome.problem {
            // If the scratch workbook lost the front, whatever is open now is the user's: leave it alone.
            guard scratchOrItsDialogHasFocus() else {
                if case .foreign(let how) = frontDialog() {
                    stopForForeignDialog(how)
                    return row(SelfTest.failed, "The action reported: \(why); a dialog that is not the scratch workbook's is in front, left as it is")
                }
                mayHaveLeftDialogOpen = true
                return row(SelfTest.failed, "The action reported: \(why); the scratch workbook is no longer in front")
            }
            let opened = describeOpen()
            cancelRibbonMenus()
            if !dismissAnything(preferring: nil) { aborted = true }
            return row(SelfTest.failed, "The action reported: \(why)" + (opened.map { ". Open afterwards: \($0)" } ?? ""))
        }

        var notes: [String] = []
        if case .dialog = route {
            // Which way the dialog was tied to the scratch workbook (its sheet's parent, or the main window).
            let how = ActionRunner.lastScratchCheck.withLock { $0 }
            if !how.isEmpty { notes.append("dialog belongs to the scratch workbook (\(how))") }
        }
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
        } else if waitForOpen(timeout: 0.4) != nil, let unexpected = stillOpenAfterAMoment() {
            if !dismissAnything(preferring: nil) { aborted = true }
            return row(SelfTest.failed, "Something unexpected opened and stayed open: \(unexpected)")
        } else {
            // As on Windows, typing straight after a command must still go to the worksheet.
            let focus = focusedElement().flatMap { ExcelAX.string($0, "AXRole") } ?? "nothing"
            guard app.documentFocusRoles.contains(focus) else {
                return row(SelfTest.failed, "The keyboard focus left the \(app == .excel ? "worksheet" : app.fileKind) (it is on \(focus))")
            }
        }

        if !check.read.isEmpty {
            switch excel(bind + check.read) {
            case .failure(let failure):
                return row(SelfTest.failed, "Reading the result back failed: \(failure.message)")
            case .success(let actual) where actual != expected:
                return row(SelfTest.failed, "Read back \"\(actual)\", expected \"\(expected)\" (before the action: \"\(before)\")")
            case .success(let actual):
                notes.append("read back \"\(actual)\" (before: \"\(before)\")")
            }
        }
        if let unverifiable = check.unverifiable {
            return row(SelfTest.unverified, (["ran without an error", unverifiable] + notes).joined(separator: "; "))
        }
        guard effectChecked else { return row(SelfTest.dialogVerified, notes.joined(separator: "; ")) }

        // What goes through the menu bar or the ribbon must be undoable like a command typed by hand.
        if case .builtIn = route {
            notes.append("a view setting: not on Excel's undo list (nor is it on Windows)")
        } else if let why = check.cannotUndo {
            notes.append("no undo: \(why) (the Edit menu shows \"\(ExcelAX.undoMenuTitle(excelPID) ?? "?")\")")
        } else {
            // Undo is pressed in the scratch workbook or not at all.
            if stopIfUserIsBack() { return row(SelfTest.notRun, "It ran; undo was not tried: \(stopReason)") }
            guard waitUntilScratchHasFocus() else {
                let window = ExcelAX.focusedWindow(excelPID)
                let front = "Excel in front: \(ExcelAX.isFrontmost(excelPID)), focused window: \(window.flatMap { ExcelAX.string($0, "AXTitle") } ?? "none")"
                return row(SelfTest.failed, "It worked, but the scratch workbook was then not plainly in front, so undo was not tried (\(front), open: \(describeOpen() ?? "nothing"))")
            }
            let undone: String
            do {
                undone = try ExcelAX.pressUndo(excelPID)
            } catch {
                return row(SelfTest.failed, "It worked, but cannot be undone: \((error as? AXFailure)?.message ?? "\(error)")")
            }
            Thread.sleep(forTimeInterval: 0.3)
            switch excel(bind + check.read) {
            case .success(before):
                notes.append("\"\(undone)\" put the sheet back")
            case .success(let afterUndo):
                return row(SelfTest.failed, "It worked, but \"\(undone)\" did not put the sheet back: it reads \"\(afterUndo)\", before the action \"\(before)\"")
            case .failure(let failure):
                return row(SelfTest.failed, "It worked, but reading the sheet after \"\(undone)\" failed: \(failure.message)")
            }
        }
        return row(SelfTest.passed, notes.joined(separator: "; "))
    }

    /// Opens the dialog titled `title` through the menu bar for a dialog letter's check and
    /// waits for it. `preset`: a radio button or checkbox pressed first, so an option that
    /// is on by default is off. `mustSwitchOn`: the option `press` must not be on before
    /// the action, or the check would prove nothing. Nil when all is ready, else why not.
    private mutating func openDialog(_ title: String, by path: [String], preset: String?, press: String, marker: String?, mustSwitchOn: Bool) -> String? {
        dialogInFrontIsNotOurs = false
        do {
            try ExcelAX.pressMenu(excelPID, path: path, gate: .timedLikeTheKeyboard())
        } catch {
            return "Opening the \(title) dialog with \(path.joined(separator: " > ")) failed: \((error as? AXFailure)?.message ?? "\(error)")"
        }
        let options: Set<String> = ["AXRadioButton", "AXCheckBox"]
        let deadline = Date().addingTimeInterval(4)
        var dialog: AXUIElement?
        repeat {
            if case .open(let open) = ExcelAX.dialog(excelPID), ExcelAX.string(open, "AXTitle") == title {
                dialog = open
                break
            }
            Thread.sleep(forTimeInterval: 0.05)
        } while Date() < deadline
        guard let dialog else { return "The \(title) dialog did not open (open now: \(describeOpen() ?? "nothing"))" }
        // Nothing in it is touched (not even the preset) unless it is the scratch workbook's:
        // a "Paste Special" of the user's own is left exactly as it is.
        let belongs = ExcelAX.dialogBelongs(to: workbook, excelPID, windowsBefore: windowsBeforePress)
        guard belongs.belongs else {
            dialogInFrontIsNotOurs = true
            return "The \(title) dialog in front is not the scratch workbook's (\(belongs.how)), so nothing in it was touched"
        }
        // Let the dialog finish drawing its contents before reading them.
        Thread.sleep(forTimeInterval: 0.25)
        if dialogReport[title] == nil, let letters = dialogTables[title] {
            dialogReport[title] = reportDialog(title, letters: letters)
            print(dialogReport[title]?.last ?? "")
        }
        // The badge read the app does in Alt mode must work for this letter too: it ends the
        // session when it cannot confirm the marker, and no badge goes on a control it does
        // not find exactly once. A row passes only if that read would work.
        switch ExcelAX.dialogSnapshot(excelPID, title: title, marker: marker, within: HintTiming.ribbonReadAllowance) {
        case .unreadable:
            return "The badge read of the \(title) dialog did not finish within \(HintTiming.ribbonReadAllowance) s, so the app would end the letters there"
        case .wrongDialog:
            return "The badge read of the \(title) dialog did not find its marker \"\(marker ?? "")\", so the app would end the letters there"
        case .read(let snapshot):
            let count = snapshot.elements.count { $0.title == press }
            guard count == 1 else {
                return "The badge read of the \(title) dialog found \"\(press)\" \(count) times, not exactly once"
            }
        }
        if let preset {
            let found = ExcelAX.matches(title: preset, roles: options, under: dialog)
            guard found.count == 1 else { return "The \(title) dialog has \(found.count) options called \"\(preset)\", so the check could not set it up" }
            try? ExcelAX.perform("AXPress", on: found[0])
            Thread.sleep(forTimeInterval: 0.15)
        }
        if mustSwitchOn {
            let target = ExcelAX.matches(title: press, roles: options, under: dialog)
            if target.count == 1, (ExcelAX.attribute(target[0], "AXValue") as? NSNumber)?.intValue == 1 {
                return "This check proves nothing: \"\(press)\" was already on in the \(title) dialog before the action"
            }
        }
        return nil
    }

    /// For the dialog just opened, before anything in it is touched: whether each of its
    /// letters' controls is found exactly once and where its badge goes, read exactly the
    /// way the live badges read it (same allowance). Wrong title guesses show up as "NOT
    /// FOUND", next to the list of the titles the dialog really has.
    private func reportDialog(_ title: String, letters: SequenceTable) -> [String] {
        var lines = [
            "## Letters in the \(title) dialog",
            "",
            "Read from the real dialog, opened on the scratch workbook by a dialog check, before anything in it was pressed, " +
                "the way the live badges read it (within \(HintTiming.ribbonReadAllowance) s). A letter presses only a control found exactly once.",
            "",
        ]
        let snapshot: ExcelAX.RibbonSnapshot
        switch ExcelAX.dialogSnapshot(excelPID, title: title, marker: letters.dialogMarker, within: HintTiming.ribbonReadAllowance) {
        case .read(let read): snapshot = read
        case .unreadable:
            return lines + ["\(title) letters: the dialog could not be read within the allowance; no badge would show."]
        case .wrongDialog:
            return lines + ["\(title) letters: the dialog in front lacks the marker \"\(letters.dialogMarker ?? "")\" (or has another title), so the app would refuse Alt mode in it. Controls: \(describeOpen() ?? "?")."]
        }
        lines += ["| Letter | Presses | Found | Badge |", "|--------|---------|-------|-------|"]
        var found = 0
        for sequence in letters.sequences {
            guard case .dialog(_, let press, _)? = sequence.action.route else { continue }
            let count = snapshot.elements.count { $0.title == press }
            if count == 1 { found += 1 }
            let item = HintItem(key: sequence.keys.joined(), label: sequence.name, kind: .command)
            let badge = KeyTipLayout.place(items: [item], after: [], table: letters, elements: snapshot.elements, visible: snapshot.window).badges.first
            let where_ = badge.map { "at \(Int($0.anchor.x)),\(Int($0.anchor.y))" } ?? "none (listed in the panel)"
            lines.append("| \(sequence.recordKey) | \(press) | \(count == 1 ? "exactly once" : count == 0 ? "NOT FOUND" : "\(count) matches") | \(where_) |")
        }
        var titles: [String] = []
        for element in snapshot.elements where !titles.contains(element.title) { titles.append(element.title) }
        let summary = "\(title) letters: \(found) of \(letters.sequences.count) controls found exactly once in the dialog"
        return lines + ["", "Controls the dialog has (radio buttons, checkboxes, buttons): " + titles.joined(separator: ", "), "", summary + "."]
    }

    /// PowerPoint cannot select by script: the slide editor gets the focus, Tab selects
    /// shape after shape, Return starts editing its text and Cmd-A selects all of it. The
    /// keys go to PowerPoint only. True when PowerPoint then reports a text selection.
    private func selectSlideText(shape: Int) -> Bool {
        guard let window = ExcelAX.focusedWindow(excelPID) else { return false }
        var level = [window]
        var editor: AXUIElement?
        for _ in 0..<9 where editor == nil {
            level = level.flatMap(ExcelAX.children).filter { ExcelAX.string($0, "AXRole") != "AXTabGroup" }
            editor = level.first { ExcelAX.string($0, "AXRole") == "AXLayoutArea" && (ExcelAX.string($0, "AXDescription") ?? "").hasPrefix("Slide Editor Pane") }
        }
        guard let editor, AXUIElementSetAttributeValue(editor, "AXFocused" as CFString, kCFBooleanTrue) == .success else { return false }
        Thread.sleep(forTimeInterval: 0.3)
        guard shape > 0 else { return true }
        func key(_ code: CGKeyCode, _ flags: CGEventFlags = []) {
            for down in [true, false] {
                let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)
                event?.flags = flags
                event?.postToPid(excelPID)
                usleep(40_000)
            }
            usleep(250_000)
        }
        for _ in 0..<shape { key(48) }   // Tab
        key(36)                          // Return
        key(0, .maskCommand)             // Cmd-A
        let kind = try? ActionRunner.runAppleScript(app.script(["return (selection type of selection of document window 1) as text"])).get()
        return kind == "text" || kind == "selection type text"
    }

    private func waitUntilScratchHasFocus() -> Bool {
        let deadline = Date().addingTimeInterval(2)
        repeat {
            if ExcelAX.isFrontmost(excelPID), let window = ExcelAX.focusedWindow(excelPID),
               ExcelAX.string(window, "AXTitle") == workbook, ExcelAX.string(window, "AXSubrole") == "AXStandardWindow",
               case .none = ExcelAX.dialog(excelPID) {
                return true
            }
            Thread.sleep(forTimeInterval: 0.05)
        } while Date() < deadline
        return false
    }

    /// True when Excel is in front and either the scratch window or a dialog has the focus.
    /// The scratch workbook's window, or a dialog of the scratch workbook's (by
    /// `ExcelAX.dialogBelongs`, not by subrole), or the window the check expects, has the focus.
    private func scratchOrItsDialogHasFocus() -> Bool {
        guard ExcelAX.isFrontmost(excelPID), let window = ExcelAX.focusedWindow(excelPID) else { return false }
        if ExcelAX.string(window, "AXSubrole") == "AXStandardWindow" {
            let title = ExcelAX.string(window, "AXTitle")
            return title == workbook || (expectedWindowTitle != nil && title == expectedWindowTitle)
        }
        return ExcelAX.dialogBelongs(to: workbook, excelPID, windowsBefore: windowsBeforePress).belongs
    }

    /// What the action opened: a dialog, a sheet on the scratch window, or the ordinary
    /// window the check expects (Find & Replace is one). Any other ordinary window is a
    /// workbook of the user's and is never treated as something to close.
    private func openWindow() -> AXUIElement? {
        guard let window = ExcelAX.focusedWindow(excelPID) else { return nil }
        if ExcelAX.string(window, "AXSubrole") != "AXStandardWindow" { return window }
        let title = ExcelAX.string(window, "AXTitle") ?? ""
        if title == workbook { return ExcelAX.children(window).first { ExcelAX.string($0, "AXRole") == "AXSheet" } }
        if let expectedWindowTitle, title == expectedWindowTitle { return window }
        return nil
    }

    // MARK: - Dialogs, menus, edit boxes

    private static let textRoles: Set<String> = ["AXTextField", "AXTextArea", "AXComboBox"]

    private func focusedElement() -> AXUIElement? {
        ExcelAX.element(ExcelAX.attribute(ExcelAX.application(excelPID), "AXFocusedUIElement"))
    }

    /// A drop-down opened from the ribbon: either a menu or popover holding the keyboard
    /// focus (the colour pickers), or a plain menu inside its ribbon button, which does not
    /// take the focus (Borders, Accounting). Only the scratch window's ribbon is searched.
    private func openPopup() -> AXUIElement? {
        var element = focusedElement()
        for _ in 0..<6 {
            guard let current = element else { break }
            if ["AXMenu", "AXPopover"].contains(ExcelAX.string(current, "AXRole") ?? "") { return current }
            element = ExcelAX.element(ExcelAX.attribute(current, "AXParent"))
        }
        guard let window = ExcelAX.focusedWindow(excelPID), ExcelAX.string(window, "AXTitle") == workbook,
              let ribbon = ExcelAX.children(window).first(where: { ExcelAX.string($0, "AXRole") == "AXTabGroup" }) else { return nil }
        var level = [ribbon]
        for _ in 0..<5 {
            level = level.flatMap(ExcelAX.children)
            if let menu = level.first(where: { ExcelAX.string($0, "AXRole") == "AXMenu" && isOnScreen($0) }) { return menu }
        }
        return nil
    }

    /// Excel keeps a closed drop-down's menu in its ribbon button, items, frames and all,
    /// and still answers for them. It is open only if the window server is really showing
    /// a menu window of Excel's where the first item says it is.
    private func isOnScreen(_ menu: AXUIElement) -> Bool {
        guard let item = ExcelAX.children(menu).first, let value = ExcelAX.attribute(item, "AXFrame"),
              CFGetTypeID(value as CFTypeRef) == AXValueGetTypeID() else { return false }
        var frame = CGRect.zero
        AXValueGetValue(value as! AXValue, .cgRect, &frame)
        guard frame.width > 2, frame.height > 2 else { return false }
        let middle = CGPoint(x: frame.midX, y: frame.midY)
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[CFString: Any]] ?? []
        return windows.contains { window in
            // Menus and pop-ups sit in layers above ordinary windows (layer 0). Excel also
            // keeps an invisible strip over the menu bar, where a closed menu's items claim to be.
            guard window[kCGWindowOwnerPID] as? pid_t == excelPID, (window[kCGWindowLayer] as? Int ?? 0) > 0,
                  (window[kCGWindowAlpha] as? Double ?? 0) > 0,
                  let bounds = window[kCGWindowBounds] as? NSDictionary, let rect = CGRect(dictionaryRepresentation: bounds) else { return false }
            return rect.contains(middle)
        }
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
            return "\(role) \"\(title)\" showing: \(texts(in: dialog).prefix(30).joined(separator: ", "))"
        }
        if let popup = openPopup() {
            return "drop-down showing: \(texts(in: popup).prefix(30).joined(separator: ", "))"
        }
        if isEditingText() { return "an edit box has the keyboard" }
        return nil
    }

    /// The drop-down an action has just chosen from is still fading out for a moment after
    /// the choice; only what is open once that moment has passed was left open.
    private func stillOpenAfterAMoment() -> String? {
        Thread.sleep(forTimeInterval: 0.8)
        return describeOpen()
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
                    // The title must be exactly the expected one: "Go To" is not "Go To Special".
                    let title = ExcelAX.string(dialog, "AXTitle") ?? ""
                    guard title == opens.showing else {
                        return fail("A dialog opened but not the expected one (\"\(opens.showing)\"): \(describeOpen() ?? "")")
                    }
                    if let selected = opens.selected {
                        // Options and tabs only: a button may carry the same word ("Replace").
                        let controls = ExcelAX.matches(title: selected, roles: ["AXRadioButton", "AXCheckBox"], under: dialog)
                        guard controls.count == 1, (ExcelAX.attribute(controls[0], "AXValue") as? NSNumber)?.intValue == 1 else {
                            return fail("\"\(title)\" opened but \"\(selected)\" was not the one thing selected in it: \(describeOpen() ?? "")")
                        }
                        return .success("\"\(title)\" opened with \"\(selected)\" selected")
                    }
                    return .success("\"\(title)\" opened")
                }
            case .popup:
                if let popup = openPopup() {
                    let shown = texts(in: popup)
                    guard shown.contains(opens.showing) else {
                        return fail("A drop-down opened but without \"\(opens.showing)\": \(shown.prefix(30).joined(separator: ", "))")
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
    /// Only ever acts while the scratch workbook or a dialog of its own is in front: with
    /// anyone else's dialog there, it presses nothing, stops the run and returns false.
    private mutating func dismissAnything(preferring button: String?) -> Bool {
        for attempt in 0..<5 {
            if nothingIsOpen() {
                // Give a second dialog (e.g. the one behind Go To Special) a moment to come back.
                Thread.sleep(forTimeInterval: 0.2)
                if nothingIsOpen() { return true }
            }
            if case .foreign(let how) = frontDialog() {
                stopForForeignDialog(how)
                return false
            }
            guard scratchOrItsDialogHasFocus() else { return false }
            let titles = (attempt == 0 ? [button].compactMap { $0 } : []) + ["Cancel", "Close", "Done"]
            if let dialog = openWindow(),
               let target = titles.lazy.compactMap({ ExcelAX.find(title: $0, roles: ["AXButton"], under: dialog) }).first {
                try? ExcelAX.perform("AXPress", on: target)
            } else if let dialog = openWindow(), ExcelAX.string(dialog, "AXSubrole") != "AXStandardWindow",
                      let close = ExcelAX.element(ExcelAX.attribute(dialog, "AXCloseButton")) {
                // A dialog window of ours with no Cancel/Close/Done button: its close button.
                try? ExcelAX.perform("AXPress", on: close)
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

    /// How long each tab's reading took, for the report.
    private static var readTimes: [String] = []

    /// Reads the real ribbon once per tab that any badge or ribbon action uses.
    func ribbonSnapshots(table: SequenceTable) -> [String: ExcelAX.RibbonSnapshot] {
        guard waitUntilScratchHasFocus() else { return [:] }
        var tabs: [String] = []
        for sequence in table.sequences {
            if let tab = sequence.tips.first, !tab.isEmpty, !tabs.contains(tab) { tabs.append(tab) }
            if case .ribbon(let tab, _, _, _)? = sequence.action.route, !tabs.contains(tab) { tabs.append(tab) }
        }
        var snapshots: [String: ExcelAX.RibbonSnapshot] = [:]
        Self.readTimes = []
        for tab in tabs {
            // Exactly the reading the live hints do, tab switch included, in the time they get.
            let started = Date()
            snapshots[tab] = ExcelAX.ribbonSnapshot(excelPID, showing: tab, within: HintTiming.ribbonReadAllowance)
            Self.readTimes.append("\(tab) \(String(format: "%.2f", Date().timeIntervalSince(started))) s\(snapshots[tab] == nil ? " (NOT READ in time)" : "")")
        }
        _ = ExcelAX.ribbonSnapshot(excelPID, showing: "Home", within: 2)
        return snapshots
    }

    /// Reports for every key that has a ribbon home whether its control was found and
    /// where. Keys not found are the ones the floating panel has to show.
    func keyTipReport(table: SequenceTable, snapshots: [String: ExcelAX.RibbonSnapshot]) -> (summary: String, lines: [String]) {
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
        var found = 0
        for path in paths {
            guard let anchor = table.tipAnchor(for: path) else { continue }
            let snapshot = snapshots[anchor.tab]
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
                result = snapshot == nil ? "NOT FOUND: the ribbon could not be read" : "NOT FOUND (or not exactly one match) on the ribbon"
            }
            lines.append("| \(path.joined(separator: " ")) | \(target) | \(result) |")
        }
        let summary = "KeyTips: \(found) of \(paths.count) badge positions found on the ribbon; the other \(paths.count - found) fall back to the floating panel"
        let times = "Each tab was shown and read the way the live hints do it, within their \(HintTiming.ribbonReadAllowance) s allowance. Measured: \(Self.readTimes.joined(separator: ", "))."
        return (summary, lines + ["", summary + ".", "", times])
    }

    /// Checks, without pressing anything, that every menu path and ribbon control named in
    /// the sequence file matches exactly one thing in Excel as it is now.
    func locatorReport(table: SequenceTable, snapshots: [String: ExcelAX.RibbonSnapshot]) -> (summary: String, lines: [String]) {
        var problems: [String] = []
        var checked = 0
        for sequence in table.sequences {
            let keys = sequence.keys.joined(separator: " ")
            switch sequence.action.route {
            case .menu(let path, _)?:
                checked += 1
                do {
                    _ = try ExcelAX.menuItem(excelPID, path: path)
                } catch {
                    problems.append("| \(keys) | \(path.joined(separator: " > ")) | \((error as? AXFailure)?.message ?? "\(error)") |")
                }
            case .ribbon(let tab, let control, let role, _)?:
                checked += 1
                let roles: Set<String> = role.map { [$0] } ?? ExcelAX.pressableRoles.union(["AXMenuButton", "AXComboBox", "AXPopUpButton", "AXIncrementor", "AXTextField"])
                let name = RibbonControlName(control)
                let count = snapshots[tab]?.elements.count {
                    !$0.isTab && $0.tab == tab && roles.contains($0.role) && name.matches(title: $0.title, description: $0.description, help: $0.help)
                }
                if count != 1 {
                    problems.append("| \(keys) | \(control) (\(tab) tab) | \(count.map { "\($0) matches" } ?? "the tab could not be read") |")
                }
            default:
                break
            }
        }
        let summary = "Locators: \(checked - problems.count) of \(checked) menu paths and ribbon controls match exactly one thing in Excel"
        var lines = [
            "## Locators",
            "",
            "Every menu path and ribbon control named in `sequences.json`, looked up in Excel without pressing anything. " +
                "An action is only ever sent to something that matches exactly once; with no match or several, nothing is pressed. " +
                "(Options inside dialogs and items inside drop-downs are held to the same rule when the action runs.)",
            "",
            summary + ".",
        ]
        if !problems.isEmpty {
            lines += ["", "| Keys | Looks for | Problem |", "|------|-----------|---------|"] + problems
        }
        return (summary, lines)
    }

    // MARK: - Hint panel

    /// Shows the real hint panel over Excel and checks that Excel keeps the keyboard.
    func checkHintPanel(table: SequenceTable) -> String {
        _ = excel(app == .excel ? ["activate", "activate object window 1 of workbook \(ExcelScript.quoted(workbook))"] : ["activate"])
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
