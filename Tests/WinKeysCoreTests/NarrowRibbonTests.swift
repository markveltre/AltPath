import Foundation
import Testing
@testable import WinKeysCore

@Suite struct NarrowRibbonTests {
    private typealias Button = NarrowRibbon.Button

    @Test func iconOnlyButtonMatchesByHelpOnlyLoosely() {
        let center = RibbonControlName("Center")
        #expect(!center.matches(title: "", description: "", help: "Center"))
        #expect(center.matchesLoosely(title: "", description: "", help: "Center"))
        // Title or description still win: a labelled button is never matched by its help.
        #expect(!center.matchesLoosely(title: "Align Left", description: "", help: "Center"))
        #expect(!center.matchesLoosely(title: "", description: "Wrap Text", help: "Center"))
        #expect(center.matchesLoosely(title: "", description: "Center", help: ""))
        // A name that already uses help as its qualifier never treats help as the name.
        let view = RibbonControlName("View@View Gridlines")
        #expect(!view.matchesLoosely(title: "", description: "", help: "View"))
        #expect(view.matchesLoosely(title: "View", description: "", help: "View Gridlines"))
    }

    @Test func buttonLabelFallsBackToDescriptionThenHelp() {
        #expect(Button(role: "AXMenuButton", title: "Alignment").label == "Alignment")
        #expect(Button(role: "AXMenuButton", title: "", description: "Number").label == "Number")
        #expect(Button(role: "AXMenuButton", title: "", help: "Font").label == "Font")
    }

    @Test func likelyGroupComesFirstThenOtherGroupsInRibbonOrder() {
        let buttons = [
            Button(role: "AXMenuButton", title: "Font"),
            Button(role: "AXMenuButton", title: "Number"),
            Button(role: "AXMenuButton", title: "Alignment"),
            Button(role: "AXMenuButton", title: "Cells"),
        ]
        let order = NarrowRibbon.candidates(buttons, wanted: RibbonControlName("Center"), app: "excel", tab: "Home", commands: [])
        #expect(order == [2, 0, 1, 3])
        // Word puts Center in Paragraph.
        let word = [Button(role: "AXMenuButton", title: "Font"), Button(role: "AXMenuButton", title: "Paragraph")]
        #expect(NarrowRibbon.candidates(word, wanted: RibbonControlName("Center"), app: "word", tab: "Home", commands: []) == [1, 0])
    }

    @Test func neverOffersCommandsBoxesPlainButtonsOrTheWantedControl() {
        let buttons = [
            Button(role: "AXButton", title: "Bold"),                         // plain button, not a group: a command
            Button(role: "AXMenuButton", title: "Format"),                   // pressed by the file: a command
            Button(role: "AXPopUpButton", title: "", description: "Number", hasValue: true), // a box showing a value
            Button(role: "AXMenuButton", title: "Center"),                   // the wanted control itself
            Button(role: "AXButton", title: "Alignment"),                    // plain button named after a group: allowed
            Button(role: "AXMenuButton", title: "Mystery"),                  // other drop-down: maybe a split button, never
            Button(role: "AXCheckBox", title: "Editing"),                    // not a button role
        ]
        let order = NarrowRibbon.candidates(buttons, wanted: RibbonControlName("Center"), app: "excel", tab: "Home", commands: ["Format", "Bold"])
        #expect(order == [4])
    }

    @Test func otherDropDownsAreNeverOpened() {
        let wide = [Button(role: "AXMenuButton", title: "Conditional Formatting"), Button(role: "AXMenuButton", title: "Mystery")]
        #expect(NarrowRibbon.candidates(wide, wanted: RibbonControlName("Center"), app: "excel", tab: "Home", commands: []).isEmpty)
        #expect(!NarrowRibbon.looksSqueezed(wide, app: "excel", tab: "Home", commands: []))
        let narrow = wide + [Button(role: "AXMenuButton", title: "Alignment")]
        #expect(NarrowRibbon.looksSqueezed(narrow, app: "excel", tab: "Home", commands: []))
        #expect(NarrowRibbon.candidates(narrow, wanted: RibbonControlName("Center"), app: "excel", tab: "Home", commands: []) == [2])
    }

