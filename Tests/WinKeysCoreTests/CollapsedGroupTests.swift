import CoreGraphics
import Foundation
import Testing
@testable import WinKeysCore

private func sequence(_ keys: String, tips: [String] = [], enabled: Bool = true) -> KeySequence {
    KeySequence(keys: keys.split(separator: " ").map(String.init), name: keys, action: SequenceAction(type: "log"), enabled: enabled, tips: tips)
}

private func homeTable(_ extra: [KeySequence] = []) throws -> SequenceTable {
    try SequenceTable(sequences: [
        sequence("H A C", tips: ["Home", "", "Center"]),
        sequence("H W", tips: ["Home", "Wrap Text"]),
        sequence("H 1", tips: ["Home", "Bold"]),
        sequence("N T", tips: ["Insert", "Table"]),
    ] + extra)
}

private func labels(_ keys: [CollapsedGroupKey]) -> [String: String] {
    Dictionary(uniqueKeysWithValues: keys.map { ($0.name, $0.label) })
}

@Suite struct GroupKeyLetters {
    @Test func excelHomeGroupsGetZPlusTheirFirstFreeLetter() throws {
        let keys = NarrowRibbon.groupKeys(app: "excel", tab: "Home", prefix: ["H"], table: try homeTable())
        #expect(labels(keys) == [
            "Alignment": "ZA", "Cells": "ZC", "Font": "ZF", "Number": "ZN", "Styles": "ZS", "Editing": "ZE",
            "Clipboard": "ZL", // C is Cells'
            "Analysis": "ZY", // A, N and L are taken: the next letter of its name
        ])
        #expect(keys.allSatisfy { $0.prefix == ["H"] && $0.path.count == 3 })
    }

    @Test func aTakenFirstLetterMovesOnThroughTheName() throws {
        let keys = NarrowRibbon.groupKeys(app: "excel", tab: "Insert", prefix: ["N"], table: try homeTable())
        let got = labels(keys)
        #expect(got["Tables"] == "ZT")
        #expect(got["Tours"] == "ZO")
        #expect(got["Comments"] == "ZM")
        #expect(got["Text"] == "ZE")
        #expect(got["Symbols"] == "ZY")
        #expect(Set(got.values).count == got.count)
    }

    @Test func lettersDoNotDependOnWhichGroupsAreCollapsed() throws {
        let table = try homeTable()
        let wide = NarrowRibbon.shownGroupKeys(
            [button("Cells", x: 500)], app: "excel", tab: "Home", prefix: ["H"], table: table, commands: [])
        let narrow = NarrowRibbon.shownGroupKeys(
            [button("Clipboard", x: 20), button("Alignment", x: 200), button("Cells", x: 500)],
            app: "excel", tab: "Home", prefix: ["H"], table: table, commands: [])
        #expect(wide.map(\.label) == ["ZC"])
        #expect(narrow.map(\.label) == ["ZL", "ZA", "ZC"])
    }

    @Test func wordAndPowerPointHomeGroups() throws {
        let table = try SequenceTable(sequences: [sequence("H 1", tips: ["Home", "Bold"])])
        #expect(labels(NarrowRibbon.groupKeys(app: "word", tab: "Home", prefix: ["H"], table: table)) == [
            "Clipboard": "ZC", "Font": "ZF", "Paragraph": "ZP", "Styles": "ZS", "Editing": "ZE", "Voice": "ZV",
        ])
        #expect(labels(NarrowRibbon.groupKeys(app: "powerpoint", tab: "Home", prefix: ["H"], table: table)) == [
            "Clipboard": "ZC", "Slides": "ZS", "Font": "ZF", "Paragraph": "ZP", "Drawing": "ZD", "Editing": "ZE", "Voice": "ZV",
        ])
    }

    @Test func aLeadTheTabAlreadyUsesIsNeverTaken() throws {
        // "H Z" starts a sequence: the whole tab's groups move to "Y".
        let deeper = NarrowRibbon.groupKeys(app: "excel", tab: "Home", prefix: ["H"], table: try homeTable([sequence("H Z X")]))
        #expect(deeper.allSatisfy { $0.keys[0] == "Y" })
        // "H Z" and "H Y" are whole sequences: "X".
        let complete = NarrowRibbon.groupKeys(
            app: "excel", tab: "Home", prefix: ["H"], table: try homeTable([sequence("H Z"), sequence("H Y")]))
        #expect(complete.allSatisfy { $0.keys[0] == "X" })
        // Another tab's Z does not matter.
        #expect(NarrowRibbon.groupKeys(app: "excel", tab: "Home", prefix: ["H"], table: try homeTable([sequence("N Z")])).allSatisfy { $0.keys[0] == "Z" })
    }

    @Test func noGroupsKnownMeansNoKeys() throws {
        #expect(NarrowRibbon.groupKeys(app: "excel", tab: "Nope", prefix: ["Q"], table: try homeTable()).isEmpty)
        #expect(NarrowRibbon.groupKeys(app: "unknown", tab: "Home", prefix: ["H"], table: try homeTable()).isEmpty)
    }

    /// Every app's real file: no group KeyTip is, starts, or is started by any sequence's keys.
    @Test func neverClashWithTheRealSequenceFiles() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for (app, file) in [("excel", "sequences"), ("word", "sequences-word"), ("powerpoint", "sequences-powerpoint")] {
            let table = try SequenceTable(jsonData: Data(contentsOf: root.appendingPathComponent("Resources/\(file).json")))
            for tab in NarrowRibbon.groups[app, default: [:]].keys {
                guard let prefix = table.tabKeys(tab) else { continue }
                let keys = NarrowRibbon.groupKeys(app: app, tab: tab, prefix: prefix, table: table)
                #expect(!keys.isEmpty, "\(app) \(tab)")
                #expect(Set(keys.map(\.label)).count == keys.count, "\(app) \(tab)")
                for key in keys {
                    for sequence in table.sequences {
                        let clash = sequence.keys.starts(with: key.path) || key.path.starts(with: sequence.keys)
                        #expect(!clash, "\(app) \(tab): \(key.label) for \(key.name) clashes with \(sequence.keys.joined(separator: " "))")
                    }
                }
            }
        }
    }
}

