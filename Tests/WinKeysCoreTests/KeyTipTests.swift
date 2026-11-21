import CoreGraphics
import Foundation
import Testing
@testable import WinKeysCore

private func sequence(_ keys: String, tips: [String] = [], enabled: Bool = true) -> KeySequence {
    KeySequence(keys: keys.split(separator: " ").map(String.init), name: keys, action: SequenceAction(type: "log"), enabled: enabled, tips: tips)
}

@Suite struct KeyTips {
    private let ribbon = CGRect(x: 0, y: 70, width: 1000, height: 110)
    private let elements = [
        RibbonElement(title: "Home", role: "AXRadioButton", frame: CGRect(x: 7, y: 73, width: 62, height: 26), isTab: true),
        RibbonElement(title: "Data", role: "AXRadioButton", frame: CGRect(x: 362, y: 73, width: 54, height: 26), isTab: true),
        RibbonElement(title: "Format", role: "AXCheckBox", frame: CGRect(x: 67, y: 151, width: 69, height: 22), tab: "Home"),
        RibbonElement(title: "Borders", role: "AXMenuButton", frame: CGRect(x: 260, y: 143, width: 38, height: 26), tab: "Home"),
        RibbonElement(title: "Format", role: "AXMenuButton", frame: CGRect(x: 884, y: 108, width: 50, height: 66), tab: "Home"),
        RibbonElement(title: "", description: "Zoom", role: "AXComboBox", frame: CGRect(x: 811, y: 111, width: 101, height: 26), tab: "View"),
        RibbonElement(title: "Comma Style", role: "AXButton", frame: .zero, tab: "Home"),
        RibbonElement(title: "Clear", role: "AXMenuButton", frame: CGRect(x: 1400, y: 108, width: 50, height: 66), tab: "Home"),
    ]

    private func table() throws -> SequenceTable {
        try SequenceTable(sequences: [
            sequence("H B A", tips: ["Home", "Borders"]),
            sequence("H O I", tips: ["Home", "AXMenuButton:Format"]),
            sequence("H F P", tips: ["Home", "", "AXCheckBox:Format"]),
            sequence("H K", tips: ["Home", "Comma Style"], enabled: false),
            sequence("H E A", tips: ["Home", "Clear"]),
            sequence("H X", tips: ["Home", "No Such Control"]),
            sequence("W Q", tips: ["View", "Zoom"]),
            sequence("A T", tips: ["Data", "Filter"]),
            sequence("E S V"),
        ])
    }

    @Test func anchorsComeFromTheTipsOfAnySequenceBelowThePath() throws {
        let table = try table()
        #expect(table.tipAnchor(for: ["H"]) == .tab("Home"))
        #expect(table.tipAnchor(for: ["H", "B"]) == .control(tab: "Home", title: "Borders", role: nil))
        #expect(table.tipAnchor(for: ["H", "O"]) == .control(tab: "Home", title: "Format", role: "AXMenuButton"))
        #expect(table.tipAnchor(for: ["H", "F"]) == nil)
        #expect(table.tipAnchor(for: ["H", "F", "P"]) == .control(tab: "Home", title: "Format", role: "AXCheckBox"))
        #expect(table.tipAnchor(for: ["H", "B", "A"]) == nil)
        #expect(table.tipAnchor(for: ["E"]) == nil)
        #expect(table.tipAnchor(for: []) == nil)
    }

