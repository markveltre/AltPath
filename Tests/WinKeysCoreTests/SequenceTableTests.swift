import Foundation
import Testing
@testable import WinKeysCore

private func json(_ entries: String) -> Data {
    Data(#"{ "sequences": [\#(entries)] }"#.utf8)
}

@Suite struct SequenceTableTests {
    @Test func loadsAndNormalisesKeys() throws {
        let table = try SequenceTable(jsonData: json(#"""
            { "keys": "h o i", "name": "Autofit", "action": { "type": "log" }, "enabled": false },
            { "keys": "E S V", "name": "Paste values", "action": { "type": "log" }, "enabled": true }
            """#))
        #expect(table.sequences.map(\.keys) == [["H", "O", "I"], ["E", "S", "V"]])
        #expect(table.sequences.map(\.enabled) == [false, true])
    }

    @Test func lookupDistinguishesPrefixCompleteAndInvalid() throws {
        let table = try SequenceTable(jsonData: json(#"""
            { "keys": "H O I", "name": "a", "action": { "type": "log" }, "enabled": false },
            { "keys": "H O A", "name": "b", "action": { "type": "log" }, "enabled": false },
            { "keys": "E S V", "name": "c", "action": { "type": "log" }, "enabled": false }
            """#))
        #expect(table.lookup([]) == .prefix(nextKeys: ["E", "H"]))
        #expect(table.lookup(["H"]) == .prefix(nextKeys: ["O"]))
        #expect(table.lookup(["H", "O"]) == .prefix(nextKeys: ["A", "I"]))
        #expect(table.lookup(["H", "O", "I"]) == .complete(table.sequences[0]))
        #expect(table.lookup(["H", "X"]) == .invalid)
        #expect(table.lookup(["H", "O", "I", "I"]) == .invalid)
        #expect(SequenceTable.empty.lookup(["H"]) == .invalid)
    }

    @Test func rejectsBadKeys() {
        for keys in ["", "HO I", "H ; I"] {
            #expect(throws: SequenceFileError.badKeys(name: "bad", keys: keys)) {
                try SequenceTable(jsonData: json(#"{ "keys": "\#(keys)", "name": "bad", "action": { "type": "log" }, "enabled": false }"#))
            }
        }
    }

    @Test func rejectsDuplicatesAndPrefixClashes() {
        #expect(throws: SequenceFileError.conflict("short", "long")) {
            try SequenceTable(jsonData: json(#"""
                { "keys": "H O I", "name": "long", "action": { "type": "log" }, "enabled": false },
                { "keys": "H O", "name": "short", "action": { "type": "log" }, "enabled": false }
                """#))
        }
        #expect(throws: SequenceFileError.self) {
            try SequenceTable(jsonData: json(#"""
                { "keys": "H O I", "name": "one", "action": { "type": "log" }, "enabled": false },
                { "keys": "H O I", "name": "two", "action": { "type": "log" }, "enabled": false }
                """#))
        }
    }

    @Test func rejectsMalformedJSON() {
        #expect(throws: SequenceFileError.self) {
            try SequenceTable(jsonData: Data("not json".utf8))
        }
    }

    @Test func normalizeKey() {
        #expect(SequenceTable.normalizeKey("h") == "H")
        #expect(SequenceTable.normalizeKey("9") == "9")
        #expect(SequenceTable.normalizeKey("") == nil)
        #expect(SequenceTable.normalizeKey(";") == nil)
        #expect(SequenceTable.normalizeKey("é") == nil)
        #expect(SequenceTable.normalizeKey("ab") == nil)
    }

    @Test func loadsReasonAndGroups() throws {
        let table = try SequenceTable(jsonData: Data(#"""
            { "groups": { "h": "Home", "h o": "Format" },
              "sequences": [ { "keys": "H O I", "name": "Autofit", "action": { "type": "log" }, "enabled": false, "reason": "Not tested" } ] }
            """#.utf8))
        #expect(table.sequences[0].reason == "Not tested")
        #expect(table.groups == ["H": "Home", "H O": "Format"])
    }

    @Test func rejectsUnusableActions() {
        let bad = [
            #"{ "type": "teleport" }"#,
            #"{ "type": "applescript", "script": ["clear range selection"] }"#,
            #"{ "type": "builtin" }"#,
            #"{ "type": "builtin", "builtin": "eraseEverything" }"#,
            #"{ "type": "builtin", "script": ["clear range selection"] }"#,
            #"{ "type": "ribbon", "tab": "Home", "control": "Format", "role": "" }"#,
            #"{ "type": "menu", "menu": ["Edit", ""] }"#,
            #"{ "type": "menu", "menu": ["Edit", "Delete..."], "then": [] }"#,
            #"{ "type": "menu", "menu": ["Edit", "Delete..."], "then": ["Entire row", ""] }"#,
            #"{ "type": "ribbon", "tab": "Home" }"#,
            #"{ "type": "ribbon", "tab": "Home", "control": "Borders", "item": "" }"#,
            #"{ "type": "ribbon", "tab": "Home", "control": "Borders", "item": "All Borders", "opensMenu": true }"#,
        ]
        for action in bad {
            #expect(throws: SequenceFileError.badAction(name: "bad")) {
                try SequenceTable(jsonData: json(#"{ "keys": "H", "name": "bad", "action": \#(action), "enabled": false }"#))
            }
        }
        // "none" means Mac Excel cannot do it, so it can never be switched on.
        #expect(throws: SequenceFileError.badAction(name: "bad")) {
            try SequenceTable(jsonData: json(#"{ "keys": "H", "name": "bad", "action": { "type": "none" }, "enabled": true }"#))
        }
    }
}

@Suite struct ActionRouting {
    @Test func eachActionTypeChoosesItsRoute() {
        #expect(SequenceAction(type: "log").route == .log)
        #expect(SequenceAction(type: "none").route == .unavailable)
        #expect(SequenceAction(type: "builtin", builtin: "freezeTopRow").route == .builtIn(.freezeTopRow))
        #expect(SequenceAction(type: "menu", menu: ["Format", "Cells..."]).route == .menu(path: ["Format", "Cells..."], then: []))
        #expect(SequenceAction(type: "menu", menu: ["Edit", "Paste Special..."], then: ["Values", "OK"]).route
            == .menu(path: ["Edit", "Paste Special..."], then: ["Values", "OK"]))
        #expect(SequenceAction(type: "ribbon", tab: "Home", control: "Comma Style").route
            == .ribbon(tab: "Home", control: "Comma Style", role: nil, use: .press))
        #expect(SequenceAction(type: "ribbon", tab: "Home", control: "Format", role: "AXCheckBox").route
            == .ribbon(tab: "Home", control: "Format", role: "AXCheckBox", use: .press))
        #expect(SequenceAction(type: "ribbon", tab: "Home", control: "Shading", opensMenu: true).route
            == .ribbon(tab: "Home", control: "Shading", role: nil, use: .openMenu))
        #expect(SequenceAction(type: "ribbon", tab: "Home", control: "Borders", item: "All Borders").route
            == .ribbon(tab: "Home", control: "Borders", role: nil, use: .chooseItem("All Borders")))
    }

    @Test func fieldsOfAnotherTypeDoNotChangeTheRoute() {
        #expect(SequenceAction(type: "builtin", builtin: "zoomTo100", menu: ["Edit"]).route == .builtIn(.zoomTo100))
        #expect(SequenceAction(type: "menu", builtin: "zoomTo100").route == nil)
    }

    /// The sequence file can only name a built-in; whatever text it carries is never run.
    @Test func theOnlyScriptsAreTheBuiltInOnesAndTheyOnlyTouchTheView() {
        #expect(BuiltInAction.allCases.count == 10)
        for builtIn in BuiltInAction.allCases {
            #expect(!builtIn.script.isEmpty)
            for line in builtIn.script {
                let viewOnly = line.contains("of active window") || line.hasPrefix("show precedents") || line.hasPrefix("show dependents") || line.hasPrefix("clear arrows")
                #expect(viewOnly, "\(builtIn): \(line)")
                for word in ["save", "close", "delete", "open ", "do shell", "value of", "formula of"] {
                    #expect(!line.contains(word), "\(builtIn): \(line)")
                }
            }
        }
    }

    @Test func onlyRealActionsCountAsRunningSomething() {
        func sequence(_ action: SequenceAction, enabled: Bool) -> KeySequence {
            KeySequence(keys: ["H"], name: "x", action: action, enabled: enabled)
        }
        #expect(sequence(SequenceAction(type: "menu", menu: ["Edit", "Clear", "All"]), enabled: true).runsAction)
        #expect(sequence(SequenceAction(type: "builtin", builtin: "zoomTo100"), enabled: true).runsAction)
        #expect(!sequence(SequenceAction(type: "menu", menu: ["Edit", "Clear", "All"]), enabled: false).runsAction)
        #expect(!sequence(SequenceAction(type: "log"), enabled: true).runsAction)
        #expect(!sequence(SequenceAction(type: "none"), enabled: false).runsAction)
    }

    @Test func scriptIsWrappedForExcelWithATimeout() {
        #expect(ExcelScript.source(lines: ["one", "two"]) == """
            with timeout of 5 seconds
            tell application "Microsoft Excel"
            one
            two
            end tell
            end timeout
            """)
    }

    @Test func workbookGuardComesBeforeAnyActionLine() {
        let lines = ExcelScript.source(lines: ["clear range selection"], requireActiveWorkbook: #"My "odd" \ book"#)
            .split(separator: "\n").map(String.init)
        #expect(lines[2] == #"if name of active workbook is not "My \"odd\" \\ book" then error "WINKEYS_WRONG_WORKBOOK""#)
        #expect(lines[3] == "clear range selection")
    }
}

@Suite struct Hints {
    private func table() throws -> SequenceTable {
        try SequenceTable(
            sequences: [
                KeySequence(keys: ["H", "O", "I"], name: "AutoFit column", action: SequenceAction(type: "log"), enabled: true),
                KeySequence(keys: ["H", "O", "W"], name: "Column width", action: SequenceAction(type: "log"), enabled: false, reason: "untested"),
                KeySequence(keys: ["H", "K"], name: "Comma style", action: SequenceAction(type: "log"), enabled: true),
                KeySequence(keys: ["E", "S", "V"], name: "Paste values", action: SequenceAction(type: "log"), enabled: true),
            ],
            groups: ["H": "Home", "H O": "Format"])
    }

    @Test func topLevelShowsGroupsWithNamesOrACount() throws {
        let table = try table()
        #expect(table.hints(after: []) == [
            HintItem(key: "E", label: "1 commands", kind: .group),
            HintItem(key: "H", label: "Home", kind: .group),
        ])
    }

    @Test func mixesCommandsAndGroups() throws {
        let table = try table()
        #expect(table.hints(after: ["H"]) == [
            HintItem(key: "K", label: "Comma style", kind: .command),
            HintItem(key: "O", label: "Format", kind: .group),
        ])
    }

    @Test func disabledCommandsAreMarkedOff() throws {
        let table = try table()
        #expect(table.hints(after: ["H", "O"]) == [
            HintItem(key: "I", label: "AutoFit column", kind: .command),
            HintItem(key: "W", label: "Column width", kind: .off),
        ])
    }

    @Test func nothingAfterACompleteOrUnknownSequence() throws {
        let table = try table()
        #expect(table.hints(after: ["H", "K"]).isEmpty)
        #expect(table.hints(after: ["X"]).isEmpty)
    }

    @Test func firedMessageSaysWhenACommandIsOff() throws {
        let sequences = try table().sequences
        #expect(sequences[0].firedMessage == "AutoFit column")
        #expect(sequences[1].firedMessage == "Not available: Column width")
    }
}

@Suite struct ShippedSequenceFile {
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func table() throws -> SequenceTable {
        try SequenceTable(jsonData: Data(contentsOf: Self.root.appendingPathComponent("Resources/sequences.json")))
    }

    @Test func loadsWithoutClashesAndEveryEntryIsComplete() throws {
        let table = try table()
        #expect(table.sequences.count >= 60)
        for sequence in table.sequences {
            #expect(!sequence.name.isEmpty)
            #expect(sequence.action.route != nil && sequence.action.route != .log, "\(sequence.keys)")
            if !sequence.enabled {
                #expect(sequence.reason?.isEmpty == false, "\(sequence.keys) is off without a reason")
            }
        }
    }

    @Test func coversRibbonAndOldMenuStyles() throws {
        let table = try table()
        for keys in [["H", "O", "I"], ["E", "S", "V"], ["W", "F", "F"]] {
            #expect(table.lookup(keys) != .invalid)
        }
    }

    /// The safety gate, checked the way the app checks it at launch: an entry is on only
    /// if the results file holds a pass earned by exactly this entry.
    @Test func everyEnabledSequenceHasAPassForExactlyThisEntry() throws {
        let table = try table()
        let results = try JSONDecoder().decode(
            SelfTestResults.self, from: Data(contentsOf: Self.root.appendingPathComponent("Resources/selftest-results.json")))
        #expect(table.sequences.contains { $0.enabled })
        // The version of the action-running code as the app has it; the check signatures
        // live in the app too, so here each record's own is taken (the app compares it
        // with the check as now written when it starts).
        let runnerSource = try String(contentsOf: Self.root.appendingPathComponent("Sources/WinKeysForExcel/ActionRunner.swift"), encoding: .utf8)
        let menuRunner = String(try #require(runnerSource.firstMatch(of: /static let version = "([^"]+)"/)).1)
        let ribbonRunner = String(try #require(runnerSource.firstMatch(of: /static let ribbonVersion = "([^"]+)"/)).1)
        let dialogRunner = String(try #require(runnerSource.firstMatch(of: /static let dialogVersion = "([^"]+)"/)).1)
        let runner = { (sequence: KeySequence) -> String in
            switch sequence.action.route {
            case .ribbon?: ribbonRunner
            case .dialog?: dialogRunner
            default: menuRunner
            }
        }
        let checks = Dictionary(results.records.map { ($0.keys, $0.check) }, uniquingKeysWith: { first, _ in first })
        let check = { (sequence: KeySequence) in checks[sequence.recordKey] ?? "" }
        // The letters of the open dialogs ("Paste Special: V") are held to the same rule.
        #expect(!table.dialogs.isEmpty)
        let unproven = table.allSequences.filter { $0.enabled && !results.passes($0, check: check($0), runner: runner($0)) }
            .map(\.recordKey)
        #expect(unproven.isEmpty, "on without a passing self-test for the entry as it is now: \(unproven)")
        let gated = table.gated(by: results, runnerFor: runner, check: check)
        #expect(gated.allSequences.map(\.enabled) == table.allSequences.map(\.enabled))
    }

    @Test func theBuildScriptShipsTheResultsFileTheAppConsults() throws {
        let script = try String(contentsOf: Self.root.appendingPathComponent("build.sh"), encoding: .utf8)
        #expect(script.contains("cp Resources/selftest-results.json \"$APP/Contents/Resources/selftest-results.json\""))
    }

    @Test func everyStepOnTheWayHasHintsWithRealNames() throws {
        let table = try table()
        var prefixes: Set<[String]> = [[]]
        for sequence in table.sequences {
            for length in 1..<sequence.keys.count { prefixes.insert(Array(sequence.keys.prefix(length))) }
        }
        for prefix in prefixes {
            let hints = table.hints(after: prefix)
            #expect(hints.map(\.key) == table.nextKeys(after: prefix))
            #expect(!hints.isEmpty)
            for hint in hints {
                #expect(!hint.label.isEmpty)
                #expect(!hint.label.hasSuffix(" commands"), "\(prefix + [hint.key]) has no group name")
            }
        }
        for sequence in table.sequences {
            #expect(table.hints(after: sequence.keys).isEmpty)
        }
    }
}

@Suite struct SelfTestGate {
    private let paste = KeySequence(
        keys: ["H", "V", "V"], name: "Paste values",
        action: SequenceAction(type: "menu", menu: ["Edit", "Paste Special..."], then: ["Values", "OK"]), enabled: true)

    private func results(_ sequence: KeySequence, _ result: String = "pass") -> SelfTestResults {
        SelfTestResults(records: [.init(keys: sequence.keys.joined(separator: " "), fingerprint: sequence.fingerprint(check: "c", runner: "r"), check: "c", runner: "r", result: result, detail: "")])
    }

    /// A pass counts only for the check and the action-running code it was earned with.
    @Test func aChangedCheckOrANewRunnerVersionVoidsEveryPass() throws {
        let passed = results(paste), table = try SequenceTable(sequences: [paste])
        #expect(table.gated(by: passed, runner: "r", check: { _ in "c" }).sequences[0].enabled)
        #expect(!table.gated(by: passed, runner: "r", check: { _ in "c, edited" }).sequences[0].enabled)
        #expect(!table.gated(by: passed, runner: "r2", check: { _ in "c" }).sequences[0].enabled)
        #expect(paste.fingerprint(check: "c", runner: "r") != paste.fingerprint(check: "c2", runner: "r"))
        #expect(paste.fingerprint(check: "c", runner: "r") != paste.fingerprint(check: "c", runner: "r2"))
    }

    @Test func aResultsFileFromBeforeChecksWereFingerprintedLoadsButPassesNothing() throws {
        let old = #"{"notes":{},"records":[{"keys":"H V V","fingerprint":"abc","result":"pass","detail":""}]}"#
        let results = try JSONDecoder().decode(SelfTestResults.self, from: Data(old.utf8))
        #expect(results.records.count == 1)
        #expect(!results.passes(paste, check: "", runner: ""))
    }

    private func edited(_ change: (inout SequenceAction) -> Void, keys: [String]? = nil) -> KeySequence {
        var action = paste.action
        change(&action)
        return KeySequence(keys: keys ?? paste.keys, name: paste.name, action: action, enabled: true)
    }

    @Test func aPassSwitchesOnOnlyTheEntryItWasEarnedBy() throws {
        let passed = results(paste)
        #expect(passed.passes(paste, check: "c", runner: "r"))
        #expect(try SequenceTable(sequences: [paste]).gated(by: passed, runner: "r", check: { _ in "c" }).sequences[0].enabled)
        // The name and the hints are not part of what the action does.
        #expect(passed.passes(KeySequence(keys: paste.keys, name: "Other label", action: paste.action, enabled: true, tips: ["Home", "Paste"]), check: "c", runner: "r"))
    }

    @Test func anyEditToTheActionOrKeysVoidsThePass() throws {
        let passed = results(paste)
        let changes: [KeySequence] = [
            edited { $0.menu = ["Edit", "Paste"] },
            edited { $0.then = ["Formulas", "OK"] },
            edited { $0.then = ["Values"] },
            edited { $0.then = nil },
            edited { $0 = SequenceAction(type: "ribbon", tab: "Home", control: "Paste") },
            edited { $0 = SequenceAction(type: "builtin", builtin: "zoomTo100") },
            edited({ _ in }, keys: ["H", "V", "X"]),
        ]
        for changed in changes {
            #expect(!passed.passes(changed, check: "c", runner: "r"), "\(changed.action)")
            let gated = try SequenceTable(sequences: [changed]).gated(by: passed, runner: "r", check: { _ in "c" }).sequences[0]
            #expect(!gated.enabled)
            #expect(gated.reason == SequenceTable.untestedReason)
            #expect(!gated.runsAction)
            #expect(gated.firedMessage == "Not available: Paste values")
        }
    }

    @Test func everyActionFieldIsPartOfTheFingerprint() {
        let ribbon = KeySequence(
            keys: ["H", "B", "A"], name: "x",
            action: SequenceAction(type: "ribbon", tab: "Home", control: "Borders", item: "All Borders"), enabled: true)
        var seen: Set<String> = [ribbon.fingerprint(check: "c", runner: "r"), paste.fingerprint(check: "c", runner: "r")]
        let variants: [(inout SequenceAction) -> Void] = [
            { $0.tab = "Insert" }, { $0.control = "Shading" }, { $0.role = "AXMenuButton" }, { $0.item = "No Border" },
            { $0.item = nil }, { $0.item = nil; $0.opensMenu = true }, { $0.item = nil; $0.opensMenu = false },
        ]
        for change in variants {
            var action = ribbon.action
            change(&action)
            let fingerprint = KeySequence(keys: ribbon.keys, name: "x", action: action, enabled: true).fingerprint(check: "c", runner: "r")
            #expect(seen.insert(fingerprint).inserted, "\(action)")
        }
        #expect(ribbon.fingerprint(check: "c", runner: "r") == KeySequence(keys: ribbon.keys, name: "y", action: ribbon.action, enabled: false).fingerprint(check: "c", runner: "r"))
    }

    @Test func onlyAPassOrAVerifiedDialogCounts() throws {
        for result in ["FAIL", "unverified", "not run", ""] {
            #expect(!results(paste, result).passes(paste, check: "c", runner: "r"))
        }
        #expect(results(paste, "dialog verified").passes(paste, check: "c", runner: "r"))
        // No results file at all: nothing runs.
        let table = try SequenceTable(sequences: [paste])
        #expect(!table.gated(by: nil, runner: "r", check: { _ in "c" }).sequences[0].enabled)
        #expect(!table.gated(by: SelfTestResults(), runner: "r", check: { _ in "c" }).sequences[0].enabled)
    }

    @Test func gatingLeavesSwitchedOffEntriesAndTheirReasonsAlone() throws {
        let off = KeySequence(keys: ["M", "P"], name: "Trace", action: SequenceAction(type: "builtin", builtin: "tracePrecedents"), enabled: false, reason: "unverifiable")
        let table = try SequenceTable(sequences: [paste, off], groups: ["H": "Home"])
        let gated = table.gated(by: results(off), runner: "r", check: { _ in "c" })
        #expect(gated.sequences[1] == off)
        #expect(gated.groups == ["H": "Home"])
        #expect(gated.lookup(["H", "V", "V"]) != .invalid)
    }
}