private func button(_ title: String, x: CGFloat, role: String = "AXMenuButton", help: String? = nil, hasValue: Bool = false, tab: String = "Home") -> RibbonElement {
    RibbonElement(title: title, help: help ?? title, role: role, frame: CGRect(x: x, y: 118, width: 50, height: 66), tab: tab, hasValue: hasValue)
}

@Suite struct ShownGroups {
    private let window = CGRect(x: 0, y: 0, width: 900, height: 800)
    private let ribbon = CGRect(x: 10, y: 82, width: 900, height: 110)

    @Test func onlyGroupNamedButtonsInRibbonOrder() {
        let elements = [
            button("Cells", x: 522),
            button("Alignment", x: 201),
            button("Paste", x: 27),
            button("Font", x: 132, hasValue: true), // a box showing a value
            button("Editing", x: 591, role: "AXCheckBox"), // not a button role
            button("Number", x: 277, tab: "Insert"), // another tab
            RibbonElement(title: "Home", role: "AXRadioButton", frame: CGRect(x: 7, y: 73, width: 62, height: 26), isTab: true),
        ]
        #expect(NarrowRibbon.shownGroups(elements, app: "excel", tab: "Home", commands: []) == ["Alignment", "Cells"])
        // A name the file presses as a command is never a group.
        #expect(NarrowRibbon.shownGroups(elements, app: "excel", tab: "Home", commands: ["Cells"]) == ["Alignment"])
    }

    @Test func aNameShownTwiceOrWithoutSizeGetsNoKeyTip() {
        let twice = [button("Cells", x: 522), button("Cells", x: 600), button("Alignment", x: 201)]
        #expect(NarrowRibbon.shownGroups(twice, app: "excel", tab: "Home", commands: []) == ["Alignment"])
        let hidden = [RibbonElement(title: "Cells", role: "AXMenuButton", frame: .zero, tab: "Home")]
        #expect(NarrowRibbon.shownGroups(hidden, app: "excel", tab: "Home", commands: []).isEmpty)
    }

    /// A zero-size leftover with a group's name is ignored alike when finding the group and
    /// when badging it, so a group with letters always gets its badge.
    @Test func aZeroSizeDuplicateNeitherHidesNorBlocksTheBadge() throws {
        let elements = [button("Font", x: 132), RibbonElement(title: "Font", help: "Font", role: "AXMenuButton", frame: .zero, tab: "Home")]
        let keys = NarrowRibbon.shownGroupKeys(elements, app: "excel", tab: "Home", prefix: ["H"], table: try homeTable(), commands: [])
        #expect(keys.map(\.label) == ["ZF"])
        let badges = NarrowRibbon.groupBadges(keys, after: ["H"], elements: elements, tab: "Home", visible: ribbon)
        #expect(badges == [KeyTipBadge(key: "ZF", isOff: false, anchor: CGPoint(x: 157, y: 184))])
        #expect(!NarrowRibbon.isGroupButton(elements[1], tab: "Home"))
        #expect(NarrowRibbon.isGroupButton(elements[0], tab: "Home"))
    }