    @Test func tabLettersAreBadgedOnTheirTabsAndTheRestGoToThePanel() throws {
        let table = try table()
        let placed = KeyTipLayout.place(items: table.hints(after: []), after: [], table: table, elements: elements, visible: ribbon)
        // A and H have tabs on screen; E has no ribbon home; W's tab (View) is not among the elements.
        #expect(placed.badges == [
            KeyTipBadge(key: "A", isOff: false, anchor: CGPoint(x: 389, y: 99)),
            KeyTipBadge(key: "H", isOff: false, anchor: CGPoint(x: 38, y: 99)),
        ])
        #expect(placed.panel.map(\.key) == ["E", "W"])
    }

    @Test func controlsAreMatchedByTitleAndRoleAndBadgedAtTheirBottomEdge() throws {
        let table = try table()
        let placed = KeyTipLayout.place(items: table.hints(after: ["H"]), after: ["H"], table: table, elements: elements, visible: ribbon)
        #expect(placed.badges == [
            KeyTipBadge(key: "B", isOff: false, anchor: CGPoint(x: 279, y: 169)),
            KeyTipBadge(key: "O", isOff: false, anchor: CGPoint(x: 909, y: 174)),
        ])
        // E: its control lies outside the visible ribbon (scrolled away). F: a group with no
        // control of its own. K: folded away (no size). X: not on the ribbon at all.
        #expect(placed.panel.map(\.key) == ["E", "F", "K", "X"])

        let deeper = KeyTipLayout.place(items: table.hints(after: ["H", "F"]), after: ["H", "F"], table: table, elements: elements, visible: ribbon)
        #expect(deeper.badges == [KeyTipBadge(key: "P", isOff: false, anchor: CGPoint(x: 101.5, y: 173))])
    }

    @Test func aControlNamedOnlyByItsDescriptionIsFound() throws {
        let table = try table()
        let placed = KeyTipLayout.place(items: table.hints(after: ["W"]), after: ["W"], table: table, elements: elements, visible: ribbon)
        #expect(placed.badges.map(\.key) == ["Q"])
    }

    @Test func aSwitchedOffSequenceKeepsItsBadgeButGreyed() throws {
        let table = try table()
        var shown = elements
        shown[6] = RibbonElement(title: "Comma Style", role: "AXButton", frame: CGRect(x: 600, y: 143, width: 26, height: 26), tab: "Home")
        let placed = KeyTipLayout.place(items: table.hints(after: ["H"]), after: ["H"], table: table, elements: shown, visible: ribbon)
        #expect(placed.badges.first { $0.key == "K" }?.isOff == true)
    }

    @Test func aControlIsOnlyMatchedOnItsOwnTab() throws {
        let table = try SequenceTable(sequences: [sequence("P S P", tips: ["Page Layout", "Margins"]), sequence("H B A", tips: ["Home", "Borders"])])
        // The ribbon is still showing Home: a Home control called "Margins" must not get Page Layout's badge.
        let home = [RibbonElement(title: "Margins", role: "AXButton", frame: CGRect(x: 100, y: 110, width: 40, height: 40), tab: "Home")]
        let wrongTab = KeyTipLayout.place(items: table.hints(after: ["P"]), after: ["P"], table: table, elements: home, visible: ribbon)
        #expect(wrongTab.badges.isEmpty)
        #expect(wrongTab.panel.map(\.key) == ["S"])
        let pageLayout = [RibbonElement(title: "Margins", role: "AXButton", frame: CGRect(x: 100, y: 110, width: 40, height: 40), tab: "Page Layout")]
        let rightTab = KeyTipLayout.place(items: table.hints(after: ["P"]), after: ["P"], table: table, elements: pageLayout, visible: ribbon)
        #expect(rightTab.badges.map(\.key) == ["S"])
    }

    @Test func aKeyWhoseControlMatchesTwiceGoesToThePanel() throws {
        let table = try SequenceTable(sequences: [sequence("H O I", tips: ["Home", "Format"])])
        let placed = KeyTipLayout.place(items: table.hints(after: ["H"]), after: ["H"], table: table, elements: elements, visible: ribbon)
        #expect(placed.badges.isEmpty)
        #expect(placed.panel.map(\.key) == ["O"])
    }

    @Test func withNoRibbonEveryKeyStaysInThePanel() throws {
        let table = try table()
        for typed in [[], ["H"], ["H", "F"]] {
            let items = table.hints(after: typed)
            let placed = KeyTipLayout.place(items: items, after: typed, table: table, elements: [], visible: .zero)
            #expect(placed.badges.isEmpty)
            #expect(placed.panel == items)
        }
    }

    @Test func rejectsTipsThatCannotBeUsed() {
        #expect(throws: SequenceFileError.badTips(name: "H K")) {
            try SequenceTable(sequences: [sequence("H K", tips: ["Home", "Comma Style", "extra"])])
        }
        #expect(throws: SequenceFileError.badTips(name: "H K")) {
            try SequenceTable(sequences: [sequence("H K", tips: ["", "Comma Style"])])
        }
    }

    @Test func shippedFileGivesEveryRibbonKeyOneConsistentHome() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/sequences.json")
        let table = try SequenceTable(jsonData: Data(contentsOf: url))
        for sequence in table.sequences {
            for level in sequence.tips.indices where !sequence.tips[level].isEmpty {
                let path = Array(sequence.keys.prefix(level + 1))
                // Every sequence below the same keys must point at the same tab or control.
                for other in table.sequences where other.keys.starts(with: path) && other.tips.count > level && !other.tips[level].isEmpty {
                    #expect(other.tips[level] == sequence.tips[level], "\(path) has two different homes")
                }
            }
        }
        #expect(table.tipAnchor(for: ["H"]) == .tab("Home"))
        #expect(table.tipAnchor(for: ["E"]) == nil)
        #expect(table.tipAnchor(for: ["H", "K"]) == .control(tab: "Home", title: "Comma Style", role: nil))
    }
}
