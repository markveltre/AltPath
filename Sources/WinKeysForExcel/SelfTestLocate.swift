import AppKit
import WinKeysCore

extension SelfTest {
    /// `Altitude --locate word|powerpoint [keys ...]`: for Word and PowerPoint, which have
    /// no written checks yet. Opens a blank scratch document, and for every plain ribbon
    /// route (press, open the drop-down, focus the box) looks the control up the way the
    /// keyboard would, without pressing it. Found exactly once is a "located" pass, which
    /// is what switches the sequence on. Everything else stays off ("not run") until it has
    /// a check. The scratch document is closed without saving; nothing else is touched.
    static func locate(_ app: OfficeApp, onlyKeys: [String]) -> Int32 {
        guard app != .excel else {
            print("Excel has the full self-test: --self-test.")
            return 2
        }
        guard let root = projectRoot() else {
            print("The check only runs from inside the project folder (dist/ or .build/). Nothing was run.")
            return 2
        }
        let sequencesURL = root.appendingPathComponent("Resources/\(app.sequencesResource).json")
        let resultsURL = root.appendingPathComponent("Resources/\(app.resultsResource).json")
        let table: SequenceTable
        do {
            let data = try Data(contentsOf: sequencesURL)
            if (Bundle.main.url(forResource: app.sequencesResource, withExtension: "json").flatMap { try? Data(contentsOf: $0) }) != data {
                print("This app was built from a different \(sequencesURL.lastPathComponent). Run ./build.sh first. Nothing was run.")
                return 2
            }
            table = try SequenceTable(jsonData: data)
        } catch {
            print("\(sequencesURL.lastPathComponent) could not be loaded: \(error)")
            return 2
        }
        let earlier = (try? Data(contentsOf: resultsURL)).flatMap { try? JSONDecoder().decode(SelfTestResults.self, from: $0) } ?? SelfTestResults()
        let filters = onlyKeys.map { $0.uppercased() }
        func wanted(_ sequence: KeySequence) -> Bool {
            let keys = sequence.keys.joined(separator: " ")
            return filters.isEmpty || filters.contains { keys == $0 || keys.hasPrefix($0 + " ") }
        }

        guard waitUntilMacIsLeftAlone() else {
            print("The Mac stayed in use. Nothing was run.")
            return 2
        }
        let listScript = app == .word ? "get name of documents" : "get name of presentations"
        let before = (try? ActionRunner.runAppleScript("tell application \"\(app.scriptName)\" to \(listScript)").get()) ?? "?"
        let makeKind = app == .word ? "document" : "presentation"
        guard case .success(let scratch) = ActionRunner.runAppleScript("""
            tell application "\(app.scriptName)"
                activate
                set d to make new \(makeKind)
                delay 2
                return name of d
            end tell
            """, hardTimeout: 30), !scratch.isEmpty,
            let process = NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleID).first else {
            print("\(app.name) did not make a scratch \(makeKind). Nothing was run.")
            return 2
        }
        let pid = process.processIdentifier
        print("Open before: \(before). Scratch \(makeKind): \(scratch)")

        /// The scratch document in front, so nothing found or read belongs to another window.
        func scratchInFront() -> Bool {
            for _ in 0..<40 {
                if ExcelAX.isFrontmost(pid), let window = ExcelAX.focusedWindow(pid),
                   (ExcelAX.string(window, "AXTitle") ?? "").hasPrefix(scratch) { return true }
                process.activate()
                Thread.sleep(forTimeInterval: 0.25)
            }
            return false
        }

        var rows: [String: (String, String)] = [:]
        // The first tab pressed sometimes shows no controls: press another one first.
        if scratchInFront() { _ = try? ExcelAX.ribbonControl(pid, tab: "Insert", control: "\u{0}", role: nil) }
        for sequence in table.sequences where wanted(sequence) {
            guard case .ribbon(let tab, let control, let role, let use)? = sequence.action.route else { continue }
            if case .chooseItem = use { continue }
            guard scratchInFront() else {
                rows[sequence.keys.joined(separator: " ")] = (notRun, "The scratch \(makeKind) was not in front")
                continue
            }
            do {
                _ = try ExcelAX.ribbonControl(pid, tab: tab, control: control, role: role)
                rows[sequence.keys.joined(separator: " ")] = (SelfTestResults.located, "\"\(control)\" found exactly once on the \(tab) tab; not pressed")
            } catch {
                rows[sequence.keys.joined(separator: " ")] = (failed, (error as? AXFailure)?.message ?? "\(error)")
            }
            print("\(sequence.keys.joined(separator: " ")) \(sequence.name): \(rows[sequence.keys.joined(separator: " ")]!.0)")
        }

        let closeKind = app == .word ? "document" : "presentation"
        _ = ActionRunner.runAppleScript("tell application \"\(app.scriptName)\" to close \(closeKind) \"\(scratch)\" saving no", hardTimeout: 15)
        let after = (try? ActionRunner.runAppleScript("tell application \"\(app.scriptName)\" to \(listScript)").get()) ?? "?"
        let untouched = after == before
        print(untouched ? "The scratch \(makeKind) is closed (not saved)." : "ATTENTION: open \(makeKind)s before: \(before), after: \(after). Close \(scratch) without saving.")

        let records = table.sequences.map { sequence -> SelfTestResults.Record in
            let check = app.checkSignature(sequence), runner = ActionRunner.version(for: sequence)
            func record(_ result: String, _ detail: String) -> SelfTestResults.Record {
                SelfTestResults.Record(
                    keys: sequence.keys.joined(separator: " "), fingerprint: sequence.fingerprint(check: check, runner: runner),
                    check: check, runner: runner, result: result, detail: detail)
            }
            if let row = rows[sequence.keys.joined(separator: " ")] { return record(row.0, row.1) }
            let fingerprint = sequence.fingerprint(check: check, runner: runner)
            if let old = earlier.records.first(where: { $0.keys == sequence.keys.joined(separator: " ") && $0.fingerprint == fingerprint }) {
                return old
            }
            return record(notRun, sequence.action.route == .unavailable || sequence.action.route == nil
                ? (sequence.reason ?? "No Mac equivalent") : "No check has been written for this sequence yet")
        }
        let version = (try? ActionRunner.runAppleScript("tell application \"\(app.scriptName)\" to get version").get()) ?? "unknown"
        let results = SelfTestResults(records: records, notes: ["run": [
            "Last written by `Altitude --locate \(app.rawValue)` on \(Date().formatted(date: .abbreviated, time: .shortened)), \(app.name) \(version).",
            "- Scratch \(makeKind): \(scratch); \(untouched ? "closed without saving, open \(makeKind)s unchanged" : "ATTENTION: open \(makeKind)s changed")",
        ]])
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            try encoder.encode(results).write(to: resultsURL, options: .atomic)
            let report = root.appendingPathComponent("SELFTEST-\(app.rawValue).md")
            try markdown(results, table: table).write(to: report, atomically: true, encoding: .utf8)
            print("Wrote \(resultsURL.lastPathComponent) and \(report.lastPathComponent). Run ./build.sh so the app picks them up.")
        } catch {
            print("The results could not be written: \(error.localizedDescription)")
            return 1
        }
        let counts = Dictionary(grouping: rows.values, by: \.0).mapValues(\.count)
        print("Summary: " + counts.sorted { $0.key < $1.key }.map { "\($0.value) \($0.key)" }.joined(separator: ", "))
        return untouched ? 0 : 1
    }
}