    @Test func aGroupNameUsedAsACommandIsNeitherEvidenceNorCandidate() {
        // Excel's Page Layout has a "Themes" drop-down (P T) as well as a Themes group.
        let buttons = [Button(role: "AXMenuButton", title: "Themes")]
        #expect(!NarrowRibbon.looksSqueezed(buttons, app: "excel", tab: "Page Layout", commands: ["Themes"]))
        #expect(NarrowRibbon.candidates(buttons, wanted: RibbonControlName("Margins"), app: "excel", tab: "Page Layout", commands: ["Themes"]).isEmpty)
    }

    @Test func candidatesAreCapped() {
        let names = ["Clipboard", "Font", "Alignment", "Number", "Styles", "Cells", "Editing", "Analysis"]
        let buttons = names.map { Button(role: "AXMenuButton", title: $0) }
        #expect(NarrowRibbon.candidates(buttons, wanted: RibbonControlName("X"), app: "excel", tab: "Home", commands: []).count == NarrowRibbon.candidateCap)
    }

    @Test func controlNamesComeFromActionsAndTipsButNotMenuItems() throws {
        let table = try SequenceTable(sequences: [
            KeySequence(keys: ["H", "O", "I"], name: "AutoFit", action: SequenceAction(type: "ribbon", tab: "Home", control: "Format", role: "AXMenuButton", item: "AutoFit Column Width"),
                        enabled: true, tips: ["Home", "AXMenuButton:Format", "AXMenuItem:AutoFit Column Width"]),
            KeySequence(keys: ["H", "F", "P"], name: "Painter", action: SequenceAction(type: "log"), enabled: true, tips: ["Home", "", "AXCheckBox:Format Painter"]),
            KeySequence(keys: ["P", "V", "G"], name: "Gridlines", action: SequenceAction(type: "ribbon", tab: "Page Layout", control: "View@View Gridlines"), enabled: true, tips: ["Page Layout", "View"]),
        ])
        #expect(table.ribbonControlNames(onTab: "Home") == ["Format", "Format Painter"])
        #expect(table.ribbonControlNames(onTab: "Page Layout") == ["View"])
    }

    @Test func shippedFilesNeverNameAHomeGroupAsACommand() throws {
        // Otherwise that group's collapsed button would never be opened.
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for (app, file) in [("excel", "sequences"), ("word", "sequences-word"), ("powerpoint", "sequences-powerpoint")] {
            let table = try SequenceTable(jsonData: Data(contentsOf: root.appendingPathComponent("Resources/\(file).json")))
            // Word's H L C opens a drop-down named "Styles" (the Styles gallery's own button):
            // a command, so it is rightly never opened as a group.
            let known: Set<String> = app == "word" ? ["Styles"] : []
            let clash = NarrowRibbon.groupNames(app: app, tab: "Home").intersection(table.ribbonControlNames(onTab: "Home")).subtracting(known)
            #expect(clash.isEmpty, "\(app): \(clash)")
        }
    }
}

@Suite struct CollapsedRibbonTests {
    @Test func onlyATabsOnlyRibbonWithNoCommandsAreaIsCollapsed() {
        let tabs = ["AXRadioButton", "AXRadioButton", "AXGroup"]
        #expect(NarrowRibbon.ribbonLooksCollapsed(height: 36, childRoles: tabs))
        // Mid-swap on an open ribbon: no commands area for a moment, but full height.
        #expect(!NarrowRibbon.ribbonLooksCollapsed(height: 140, childRoles: tabs))
        #expect(!NarrowRibbon.ribbonLooksCollapsed(height: 36, childRoles: tabs + ["AXScrollArea"]))
        #expect(!NarrowRibbon.ribbonLooksCollapsed(height: 0, childRoles: tabs))
        #expect(!NarrowRibbon.ribbonLooksCollapsed(height: 36, childRoles: ["AXGroup"]))
    }
}

@Suite struct GroupMatchTests {
    private typealias Button = NarrowRibbon.Button
    private let format = RibbonControlName("Format")