    @Test func badgesSitUnderTheGroupButtonsAndStayAfterTheLead() throws {
        let elements = [button("Alignment", x: 201), button("Cells", x: 522), button("Editing", x: 1500)]
        let keys = NarrowRibbon.shownGroupKeys(elements, app: "excel", tab: "Home", prefix: ["H"], table: try homeTable(), commands: [])
        #expect(keys.map(\.label) == ["ZA", "ZC", "ZE"])
        let badges = NarrowRibbon.groupBadges(keys, after: ["H"], elements: elements, tab: "Home", visible: ribbon)
        // Editing lies outside the ribbon's visible area: no badge.
        #expect(badges == [
            KeyTipBadge(key: "ZA", isOff: false, anchor: CGPoint(x: 226, y: 184)),
            KeyTipBadge(key: "ZC", isOff: false, anchor: CGPoint(x: 547, y: 184)),
        ])
        // After the lead the whole KeyTip still shows, as Windows keeps typed letters on it.
        #expect(NarrowRibbon.groupBadges(keys, after: ["H", "Z"], elements: elements, tab: "Home", visible: ribbon).map(\.key) == ["ZA", "ZC"])
        // Not at the top level, nor once another key was typed.
        #expect(NarrowRibbon.groupBadges(keys, after: [], elements: elements, tab: "Home", visible: ribbon).isEmpty)
        #expect(NarrowRibbon.groupBadges(keys, after: ["H", "A"], elements: elements, tab: "Home", visible: ribbon).isEmpty)
        #expect(NarrowRibbon.groupHints(keys, after: ["H"]).map(\.key) == ["ZA", "ZC", "ZE"])
        #expect(NarrowRibbon.groupHints(keys, after: ["H"]).first?.label == "Alignment group")
        #expect(NarrowRibbon.groupHints(keys, after: ["H", "A"]).isEmpty)
    }

    @Test func tabPrefixAndTabKeys() throws {
        let table = try homeTable()
        #expect(table.tabKeys("Home") == ["H"])
        #expect(table.tabKeys("Insert") == ["N"])
        #expect(table.tabKeys("Data") == nil)
        #expect(table.tabPrefix(of: ["H"]) == ["H"])
        #expect(table.tabPrefix(of: ["H", "A"]) == ["H"])
        #expect(table.tabPrefix(of: []) == nil)
    }
}

@Suite struct NarrowRibbonBadges {
    private let visible = CGRect(x: 0, y: 0, width: 900, height: 800)

    @Test func anIconOnlyControlMatchedByItsHelpGetsARibbonBadge() throws {
        let table = try SequenceTable(sequences: [sequence("H F G", tips: ["Home", "", "Increase Font Size"]), sequence("H W", tips: ["Home", "Wrap Text"])])
        let elements = [
            RibbonElement(title: "", help: "Increase Font Size", role: "AXButton", frame: CGRect(x: 230, y: 120, width: 26, height: 26), tab: "Home"),
            RibbonElement(title: "", help: "Wrap Text", role: "AXMenuButton", frame: CGRect(x: 300, y: 120, width: 26, height: 26), tab: "Home"),
        ]
        let placed = KeyTipLayout.place(items: table.hints(after: ["H"]), after: ["H"], table: table, elements: elements, visible: visible)
        #expect(Set(placed.badges.map(\.key)) == ["FG", "W"])
        #expect(placed.panel.isEmpty)
    }

    @Test func theStrictNameStillWinsOverAHelpTextMatch() throws {
        let table = try SequenceTable(sequences: [sequence("H W", tips: ["Home", "Wrap Text"])])
        let elements = [
            RibbonElement(title: "Wrap Text", role: "AXMenuButton", frame: CGRect(x: 300, y: 120, width: 90, height: 26), tab: "Home"),
            RibbonElement(title: "", help: "Wrap Text", role: "AXMenuButton", frame: CGRect(x: 500, y: 120, width: 26, height: 26), tab: "Home"),
        ]
        let placed = KeyTipLayout.place(items: table.hints(after: ["H"]), after: ["H"], table: table, elements: elements, visible: visible)
        #expect(placed.badges == [KeyTipBadge(key: "W", isOff: false, anchor: CGPoint(x: 345, y: 146))])
    }

    @Test func helpTextNeverStandsInForADropDownItem() throws {
        let table = try SequenceTable(sequences: [sequence("H B A", tips: ["Home", "Borders", "AXMenuItem:All Borders"])])
        let elements = [RibbonElement(title: "", help: "All Borders", role: "AXMenuItem", frame: CGRect(x: 300, y: 220, width: 120, height: 20), tab: "Home")]
        let placed = KeyTipLayout.place(items: table.hints(after: ["H", "B"]), after: ["H", "B"], table: table, elements: elements, visible: visible)
        #expect(placed.badges.isEmpty)
    }
}

private let groupKeyCodes: [String: UInt16] = ["H": 4, "A": 0, "C": 8, "W": 13, "Z": 6, "1": 18, "X": 7, "F": 3, "B": 11]

extension AltEvent {
    fileprivate var isFired: Bool { if case .fired = self { true } else { false } }
}

extension AltModeEngine {
    fileprivate mutating func tapOption(at time: Double) {
        _ = handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: true, modifiers: [.option]), at: time)
        _ = handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: false, modifiers: []), at: time + 0.05)
    }

    fileprivate mutating func type(_ key: String, at time: Double) -> Result {
        handle(.keyDown(keyCode: groupKeyCodes[key]!, characters: key.lowercased(), isRepeat: false, modifiers: []), at: time)
    }

    fileprivate mutating func escape(at time: Double) -> Result {
        handle(.keyDown(keyCode: KeyCode.escape, characters: "\u{1b}", isRepeat: false, modifiers: []), at: time)
    }
}

