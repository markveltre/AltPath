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
            #"{ "type": "applescript" }"#,
            #"{ "type": "applescript", "script": [] }"#,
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
        #expect(SequenceAction(type: "applescript", script: ["autofit (entire column of selection)"]).route
            == .appleScript(lines: ["autofit (entire column of selection)"]))
        #expect(SequenceAction(type: "menu", menu: ["Format", "Cells..."]).route == .menu(path: ["Format", "Cells..."], then: []))
        #expect(SequenceAction(type: "menu", menu: ["Edit", "Paste Special..."], then: ["Values", "OK"]).route
            == .menu(path: ["Edit", "Paste Special..."], then: ["Values", "OK"]))
        #expect(SequenceAction(type: "ribbon", tab: "Home", control: "Comma Style").route
            == .ribbon(tab: "Home", control: "Comma Style", use: .press))
        #expect(SequenceAction(type: "ribbon", tab: "Home", control: "Shading", opensMenu: true).route
            == .ribbon(tab: "Home", control: "Shading", use: .openMenu))
        #expect(SequenceAction(type: "ribbon", tab: "Home", control: "Borders", item: "All Borders").route
            == .ribbon(tab: "Home", control: "Borders", use: .chooseItem("All Borders")))
    }

    @Test func fieldsOfAnotherTypeDoNotChangeTheRoute() {
        #expect(SequenceAction(type: "applescript", script: ["x"], menu: ["Edit"]).route == .appleScript(lines: ["x"]))
        #expect(SequenceAction(type: "menu", script: ["x"]).route == nil)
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

    /// The safety gate: a sequence may only be switched on if the self-test passed it,
    /// through the route it still uses.
    @Test func everyEnabledSequencePassedTheSelfTest() throws {
        let report = try String(contentsOf: Self.root.appendingPathComponent("SELFTEST.md"), encoding: .utf8)
        var results: [String: (route: String, result: String)] = [:]
        for line in report.split(separator: "\n") where line.hasPrefix("| ") {
            let cells = line.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            if cells.count >= 6 { results[cells[1]] = (cells[3], cells[4]) }
        }
        let table = try table()
        #expect(table.sequences.contains { $0.enabled })
        for sequence in table.sequences where sequence.enabled {
            let keys = sequence.keys.joined(separator: " ")
            let row = results[keys]
            #expect(row?.result == "pass" || row?.result == "dialog verified", "\(keys) is on but SELFTEST.md says \(row?.result ?? "nothing")")
            #expect(row?.route == sequence.action.route?.summary, "\(keys) changed route since its self-test")
        }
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
