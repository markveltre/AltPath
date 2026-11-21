import Foundation
import Testing
@testable import WinKeysCore

/// The Word and PowerPoint sequence files, held to the same rules as Excel's.
@Suite struct ShippedOfficeFiles {
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func table(_ app: String) throws -> SequenceTable {
        try SequenceTable(jsonData: Data(contentsOf: Self.root.appendingPathComponent("Resources/sequences-\(app).json")))
    }

    @Test(arguments: ["word", "powerpoint"]) func loadsAndEveryEntryIsComplete(app: String) throws {
        let table = try table(app)
        #expect(table.sequences.count >= 60)
        #expect(table.tipAnchor(for: ["H"]) == .tab("Home"))
        for sequence in table.sequences {
            #expect(!sequence.name.isEmpty)
            #expect(sequence.action.route != nil && sequence.action.route != .log, "\(sequence.keys)")
            if !sequence.enabled {
                #expect(sequence.reason?.isEmpty == false, "\(sequence.keys) is off without a reason")
            }
        }
    }

    @Test(arguments: ["word", "powerpoint"]) func everyRibbonKeyHasOneConsistentHome(app: String) throws {
        let table = try table(app)
        for sequence in table.sequences {
            for level in sequence.tips.indices where !sequence.tips[level].isEmpty {
                let path = Array(sequence.keys.prefix(level + 1))
                for other in table.sequences where other.keys.starts(with: path) && other.tips.count > level && !other.tips[level].isEmpty {
                    #expect(other.tips[level] == sequence.tips[level], "\(path) has two different homes")
                }
            }
        }
    }

    @Test(arguments: ["word", "powerpoint"]) func everyStepOnTheWayHasARealName(app: String) throws {
        let table = try table(app)
        var prefixes: Set<[String]> = [[]]
        for sequence in table.sequences {
            for length in 1..<sequence.keys.count { prefixes.insert(Array(sequence.keys.prefix(length))) }
        }
        for prefix in prefixes {
            for hint in table.hints(after: prefix) {
                #expect(!hint.label.isEmpty)
                #expect(!hint.label.hasSuffix(" commands"), "\(prefix + [hint.key]) has no group name")
            }
        }
    }

    /// Same gate as Excel: on only with a pass for exactly this entry. Word and PowerPoint
    /// have no written checks, so the app's check signature is always "no checks".
    @Test(arguments: ["word", "powerpoint"]) func everyEnabledSequenceHasAPassForExactlyThisEntry(app: String) throws {
        let table = try table(app)
        let results = try JSONDecoder().decode(
            SelfTestResults.self, from: Data(contentsOf: Self.root.appendingPathComponent("Resources/selftest-results-\(app).json")))
        let runnerSource = try String(contentsOf: Self.root.appendingPathComponent("Sources/WinKeysForExcel/ActionRunner.swift"), encoding: .utf8)
        let menuRunner = String(try #require(runnerSource.firstMatch(of: /static let version = "([^"]+)"/)).1)
        let ribbonRunner = String(try #require(runnerSource.firstMatch(of: /static let ribbonVersion = "([^"]+)"/)).1)
        let runner = { (sequence: KeySequence) -> String in
            if case .ribbon? = sequence.action.route { return ribbonRunner }
            return menuRunner
        }
        let check = { (_: KeySequence) in "no checks" }
        #expect(table.sequences.contains { $0.enabled })
        let unproven = table.sequences.filter { $0.enabled && !results.passes($0, check: check($0), runner: runner($0)) }
            .map { $0.keys.joined(separator: " ") }
        #expect(unproven.isEmpty, "on without a pass for the entry as it is now: \(unproven)")
    }
}
