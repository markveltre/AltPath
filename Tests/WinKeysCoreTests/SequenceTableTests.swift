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

    @Test func shippedSequenceFileLoadsWithEverythingDisabled() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/sequences.json")
        let table = try SequenceTable(jsonData: Data(contentsOf: url))
        #expect(!table.sequences.isEmpty)
        #expect(table.sequences.allSatisfy { !$0.enabled && $0.action.type == "log" })
    }
}