@Suite struct GroupKeyTipSessions {
    private let alignment = CollapsedGroupKey(prefix: ["H"], keys: ["Z", "A"], name: "Alignment")
    private let cells = CollapsedGroupKey(prefix: ["H"], keys: ["Z", "C"], name: "Cells")

    private func engineAtHome() throws -> AltModeEngine {
        var engine = AltModeEngine(table: try homeTable())
        _ = engine.setExcelFrontmost(true)
        engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.2)
        let taken1 = engine.setCollapsedGroups([alignment, cells], at: ["H"]).taken
        #expect(taken1)
        return engine
    }

    @Test func theGroupLettersOpenTheGroupAndGoBackToTheTabsLevel() throws {
        var engine = try engineAtHome()
        #expect(engine.type("Z", at: 0.3) == AltModeEngine.Result(swallow: true, event: .progressed(typed: ["H", "Z"], nextKeys: ["A", "C"])))
        #expect(engine.openGroup == nil)
        let opened = engine.type("A", at: 0.4)
        #expect(opened == AltModeEngine.Result(swallow: true, event: .groupOpened(alignment, nextKeys: ["1", "A", "W", "Z"])))
        #expect(engine.openGroup == alignment)
        // The control's normal letters, from the tab's level: H A C fires.
        #expect(engine.type("A", at: 0.5).event == .progressed(typed: ["H", "A"], nextKeys: ["C"]))
        #expect(engine.openGroup == alignment)
        guard case .fired(let match)? = engine.type("C", at: 0.6).event else {
            Issue.record("H A C did not fire")
            return
        }
        #expect(match.keys == ["H", "A", "C"])
        #expect(engine.openGroup == nil)
    }

    @Test func theNormalLettersStillWorkWithoutTheGroupStep() throws {
        var engine = try engineAtHome()
        #expect(engine.type("A", at: 0.3).event == .progressed(typed: ["H", "A"], nextKeys: ["C"]))
        guard case .fired(let match)? = engine.type("C", at: 0.4).event else {
            Issue.record("H A C did not fire")
            return
        }
        #expect(match.keys == ["H", "A", "C"])
    }

    @Test func escClosesTheOpenGroupFirstThenStepsBackAsUsual() throws {
        var engine = try engineAtHome()
        _ = engine.type("Z", at: 0.3)
        _ = engine.type("C", at: 0.4)
        #expect(engine.openGroup == cells)
        // Esc: the group closes, Alt mode stays at the tab's level.
        #expect(engine.escape(at: 0.5) == AltModeEngine.Result(swallow: true, event: .progressed(typed: ["H"], nextKeys: ["1", "A", "W", "Z"])))
        #expect(engine.openGroup == nil)
        #expect(engine.isInAltMode)
        // The next Esc leaves the tab, as before.
        #expect(engine.escape(at: 0.6).event == .entered(nextKeys: ["H", "N"]))
    }

    @Test func escFromADeeperLevelInsideTheGroupKeepsItOpen() throws {
        var engine = try engineAtHome()
        _ = engine.type("Z", at: 0.3)
        _ = engine.type("A", at: 0.4)
        _ = engine.type("A", at: 0.5)
        #expect(engine.escape(at: 0.6).event == .progressed(typed: ["H"], nextKeys: ["1", "A", "W", "Z"]))
        #expect(engine.openGroup == alignment)
        _ = engine.escape(at: 0.7)
        #expect(engine.openGroup == nil)
    }

    @Test func escAfterTheLeadStepsBackOneKey() throws {
        var engine = try engineAtHome()
        _ = engine.type("Z", at: 0.3)
        #expect(engine.escape(at: 0.4).event == .progressed(typed: ["H"], nextKeys: ["1", "A", "W", "Z"]))
        #expect(engine.type("X", at: 0.5).event == .ignored(typed: ["H"]))
    }

    /// With a group open, Z is still the lead (the other groups' badges are hidden then): the
    /// letter after it beeps and stays put, whether or not it names another group, and never
    /// runs one of the tab's commands. Esc steps back to the open group's level.
    @Test func zThenAGroupLetterWhileAGroupIsOpenBeepsAndKeepsTheGroup() throws {
        var engine = try engineAtHome()
        _ = engine.type("Z", at: 0.3)
        #expect(engine.type("A", at: 0.4).event == .groupOpened(alignment, nextKeys: ["1", "A", "W", "Z"]))
        #expect(engine.type("Z", at: 0.5) == AltModeEngine.Result(swallow: true, event: .progressed(typed: ["H", "Z"], nextKeys: [])))
        // C names Cells, but its badge is hidden while Alignment is open: a beep, nothing switches.
        #expect(engine.type("C", at: 0.6).event == .ignored(typed: ["H", "Z"]))
        #expect(engine.openGroup == alignment)
        // Esc: back to H with Alignment still open; the next Esc closes it.
        #expect(engine.escape(at: 0.7).event == .progressed(typed: ["H"], nextKeys: ["1", "A", "W", "Z"]))
        #expect(engine.openGroup == alignment)
        _ = engine.escape(at: 0.8)
        #expect(engine.openGroup == nil)
        // Then the group letters work again.
        _ = engine.type("Z", at: 0.9)
        #expect(engine.type("C", at: 1.0).event == .groupOpened(cells, nextKeys: ["1", "A", "W", "Z"]))
    }

    /// Word's Alt H Z F, Z E ran Clear Formatting: the letter after Z must not be a Home key.
    @Test func zThenACommandLetterWhileAGroupIsOpenNeverRunsIt() throws {
        var engine = try engineAtHome()
        _ = engine.type("Z", at: 0.3)
        _ = engine.type("A", at: 0.4)
        _ = engine.type("Z", at: 0.5)
        // W alone is Home's Wrap Text: here it only beeps.
        #expect(engine.type("W", at: 0.6) == AltModeEngine.Result(swallow: true, event: .ignored(typed: ["H", "Z"])))
        #expect(engine.isInAltMode)
        #expect(engine.openGroup == alignment)
        // Back at H (group still open), W is Wrap Text again.
        _ = engine.escape(at: 0.7)
        #expect(engine.type("W", at: 0.8).event?.isFired == true)
    }

    @Test func groupsAreOnlyTakenForTheLevelTheyWereReadAt() throws {
        var engine = try engineAtHome()
        _ = engine.type("A", at: 0.3)
        // The session moved on to H A: a late reading for H is refused.
        let taken2 = engine.setCollapsedGroups([alignment], at: ["H"]).taken
        #expect(!taken2)
        // Keys made for another prefix are refused too.
        _ = engine.escape(at: 0.4)
        let taken3 = engine.setCollapsedGroups([CollapsedGroupKey(prefix: ["N"], keys: ["Z", "A"], name: "Tables")], at: ["H"]).taken
        #expect(!taken3)
        // Not while a group is open.
        _ = engine.type("Z", at: 0.5)
        _ = engine.type("A", at: 0.6)
        let taken4 = engine.setCollapsedGroups([cells], at: ["H"]).taken
        #expect(!taken4)
    }

    @Test func aNewSessionStartsWithoutGroups() throws {
        var engine = try engineAtHome()
        _ = engine.type("Z", at: 0.3)
        _ = engine.type("A", at: 0.4)
        _ = engine.escape(at: 0.5)
        _ = engine.escape(at: 0.6)
        _ = engine.escape(at: 0.7) // out of Alt mode
        #expect(!engine.isInAltMode)
        engine.tapOption(at: 1)
        #expect(engine.collapsedGroups.isEmpty)
        #expect(engine.openGroup == nil)
        _ = engine.type("H", at: 1.2)
        // Until a reading finds them again, a group letter only waits for it (never opens the old group).
        #expect(engine.type("Z", at: 1.3).event == .progressed(typed: ["H", "Z"], nextKeys: []))
        #expect(engine.type("A", at: 1.4) == AltModeEngine.Result(swallow: true, event: nil))
        #expect(engine.openGroup == nil)
    }

    @Test func leavingTheTabsLevelForgetsItsGroups() throws {
        var engine = try engineAtHome()
        _ = engine.escape(at: 0.3) // back to the top level
        #expect(engine.collapsedGroups.isEmpty)
        _ = engine.type("H", at: 0.4)
        // Back on Home: the old list is not used until a new reading finds the groups.
        #expect(engine.type("Z", at: 0.5).event == .progressed(typed: ["H", "Z"], nextKeys: []))
        // The new reading lands just past the lead: only Cells now.
        let taken = engine.setCollapsedGroups([cells], at: ["H"]).taken
        #expect(taken)
        #expect(engine.type("A", at: 0.6).event == .ignored(typed: ["H", "Z"]))
        #expect(engine.type("C", at: 0.7).event == .groupOpened(cells, nextKeys: ["1", "A", "W", "Z"]))
    }

    @Test func aDeeperLevelOfTheSameTabKeepsTheGroups() throws {
        var engine = try engineAtHome()
        _ = engine.type("A", at: 0.3)
        _ = engine.escape(at: 0.4)
        #expect(engine.collapsedGroups == [alignment, cells])
    }

    @Test func aGroupThatCouldNotBeOpenedIsNotCountedOpen() throws {
        var engine = try engineAtHome()
        _ = engine.type("Z", at: 0.3)
        _ = engine.type("A", at: 0.4)
        #expect(engine.groupDidNotOpen(alignment) == .progressed(typed: ["H"], nextKeys: ["1", "A", "W", "Z"]))
        #expect(engine.openGroup == nil)
        #expect(engine.isInAltMode)
        // A report for a group that is no longer the open one changes nothing.
        #expect(engine.groupDidNotOpen(alignment) == nil)
        // So Esc steps back from the tab at once.
        #expect(engine.escape(at: 0.5).event == .entered(nextKeys: ["H", "N"]))
    }

    /// Alt H Z A, then F C (Font Color is not in Alignment): the app closes Alignment for the
    /// drop-down and tells the engine; Esc then steps back as usual, and the H F reading that
    /// follows has no open group to reopen.
    @Test func aGroupClosedForAControlNotInItIsForgottenAndNeverReopened() throws {
        let table = try homeTable([sequence("H F C A", tips: ["Home", "", "Font Color", "AXMenuItem:Automatic"])])
        var engine = AltModeEngine(table: table)
        _ = engine.setExcelFrontmost(true)
        engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.2)
        let taken = engine.setCollapsedGroups([alignment, cells], at: ["H"]).taken
        #expect(taken)
        _ = engine.type("Z", at: 0.3)
        _ = engine.type("A", at: 0.4)
        #expect(engine.type("F", at: 0.5).event == .progressed(typed: ["H", "F"], nextKeys: ["C"]))
        // Still counted open at H F: that reading reuses the group if it still shows.
        #expect(engine.openGroup == alignment)
        #expect(NarrowRibbon.groupStep(openGroup: engine.openGroup, opening: false, held: true, heldShowing: true) == .reuse)
        #expect(engine.type("C", at: 0.6).event == .progressed(typed: ["H", "F", "C"], nextKeys: ["A"]))
        // The Font Color drop-down's search closed Alignment: the app reports it.
        let closed = engine.groupDidClose(alignment)
        #expect(closed)
        #expect(engine.openGroup == nil)
        let again = engine.groupDidClose(alignment)
        #expect(!again)
        // Esc steps back one key, as without groups; nothing is open to reopen at H F.
        #expect(engine.escape(at: 0.7).event == .progressed(typed: ["H", "F"], nextKeys: ["C"]))
        #expect(engine.openGroup == nil)
        #expect(NarrowRibbon.groupStep(openGroup: engine.openGroup, opening: false, held: false, heldShowing: false) == .none)
        // And one more Esc goes back to the tab, not "closes a group".
        #expect(engine.escape(at: 0.8).event == .progressed(typed: ["H"], nextKeys: ["1", "A", "F", "W", "Z"]))
    }

    @Test func onlyTheReadingForTheKeyTipJustTypedOpensAGroup() {
        #expect(NarrowRibbon.groupStep(openGroup: alignment, opening: true, held: false, heldShowing: false) == .open)
        #expect(NarrowRibbon.groupStep(openGroup: alignment, opening: true, held: true, heldShowing: false) == .open)
        #expect(NarrowRibbon.groupStep(openGroup: alignment, opening: false, held: true, heldShowing: true) == .reuse)
        // Closed by Office or for a command, and not just typed: gone, never reopened.
        #expect(NarrowRibbon.groupStep(openGroup: alignment, opening: false, held: true, heldShowing: false) == .gone)
        #expect(NarrowRibbon.groupStep(openGroup: alignment, opening: false, held: false, heldShowing: false) == .gone)
        #expect(NarrowRibbon.groupStep(openGroup: nil, opening: false, held: false, heldShowing: false) == .none)
    }

    private func engineBeforeTheReading() throws -> AltModeEngine {
        var engine = AltModeEngine(table: try homeTable())
        _ = engine.setExcelFrontmost(true)
        engine.tapOption(at: 0)
        // The lead is a key at the tab's level even before the reading has landed.
        #expect(engine.type("H", at: 0.2).event == .progressed(typed: ["H"], nextKeys: ["1", "A", "W", "Z"]))
        return engine
    }

    /// Alt H Z A typed straight through, faster than the tab's reading: A must not run Home's
    /// "A" commands; it waits, and opens Alignment once the reading lands.
    @Test func aGroupLetterTypedBeforeTheReadingWaitsForIt() throws {
        var engine = try engineBeforeTheReading()
        #expect(engine.type("Z", at: 0.25).event == .progressed(typed: ["H", "Z"], nextKeys: []))
        // Swallowed, no event: nothing runs, and the reading under way is not superseded.
        #expect(engine.type("A", at: 0.3) == AltModeEngine.Result(swallow: true, event: nil))
        #expect(engine.openGroup == nil)
        let landed = engine.setCollapsedGroups([alignment, cells], at: ["H"])
        #expect(landed.taken)
        #expect(landed.events == [.groupOpened(alignment, nextKeys: ["1", "A", "W", "Z"])])
        #expect(engine.openGroup == alignment)
        // Back at the tab's level: the controls' normal letters follow.
        #expect(engine.type("A", at: 0.5).event == .progressed(typed: ["H", "A"], nextKeys: ["C"]))
    }

    /// Alt H Z A A C straight through before the reading lands: the A C after the held A wait
    /// behind it (no beep, nothing run) and are replayed once Alignment opens: H A C, Centre.
    @Test func keysTypedAfterAHeldGroupLetterAreReplayedOnceItOpens() throws {
        var engine = try engineBeforeTheReading()
        _ = engine.type("Z", at: 0.25)
        _ = engine.type("A", at: 0.3)
        #expect(engine.type("A", at: 0.32) == AltModeEngine.Result(swallow: true, event: nil))
        #expect(engine.type("C", at: 0.34) == AltModeEngine.Result(swallow: true, event: nil))
        #expect(engine.isInAltMode)
        let landed = engine.setCollapsedGroups([alignment, cells], at: ["H"], now: 0.6)
        #expect(landed.events.count == 3)
        #expect(landed.events.first == .groupOpened(alignment, nextKeys: ["1", "A", "W", "Z"]))
        #expect(landed.events.dropFirst().first == .progressed(typed: ["H", "A"], nextKeys: ["C"]))
        guard case .fired(let match)? = landed.events.last else {
            Issue.record("the replayed A C did not run H A C")
            return
        }
        #expect(match.keys == ["H", "A", "C"])
        #expect(!engine.isInAltMode)
    }

    /// Alt H Z A B straight through: B (Borders, a drop-down in Font) is replayed after
    /// Alignment's letter. The reading for H B opens Alignment first (it is the group just typed
    /// and nothing opened it), then the drop-down step closes it and the engine hears so, as
    /// when typed slowly; Esc then opens nothing.
    @Test func aReplayedDropDownKeyGoesAsWhenTypedSlowly() throws {
        let table = try homeTable([sequence("H B A", tips: ["Home", "Borders", "AXMenuItem:All Borders"])])
        var engine = AltModeEngine(table: table)
        _ = engine.setExcelFrontmost(true)
        engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.2)
        _ = engine.type("Z", at: 0.25)
        _ = engine.type("A", at: 0.3)
        _ = engine.type("B", at: 0.32)
        let landed = engine.setCollapsedGroups([alignment, cells], at: ["H"], now: 0.6)
        #expect(landed.events == [
            .groupOpened(alignment, nextKeys: ["1", "A", "B", "W", "Z"]),
            .progressed(typed: ["H", "B"], nextKeys: ["A"]),
        ])
        #expect(engine.openGroup == alignment)
        // The H B reading: Alignment is the group just typed and nothing holds it, so it is
        // opened before the Borders step (a later reading would not open it).
        #expect(NarrowRibbon.opensBeforeDropDown(openGroup: engine.openGroup, opening: true, held: false))
        #expect(!NarrowRibbon.opensBeforeDropDown(openGroup: engine.openGroup, opening: false, held: false))
        #expect(!NarrowRibbon.opensBeforeDropDown(openGroup: engine.openGroup, opening: true, held: true))
        #expect(!NarrowRibbon.opensBeforeDropDown(openGroup: nil, opening: true, held: false))
        // Borders is not in Alignment: the drop-down step closed it and told the engine.
        let closed = engine.groupDidClose(alignment)
        #expect(closed)
        // Esc goes back to H with no group counted open: no reading opens one.
        #expect(engine.escape(at: 0.8).event == .progressed(typed: ["H"], nextKeys: ["1", "A", "B", "W", "Z"]))
        #expect(engine.openGroup == nil)
        #expect(NarrowRibbon.groupStep(openGroup: engine.openGroup, opening: false, held: false, heldShowing: false) == .none)
    }

    @Test func atMostFourKeysWaitBehindAHeldGroupLetter() throws {
        var engine = try engineBeforeTheReading()
        _ = engine.type("Z", at: 0.25)
        _ = engine.type("A", at: 0.3)
        for (index, key) in ["A", "W", "1", "X"].enumerated() {
            #expect(engine.type(key, at: 0.31 + Double(index) * 0.01).event == nil)
        }
        // A fifth beeps and is not kept.
        #expect(engine.type("C", at: 0.4).event == .ignored(typed: ["H", "Z"]))
    }

    /// The reading lands with no such group: the held letter and the keys after it are
    /// dropped with a single beep, and none of them runs a tab command.
    @Test func heldKeysAreDroppedWithOneBeepWhenNoGroupIsFound() throws {
        var engine = try engineBeforeTheReading()
        _ = engine.type("Z", at: 0.25)
        _ = engine.type("X", at: 0.3) // no group by X
        _ = engine.type("W", at: 0.32) // Home's Wrap Text must not run
        _ = engine.type("1", at: 0.34) // nor Bold
        let landed = engine.setCollapsedGroups([alignment, cells], at: ["H"], now: 0.6)
        #expect(landed.events == [.ignored(typed: ["H", "Z"])])
        #expect(engine.isInAltMode)
        #expect(engine.openGroup == nil)
    }

    @Test func escClearsTheHeldKeys() throws {
        var engine = try engineBeforeTheReading()
        _ = engine.type("Z", at: 0.25)
        _ = engine.type("A", at: 0.3)
        _ = engine.type("A", at: 0.32)
        _ = engine.type("C", at: 0.34)
        #expect(engine.escape(at: 0.4).event == .progressed(typed: ["H"], nextKeys: ["1", "A", "W", "Z"]))
        // Typed again after Esc, Z A now waits on its own; the old A C are gone.
        _ = engine.type("Z", at: 0.5)
        _ = engine.type("A", at: 0.55)
        let landed = engine.setCollapsedGroups([alignment], at: ["H"], now: 0.6)
        #expect(landed.events == [.groupOpened(alignment, nextKeys: ["1", "A", "W", "Z"])])
    }

    /// A tab reading that failed (Word with a slow ribbon) is not "read, no groups": Z stays
    /// the lead and the letter after it is held, never run as a Home command. If the reading
    /// just past Z fails too, the held letter beeps.
    @Test func aFailedReadingKeepsZAsTheLead() throws {
        var engine = try engineBeforeTheReading()
        // The reading at H failed: the app records nothing at the tab's level.
        #expect(engine.groupReadingFailed(at: ["H"]).isEmpty)
        #expect(engine.type("Z", at: 0.3).event == .progressed(typed: ["H", "Z"], nextKeys: []))
        #expect(engine.type("W", at: 0.35) == AltModeEngine.Result(swallow: true, event: nil))
        // The reading at H Z fails as well: one beep, nothing runs, still in Alt mode.
        #expect(engine.groupReadingFailed(at: ["H"]) == [.ignored(typed: ["H", "Z"])])
        #expect(engine.isInAltMode)
        // A letter typed after Z now beeps at once (nothing is on its way to resolve it).
        #expect(engine.type("W", at: 0.4).event == .ignored(typed: ["H", "Z"]))
        // Esc, and Z is still the lead (the tab's groups are still not known).
        #expect(engine.escape(at: 0.5).event == .progressed(typed: ["H"], nextKeys: ["1", "A", "W", "Z"]))
    }

    /// The reading lands and has no group by that letter (a wide window, or none such): a beep,
    /// and the letter is never passed on as a command.
    @Test func theReadingLandingWithNoSuchGroupBeeps() throws {
        var engine = try engineBeforeTheReading()
        _ = engine.type("Z", at: 0.25)
        _ = engine.type("W", at: 0.3) // Home's "W" (Wrap Text) must not run
        let landed = engine.setCollapsedGroups([], at: ["H"])
        #expect(landed.taken)
        #expect(landed.events == [.ignored(typed: ["H", "Z"])])
        #expect(engine.openGroup == nil)
        #expect(engine.isInAltMode)
        // Now known: a letter after the lead beeps at once; Esc steps back to the tab, where
        // Z is no longer a key (no groups) and W is Wrap Text.
        #expect(engine.type("W", at: 0.4).event == .ignored(typed: ["H", "Z"]))
        #expect(engine.escape(at: 0.5).event == .progressed(typed: ["H"], nextKeys: ["1", "A", "W"]))
        #expect(engine.type("W", at: 0.6).event?.isFired == true)
    }

    /// A wide window: the tab's reading has landed with no collapsed groups. Z typed by mistake
    /// beeps and stays at the tab, as before group KeyTips existed, so W then runs Wrap Text.
    @Test func readingLandedWithNoGroupsZBeepsThenWRunsWrapText() throws {
        var engine = try engineBeforeTheReading()
        let landed = engine.setCollapsedGroups([], at: ["H"])
        #expect(landed.taken)
        #expect(landed.events.isEmpty)
        #expect(engine.type("Z", at: 0.3).event == .ignored(typed: ["H"]))
        guard case .fired(let match)? = engine.type("W", at: 0.4).event else {
            Issue.record("H W did not fire")
            return
        }
        #expect(match.keys == ["H", "W"])
    }

    @Test func escWhileALetterWaitsDropsIt() throws {
        var engine = try engineBeforeTheReading()
        _ = engine.type("Z", at: 0.25)
        _ = engine.type("A", at: 0.3)
        _ = engine.escape(at: 0.35)
        // The reading for H lands with the session back at H: nothing opens.
        let landed = engine.setCollapsedGroups([alignment], at: ["H"])
        #expect(landed.taken)
        #expect(landed.events.isEmpty)
        #expect(engine.openGroup == nil)
    }

    @Test func aReadingForAnotherLevelIsRefused() throws {
        var engine = try engineBeforeTheReading()
        _ = engine.type("A", at: 0.25)
        // At H A the session has left the tab's level: the late reading is dropped.
        let late = engine.setCollapsedGroups([alignment], at: ["H"])
        #expect(!late.taken)
        #expect(late.events.isEmpty)
        #expect(engine.collapsedGroups.isEmpty)
    }
}

@Suite struct ExcelViewGroups {
    @Test func excelViewShowIsZS() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let table = try SequenceTable(jsonData: Data(contentsOf: root.appendingPathComponent("Resources/sequences.json")))
        let prefix = try #require(table.tabKeys("View"))
        let keys = NarrowRibbon.groupKeys(app: "excel", tab: "View", prefix: prefix, table: table)
        #expect(keys.first { $0.name == "Show" }?.label == "ZS")
    }
}