    @Test func twoFormatsKeepTheirOwnLikelyGroup() {
        #expect(NarrowRibbon.likely(app: "excel", control: format, role: "AXCheckBox") == "Clipboard")
        #expect(NarrowRibbon.likely(app: "excel", control: format, role: "AXMenuButton") == "Cells")
        #expect(NarrowRibbon.likely(app: "excel", control: format, role: nil) == nil)
        let buttons = [Button(role: "AXMenuButton", title: "Clipboard"), Button(role: "AXMenuButton", title: "Cells")]
        #expect(NarrowRibbon.candidates(buttons, wanted: format, role: "AXMenuButton", app: "excel", tab: "Home", commands: []) == [1, 0])
        #expect(NarrowRibbon.candidates(buttons, wanted: format, role: "AXCheckBox", app: "excel", tab: "Home", commands: []) == [0, 1])
    }

    @Test func insideAGroupTheRoleStillDecides() {
        // H O T asks for the Cells group's Format drop-down: Format Painter (a checkbox) and a
        // menu item titled Format are never taken for it.
        let inside: [(role: String, title: String, description: String, help: String)] = [
            ("AXCheckBox", "Format", "", ""),
            ("AXMenuItem", "Format", "", ""),
            ("AXMenuButton", "Format", "", ""),
        ]
        #expect(NarrowRibbon.matchesInGroup(inside, wanted: format, roles: ["AXMenuButton"]) == [2])
        #expect(NarrowRibbon.matchesInGroup(inside, wanted: format, roles: ["AXCheckBox"]) == [0])
        #expect(NarrowRibbon.matchesInGroup(Array(inside.prefix(2)), wanted: format, roles: ["AXMenuButton"]).isEmpty)
        // Without a role (the name is unique on the wide ribbon), the wide ribbon's roles only:
        // both Formats match, so nothing would be pressed.
        let wide: Set<String> = ["AXButton", "AXRadioButton", "AXCheckBox", "AXMenuButton", "AXComboBox", "AXPopUpButton", "AXIncrementor", "AXTextField"]
        #expect(NarrowRibbon.matchesInGroup(inside, wanted: format, roles: wide) == [0, 2])
    }

    @Test func helpTextCountsOnlyWhenNoStrictMatch() {
        let inside: [(role: String, title: String, description: String, help: String)] = [
            ("AXButton", "", "", "Center"),
            ("AXButton", "Center", "", ""),
        ]
        #expect(NarrowRibbon.matchesInGroup(inside, wanted: RibbonControlName("Center"), roles: ["AXButton"]) == [1])
        #expect(NarrowRibbon.matchesInGroup([inside[0]], wanted: RibbonControlName("Center"), roles: ["AXButton"]) == [0])
    }
}

@Suite struct EarlyStartTests {
    private typealias Button = NarrowRibbon.Button

    @Test func onlyTheControlsOwnCollapsedGroupCutsTheWaitShort() {
        // Insert may always show Text and Symbols collapsed: Table has no known group, so the
        // tab's full wait stands and a Table that draws late is found as before.
        let insert = [Button(role: "AXMenuButton", title: "Text"), Button(role: "AXMenuButton", title: "Symbols")]
        #expect(!NarrowRibbon.startsEarly(insert, wanted: RibbonControlName("Table"), role: nil, app: "excel", tab: "Insert", commands: []))
        // Home with Alignment collapsed: Center may start early; Bold (Font group, shown) may not.
        let home = [Button(role: "AXMenuButton", title: "Alignment")]
        #expect(NarrowRibbon.startsEarly(home, wanted: RibbonControlName("Center"), role: nil, app: "excel", tab: "Home", commands: []))
        #expect(!NarrowRibbon.startsEarly(home, wanted: RibbonControlName("Bold"), role: nil, app: "excel", tab: "Home", commands: []))
        // The group named as a command never counts.
        #expect(!NarrowRibbon.startsEarly(home, wanted: RibbonControlName("Center"), role: nil, app: "excel", tab: "Home", commands: ["Alignment"]))
    }
}
