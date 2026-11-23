import CoreGraphics
import Foundation
import Testing
@testable import WinKeysCore

/// Letters typed inside an open dialog: the "dialogs" section of the sequence file, the
/// decision to start Alt mode in a dialog, the engine's table swap and the gate.
private func file(sequences: String = #"{ "keys": "H K", "name": "Comma", "action": { "type": "log" }, "enabled": false }"#, dialogs: String) -> Data {
    Data(#"{ "sequences": [\#(sequences)], "dialogs": { \#(dialogs) } }"#.utf8)
}

private let pasteSpecial = #"""
    "Paste Special": { "marker": "Transpose", "letters": [
      { "keys": "V", "name": "Values", "action": { "type": "dialog", "press": "Values" }, "tips": ["AXRadioButton:Values"], "enabled": true },
      { "keys": "t", "name": "Formats", "action": { "type": "dialog", "press": "Formats" }, "tips": ["Formats"], "enabled": false, "reason": "untested" },
      { "keys": "L", "name": "Paste link", "action": { "type": "dialog", "press": "Paste Link" }, "enabled": true }
    ] }
    """#

/// One dialog table holding just `letters` (no marker unless `marker` is given).
private func dialog(_ letters: String, marker: String? = nil) -> String {
    #""Paste Special": { \#(marker.map { #""marker": "\#($0)", "# } ?? "")"letters": [ \#(letters) ] }"#
}

private let dialogKeyCodes: [String: UInt16] = ["H": 4, "K": 40, "V": 9, "T": 17, "X": 7]

extension AltModeEngine {
    fileprivate mutating func tap(at time: Double, arm: () -> ArmChoice) -> Result {
        _ = handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: true, modifiers: [.option]), at: time, arm: arm)
        return handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: false, modifiers: []), at: time + 0.1, arm: arm)
    }

    fileprivate mutating func key(_ key: String, at time: Double) -> Result {
        handle(.keyDown(keyCode: dialogKeyCodes[key]!, characters: key.lowercased(), isRepeat: false, modifiers: []), at: time)
    }
}

@Suite struct DialogSectionParsing {
    @Test func loadsEachDialogsLettersAsItsOwnTable() throws {
        let table = try SequenceTable(jsonData: file(dialogs: pasteSpecial))
        #expect(table.sequences.map(\.keys) == [["H", "K"]])
        let dialog = try #require(table.dialogs["Paste Special"])
        #expect(dialog.dialogTitle == "Paste Special")
        #expect(dialog.dialogMarker == "Transpose")
        #expect(table.dialogTitle == nil)
        #expect(table.dialogMarker == nil)
        #expect(dialog.sequences.map(\.keys) == [["V"], ["T"], ["L"]])
        #expect(dialog.sequences[0].action.route == .dialog(title: "Paste Special", press: "Values", marker: "Transpose"))
        #expect(dialog.sequences[0].action.dialogMarker == "Transpose")
        #expect(dialog.sequences[0].recordKey == "Paste Special: V")
        #expect(table.sequences[0].recordKey == "H K")
        #expect(table.allSequences.map(\.recordKey) == ["H K", "Paste Special: V", "Paste Special: T", "Paste Special: L"])
        // The main table's letters are not the dialog's, and the other way round.
        #expect(table.lookup(["V"]) == .invalid)
        #expect(dialog.lookup(["H"]) == .invalid)
        #expect(dialog.hints(after: []) == [
            HintItem(key: "L", label: "Paste link", kind: .command),
            HintItem(key: "T", label: "Formats", kind: .off),
            HintItem(key: "V", label: "Values", kind: .command),
        ])
    }

    @Test func aDialogsTipsNameItsOwnControls() throws {
        let dialog = try #require(try SequenceTable(jsonData: file(dialogs: pasteSpecial)).dialogs["Paste Special"])
        #expect(dialog.tipAnchor(for: ["V"]) == .control(tab: "Paste Special", title: "Values", role: "AXRadioButton"))
        #expect(dialog.tipAnchor(for: ["T"]) == .control(tab: "Paste Special", title: "Formats", role: nil))
        #expect(dialog.tipAnchor(for: ["L"]) == nil)
        #expect(dialog.tab(after: ["V"]) == nil)
        #expect(dialog.dropDown(after: ["V"]) == nil)

        // The badge goes on the dialog's own control, over its left edge; a key with no tip goes to the panel.
        let values = RibbonElement(title: "Values", role: "AXRadioButton", frame: CGRect(x: 100, y: 200, width: 80, height: 18), tab: "Paste Special", inDialog: true)
        let other = RibbonElement(title: "Values", role: "AXRadioButton", frame: CGRect(x: 100, y: 300, width: 80, height: 18), tab: "Home")
        let placed = KeyTipLayout.place(
            items: dialog.hints(after: []), after: [], table: dialog, elements: [values, other], visible: CGRect(x: 0, y: 0, width: 600, height: 600))
        #expect(placed.badges == [KeyTipBadge(key: "V", isOff: false, anchor: CGPoint(x: 108, y: 211.5))])
        #expect(placed.panel.map(\.key) == ["L", "T"])
    }

    @Test func rejectsMalformedDialogEntries() {
        func entry(_ action: String, keys: String = "V", tips: String = "[]", marker: String? = nil) -> String {
            dialog(#"{ "keys": "\#(keys)", "name": "bad", "action": \#(action), "tips": \#(tips), "enabled": false }"#, marker: marker)
        }
        let badActions = [
            #"{ "type": "dialog" }"#,
            #"{ "type": "dialog", "press": "" }"#,
            #"{ "type": "menu", "menu": ["Edit", "Paste Special..."] }"#,
            #"{ "type": "ribbon", "tab": "Home", "control": "Paste" }"#,
            #"{ "type": "log" }"#,
            // Written by hand, the dialog must be the table's own.
            #"{ "type": "dialog", "press": "Values", "dialog": "Format Cells" }"#,
            // ...and so must its marker: none written by hand where the table has none.
            #"{ "type": "dialog", "press": "Values", "dialogMarker": "Transpose" }"#,
        ]
        for action in badActions {
            #expect(throws: SequenceFileError.badAction(name: "bad"), "\(action)") {
                try SequenceTable(jsonData: file(dialogs: entry(action)))
            }
        }
        // A hand-written marker other than the table's.
        #expect(throws: SequenceFileError.badAction(name: "bad")) {
            try SequenceTable(jsonData: file(dialogs: entry(#"{ "type": "dialog", "press": "Values", "dialogMarker": "Skip blanks" }"#, marker: "Transpose")))
        }
        // The same one is fine.
        #expect(throws: Never.self) {
            try SequenceTable(jsonData: file(dialogs: entry(#"{ "type": "dialog", "press": "Values", "dialogMarker": "Transpose" }"#, marker: "Transpose")))
        }
        // An empty marker would match nothing: refused rather than shipped as a dialog that never arms.
        #expect(throws: SequenceFileError.badDialog("Paste Special")) {
            try SequenceTable(jsonData: file(dialogs: entry(#"{ "type": "dialog", "press": "Values" }"#, marker: "")))
        }
        #expect(throws: SequenceFileError.badKeys(name: "bad", keys: "VV")) {
            try SequenceTable(jsonData: file(dialogs: entry(#"{ "type": "dialog", "press": "Values" }"#, keys: "VV")))
        }
        // A dialog's letters are single letters, not digits.
        #expect(throws: SequenceFileError.badKeys(name: "bad", keys: "1")) {
            try SequenceTable(jsonData: file(dialogs: entry(#"{ "type": "dialog", "press": "Values" }"#, keys: "1")))
        }
        #expect(throws: SequenceFileError.badKeys(name: "bad", keys: "V Z")) {
            try SequenceTable(jsonData: file(dialogs: entry(#"{ "type": "dialog", "press": "Values" }"#, keys: "V Z")))
        }
        #expect(throws: SequenceFileError.badTips(name: "bad")) {
            try SequenceTable(jsonData: file(dialogs: entry(#"{ "type": "dialog", "press": "Values" }"#, tips: #"["Values", "Formats"]"#)))
        }
        #expect(throws: SequenceFileError.badDialog("Paste Special")) {
            try SequenceTable(jsonData: file(dialogs: dialog("")))
        }
        #expect(throws: SequenceFileError.badDialog("")) {
            try SequenceTable(jsonData: file(dialogs: #""": { "letters": [ { "keys": "V", "name": "x", "action": { "type": "dialog", "press": "Values" }, "enabled": false } ] }"#))
        }
        // The old list form is not read: a dialog needs its object with "letters".
        #expect(throws: (any Error).self) {
            try SequenceTable(jsonData: file(dialogs: #""Paste Special": [ { "keys": "V", "name": "x", "action": { "type": "dialog", "press": "Values" }, "enabled": false } ]"#))
        }
        #expect(throws: SequenceFileError.self) {
            try SequenceTable(jsonData: file(dialogs: #""Paste Special": "Values""#))
        }
        // Dialog fields on a main-list entry of any type: refused at load, so its record can
        // never be filed under a dialog's name.
        for stray in [
            #"{ "type": "menu", "menu": ["Edit", "Paste Special..."], "dialog": "Paste Special" }"#,
            #"{ "type": "menu", "menu": ["Edit", "Paste Special..."], "dialogMarker": "Transpose" }"#,
            #"{ "type": "log", "press": "Values" }"#,
        ] {
            #expect(throws: SequenceFileError.badAction(name: "stray"), "\(stray)") {
                try SequenceTable(jsonData: file(sequences: #"{ "keys": "V", "name": "stray", "action": \#(stray), "enabled": false }"#, dialogs: pasteSpecial))
            }
        }
        // Nor can a table be built in code with one.
        #expect(throws: SequenceFileError.badAction(name: "stray")) {
            try SequenceTable(sequences: [KeySequence(keys: ["V"], name: "stray",
                action: SequenceAction(type: "menu", menu: ["Edit", "Paste Special..."], dialog: "Paste Special"), enabled: false)])
        }
        // A dialog action anywhere but in its dialog's table.
        #expect(throws: SequenceFileError.badAction(name: "stray")) {
            try SequenceTable(jsonData: file(
                sequences: #"{ "keys": "V", "name": "stray", "action": { "type": "dialog", "press": "Values", "dialog": "Paste Special" }, "enabled": false }"#,
                dialogs: pasteSpecial))
        }
    }

    @Test func prefixRulesApplyWithinEachDialogTableOnly() throws {
        #expect(throws: SequenceFileError.conflict("one", "two")) {
            try SequenceTable(jsonData: file(dialogs: dialog(#"""
                  { "keys": "V", "name": "one", "action": { "type": "dialog", "press": "Values" }, "enabled": false },
                  { "keys": "V", "name": "two", "action": { "type": "dialog", "press": "Formats" }, "enabled": false }
                """#)))
        }
        // The same letter in the main table and in a dialog's table is no clash: they are never typed together.
        let table = try SequenceTable(jsonData: file(
            sequences: #"{ "keys": "V Z", "name": "Zoom", "action": { "type": "log" }, "enabled": false }"#, dialogs: pasteSpecial))
        #expect(table.lookup(["V"]) == .prefix(nextKeys: ["Z"]))
        #expect(table.dialogs["Paste Special"]?.lookup(["V"]) != .invalid)
    }

    @Test func theRouteIsAnActionThatRunsSomething() {
        let route = ActionRoute.dialog(title: "Paste Special", press: "Values", marker: nil)
        #expect(route.summary == "Option in the open dialog")
        #expect(route.runsAction)
        let action = SequenceAction(type: "dialog", press: "Values", dialog: "Paste Special")
        #expect(action.route == route)
        let marked = SequenceAction(type: "dialog", press: "Values", dialog: "Paste Special", dialogMarker: "Transpose")
        #expect(marked.route == .dialog(title: "Paste Special", press: "Values", marker: "Transpose"))
        #expect(SequenceAction(type: "dialog", press: "Values", dialog: "Paste Special", dialogMarker: "").route == nil)
        #expect(KeySequence(keys: ["V"], name: "Values", action: action, enabled: true).runsAction)
        #expect(!KeySequence(keys: ["V"], name: "Values", action: action, enabled: false).runsAction)
        // Without its dialog (only ever filled in from the table it is listed under) it is unusable.
        #expect(SequenceAction(type: "dialog", press: "Values").route == nil)
    }
}

@Suite struct DialogGate {
    private let dialogV = KeySequence(keys: ["V"], name: "Values", action: SequenceAction(type: "dialog", press: "Values", dialog: "Paste Special"), enabled: true)
    private let mainV = KeySequence(keys: ["V"], name: "Values", action: SequenceAction(type: "menu", menu: ["Edit", "Paste Special..."], then: ["Values"]), enabled: true)

    private func passing(_ sequence: KeySequence) -> SelfTestResults.Record {
        .init(keys: sequence.recordKey, fingerprint: sequence.fingerprint(check: "c", runner: "r"), check: "c", runner: "r", result: "dialog verified", detail: "")
    }

    @Test func aDialogLetterAndAMainTableLetterNeverShareAPass() {
        #expect(dialogV.fingerprint(check: "c", runner: "r") != mainV.fingerprint(check: "c", runner: "r"))
        #expect(dialogV.recordKey != mainV.recordKey)
        // A pass earned by the main table's "V" does not switch the dialog's "V" on, nor the other way round.
        #expect(!SelfTestResults(records: [passing(mainV)]).passes(dialogV, check: "c", runner: "r"))
        #expect(!SelfTestResults(records: [passing(dialogV)]).passes(mainV, check: "c", runner: "r"))
        // Even a record filed under the other one's name with the right fingerprint does not count.
        var misfiled = passing(dialogV)
        misfiled.keys = "V"
        #expect(!SelfTestResults(records: [misfiled]).passes(dialogV, check: "c", runner: "r"))
        #expect(SelfTestResults(records: [passing(dialogV)]).passes(dialogV, check: "c", runner: "r"))
        // Another dialog's "V" pressing the same title is another entry too.
        let otherDialog = KeySequence(keys: ["V"], name: "Values", action: SequenceAction(type: "dialog", press: "Values", dialog: "Paste Name"), enabled: true)
        #expect(otherDialog.fingerprint(check: "c", runner: "r") != dialogV.fingerprint(check: "c", runner: "r"))
        #expect(dialogV.fingerprint(check: "c", runner: "r") != KeySequence(
            keys: ["V"], name: "Values", action: SequenceAction(type: "dialog", press: "Formats", dialog: "Paste Special"), enabled: true).fingerprint(check: "c", runner: "r"))
        // A pass is for the marker it was earned with: adding or changing the marker needs a new run.
        func marked(_ marker: String?) -> String {
            KeySequence(keys: ["V"], name: "Values", action: SequenceAction(type: "dialog", press: "Values", dialog: "Paste Special", dialogMarker: marker), enabled: true)
                .fingerprint(check: "c", runner: "r")
        }
        #expect(marked(nil) == dialogV.fingerprint(check: "c", runner: "r"))
        #expect(marked("Transpose") != marked(nil))
        #expect(marked("Transpose") != marked("Skip blanks"))
    }

    @Test func dialogTablesAreGatedLikeTheMainTable() throws {
        let table = try SequenceTable(jsonData: file(dialogs: pasteSpecial))
        let values = try #require(table.dialogs["Paste Special"]?.sequences[0])
        let gatedWithout = table.gated(by: SelfTestResults(), runner: "r", check: { _ in "c" })
        #expect(gatedWithout.dialogs["Paste Special"]?.sequences.allSatisfy { !$0.enabled } == true)
        #expect(gatedWithout.dialogs["Paste Special"]?.sequences[0].reason == SequenceTable.untestedReason)
        #expect(gatedWithout.dialogs["Paste Special"]?.dialogTitle == "Paste Special")
        #expect(gatedWithout.dialogs["Paste Special"]?.dialogMarker == "Transpose")
        let gatedWith = table.gated(by: SelfTestResults(records: [passing(values)]), runner: "r", check: { _ in "c" })
        #expect(gatedWith.dialogs["Paste Special"]?.sequences.map(\.enabled) == [true, false, false])
        #expect(!table.gated(by: SelfTestResults(records: [passing(values)]), runner: "r2", check: { _ in "c" }).dialogs["Paste Special"]!.sequences[0].enabled)
    }
}

@Suite struct DialogArming {
    private func dialogWindow(_ title: String, focused: String? = "AXRadioButton") -> ArmingContext {
        var context = ArmingContext()
        context.windowRole = "AXWindow"
        context.windowSubrole = "AXDialog"
        context.windowTitle = title
        context.focusedElementRole = focused
        return context
    }

    /// The workbook window is the focused window; `topLevel` is what the focused element's
    /// AXTopLevelUIElement read gave (role, subrole, title), nil when it failed or was not asked.
    /// `onFocusedWindow`: a sheet's parent is the focused window (it is unless said otherwise).
    private func documentWindow(focused: String?, topLevel: (String?, String?, String?)? = nil, onFocusedWindow: Bool = true) -> ArmingContext {
        var context = ArmingContext()
        context.windowRole = "AXWindow"
        context.windowSubrole = "AXStandardWindow"
        context.windowTitle = "Book1"
        context.focusedElementRole = focused
        if let topLevel {
            context.topLevelRole = topLevel.0
            context.topLevelSubrole = topLevel.1
            context.topLevelTitle = topLevel.2
            context.topLevelOnFocusedWindow = onFocusedWindow && topLevel.0 == "AXSheet"
        }
        return context
    }

    private let listed: Set<String> = ["Paste Special"]

    @Test func aListedDialogGetsItsOwnLetters() {
        #expect(dialogWindow("Paste Special").decision(listedDialogs: listed) == .dialog("Paste Special"))
        var unknownSubrole = dialogWindow("Paste Special")
        unknownSubrole.windowSubrole = nil
        #expect(unknownSubrole.decision(listedDialogs: listed) == .dialog("Paste Special"))
        // A sheet on the workbook window, found as the focused element's top level.
        let sheet = documentWindow(focused: "AXRadioButton", topLevel: ("AXSheet", nil, "Paste Special"))
        #expect(sheet.decision(listedDialogs: listed) == .dialog("Paste Special"))
    }

    /// Letters start only for a dialog the press and badge code would find (`ExcelAX.dialog`):
    /// the focused window itself, or a sheet whose parent is the focused window.
    @Test func onlyTheDialogThePressWouldFindGetsLetters() {
        // A sheet on some other window: a dialog is up, but not where the press looks.
        #expect(documentWindow(focused: "AXRadioButton", topLevel: ("AXSheet", nil, "Paste Special"), onFocusedWindow: false)
            .decision(listedDialogs: listed) == .refuse)
        // A separate dialog window owning the focus while the workbook is the focused window.
        #expect(documentWindow(focused: "AXCheckBox", topLevel: ("AXWindow", "AXDialog", "Paste Special")).decision(listedDialogs: listed) == .refuse)
        // The focused window itself being the dialog: found by both.
        #expect(dialogWindow("Paste Special").decision(listedDialogs: listed) == .dialog("Paste Special"))
    }

    /// A focused dialog window whose top level came back as another element with the same
    /// role, subrole and title is the same dialog; one that differs is not.
    @Test func theFocusedDialogWindowIsItsOwnTopLevel() {
        var context = dialogWindow("Paste Special")
        #expect(context.topLevelIsTheFocusedWindow)
        context.topLevelRole = "AXWindow"
        context.topLevelSubrole = "AXDialog"
        context.topLevelTitle = "Paste Special"
        #expect(context.topLevelIsTheFocusedWindow)
        context.topLevelTitle = "Format Cells"
        #expect(!context.topLevelIsTheFocusedWindow)
        context.topLevelTitle = "Paste Special"
        context.topLevelRole = "AXSheet"
        #expect(!context.topLevelIsTheFocusedWindow)
    }

    /// A dialog with a marker gets its letters only once the focus check has seen the marker.
    @Test func aDialogWithAMarkerNeedsItConfirmedFirst() {
        var sheet = documentWindow(focused: "AXRadioButton", topLevel: ("AXSheet", nil, "Paste Special"))
        #expect(sheet.decision(listedDialogs: listed, needingMarker: listed) == .refuse)
        sheet.markerConfirmed = true
        #expect(sheet.decision(listedDialogs: listed, needingMarker: listed) == .dialog("Paste Special"))
        var window = dialogWindow("Paste Special")
        #expect(window.decision(listedDialogs: listed, needingMarker: listed) == .refuse)
        window.markerConfirmed = true
        #expect(window.decision(listedDialogs: listed, needingMarker: listed) == .dialog("Paste Special"))
        // Without a marker in the table, nothing to confirm.
        #expect(dialogWindow("Paste Special").decision(listedDialogs: listed, needingMarker: []) == .dialog("Paste Special"))
        // An unconfirmed marker never turns a dialog into the grid.
        #expect(sheet.decision(listedDialogs: [], needingMarker: []) == .refuse)
    }

    /// Only a real dialog refuses: a sheet, or a window whose subrole is AXDialog or
    /// AXSystemDialog. Floating panels, palettes and unknown windows are the document, as before.
    @Test func onlyARealDialogRefusesAndPanelsStayTheDocument() {
        for subrole in ["AXFloatingWindow", "AXSystemFloatingWindow", "AXUnknown", "AXStandardWindow"] {
            #expect(documentWindow(focused: "AXButton", topLevel: ("AXWindow", subrole, "Formatting Palette")).decision(listedDialogs: listed) == .document, "\(subrole)")
        }
        #expect(documentWindow(focused: "AXButton", topLevel: ("AXDrawer", nil, "x")).decision(listedDialogs: listed) == .document)
        for subrole in ArmingContext.dialogSubroles {
            #expect(documentWindow(focused: "AXButton", topLevel: ("AXWindow", subrole, "Format Cells")).decision(listedDialogs: listed) == .refuse, "\(subrole)")
        }
        #expect(documentWindow(focused: "AXButton", topLevel: ("AXSheet", nil, "Format Cells")).decision(listedDialogs: listed) == .refuse)
    }

    /// Word and PowerPoint list no dialogs: a sheet refuses, a floating panel is the document.
    @Test func wordAndPowerPointWithNoListedDialogs() {
        let wordRoles: Set<String> = ["AXTextArea", "AXLayoutArea"]
        for role in ["AXButton", "AXRadioButton"] {
            #expect(ArmingContext.asksTopLevel(focusedRole: role, documentRoles: wordRoles))
            #expect(documentWindow(focused: role, topLevel: ("AXSheet", nil, "Font")).decision(listedDialogs: []) == .refuse, "\(role)")
            #expect(documentWindow(focused: role, topLevel: ("AXWindow", "AXFloatingWindow", "Reviewing")).decision(listedDialogs: []) == .document, "\(role)")
            #expect(documentWindow(focused: role, topLevel: ("AXWindow", "AXDialog", "Font")).decision(listedDialogs: []) == .refuse, "\(role)")
        }
        // The document area itself is never asked about, so stays the document.
        #expect(!ArmingContext.asksTopLevel(focusedRole: "AXLayoutArea", documentRoles: wordRoles))
        #expect(documentWindow(focused: "AXLayoutArea").decision(listedDialogs: []) == .document)
    }

    @Test func everyOtherDialogStaysRefused() {
        #expect(dialogWindow("Format Cells").decision(listedDialogs: listed) == .refuse)
        #expect(dialogWindow("Paste special").decision(listedDialogs: listed) == .refuse)
        #expect(dialogWindow("Paste Special").decision(listedDialogs: []) == .refuse)
        #expect(dialogWindow("Paste Special").decision(listedDialogs: []) != .document)
        #expect(documentWindow(focused: "AXRadioButton", topLevel: ("AXSheet", nil, "Format Cells")).decision(listedDialogs: listed) == .refuse)
        #expect(documentWindow(focused: "AXRadioButton", topLevel: ("AXSheet", nil, "Paste Special")).decision(listedDialogs: []) == .refuse)
        // A sheet with no title read is no listed dialog.
        #expect(documentWindow(focused: "AXButton", topLevel: ("AXSheet", nil, nil)).decision(listedDialogs: listed) == .refuse)
        #expect(documentWindow(focused: "AXButton", topLevel: ("AXWindow", "AXSystemDialog", "Format Cells")).decision(listedDialogs: listed) == .refuse)
        var popover = dialogWindow("Paste Special")
        popover.windowRole = "AXPopover"
        #expect(popover.decision(listedDialogs: listed) == .refuse)
    }

    @Test func theUsualSafetyRulesStillRefuseInAListedDialog() {
        for role in ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField"] {
            #expect(dialogWindow("Paste Special", focused: role).decision(listedDialogs: listed) == .refuse, "\(role)")
            #expect(documentWindow(focused: role, topLevel: ("AXSheet", nil, "Paste Special")).decision(listedDialogs: listed) == .refuse, "\(role)")
        }
        var slow = dialogWindow("Paste Special")
        slow.timedOut = true
        #expect(slow.decision(listedDialogs: listed) == .refuse)
        var dragging = dialogWindow("Paste Special")
        dragging.mouseButtonDown = true
        #expect(dragging.decision(listedDialogs: listed) == .refuse)
        var spotlight = dialogWindow("Paste Special")
        spotlight.focusOwnedByAnotherApp = true
        #expect(spotlight.decision(listedDialogs: listed) == .refuse)
        #expect(ArmingContext().decision(listedDialogs: listed) == .refuse)
    }

    /// The regression the old child walk caused: an Option tap with the focus on a ribbon tab,
    /// a radio button or any other control of the workbook window is the app's, as before.
    @Test func anOrdinaryTapOnTheWorkbookWindowStillGetsTheAppsLetters() {
        for role in ["AXRadioButton", "AXCheckBox", "AXButton", "AXGroup", "AXList", "AXTabGroup", "AXMenuButton"] {
            // The top level is the workbook window itself (the probe then leaves these nil)...
            #expect(documentWindow(focused: role).decision(listedDialogs: listed) == .document, "\(role)")
            // ...or an ordinary window read back.
            #expect(documentWindow(focused: role, topLevel: ("AXWindow", "AXStandardWindow", "Book2")).decision(listedDialogs: listed) == .document, "\(role)")
            #expect(documentWindow(focused: role).decision(listedDialogs: []) == .document, "\(role)")
        }
        // A window whose subrole did not come back is not taken for a dialog.
        #expect(documentWindow(focused: "AXRadioButton", topLevel: ("AXWindow", nil, "Paste Special")).decision(listedDialogs: listed) == .document)
    }

    /// The top-level read failed or ran out of time: as before it existed, the document.
    @Test func aFailedTopLevelLookupFallsBackToTheDocument() {
        let failed = documentWindow(focused: "AXRadioButton", topLevel: (nil, nil, nil))
        #expect(failed.decision(listedDialogs: listed) == .document)
        #expect(failed.decision(listedDialogs: []) == .document)
        #expect(!failed.timedOut)
        // A role that came back with no title still says "sheet": refused, not the document.
        #expect(documentWindow(focused: "AXRadioButton", topLevel: ("AXSheet", nil, nil)).decision(listedDialogs: listed) == .refuse)
    }

    @Test func theGridStillGetsTheAppsLetters() {
        let grid = documentWindow(focused: "AXLayoutArea")
        #expect(grid.decision(listedDialogs: listed) == .document)
        #expect(grid.decision(listedDialogs: []) == .document)
    }

    /// Which focused roles get the one extra top-level read: all but the document's own area,
    /// text boxes (refused anyway) and no focus at all.
    @Test func theTopLevelIsAskedForEveryRoleButTheDocumentAndTextBoxes() {
        let documentRoles: Set<String> = ["AXLayoutArea", "AXTextArea"]
        #expect(!ArmingContext.asksTopLevel(focusedRole: nil, documentRoles: documentRoles))
        #expect(!ArmingContext.asksTopLevel(focusedRole: "AXLayoutArea", documentRoles: documentRoles))
        for role in ArmingContext.textEntryRoles {
            #expect(!ArmingContext.asksTopLevel(focusedRole: role, documentRoles: documentRoles), "\(role)")
        }
        for role in ["AXRadioButton", "AXCheckBox", "AXButton", "AXGroup", "AXList", "AXTable", "AXScrollArea", "AXUnknown", "AXPopUpButton"] {
            #expect(ArmingContext.asksTopLevel(focusedRole: role, documentRoles: documentRoles), "\(role)")
        }
        // With no document roles known (an unlisted app), the grid's role is asked too.
        #expect(ArmingContext.asksTopLevel(focusedRole: "AXLayoutArea", documentRoles: []))
    }
}

@Suite struct DialogSessions {
    private func engine() throws -> (AltModeEngine, SequenceTable) {
        let table = try SequenceTable(jsonData: file(
            sequences: #"{ "keys": "H K", "name": "Comma", "action": { "type": "log" }, "enabled": true }"#, dialogs: pasteSpecial))
        var engine = AltModeEngine(table: table)
        _ = engine.setExcelFrontmost(true)
        return (engine, try #require(table.dialogs["Paste Special"]))
    }

    @Test func aTapInAListedDialogStartsAltModeWithItsLetters() throws {
        var (engine, dialog) = try engine()
        #expect(engine.tap(at: 0, arm: { .dialog(dialog) }).event == .entered(nextKeys: ["L", "T", "V"]))
        #expect(engine.sessionTable?.dialogTitle == "Paste Special")
        #expect(engine.activeTable.dialogTitle == "Paste Special")
        // The app's own letters mean nothing here; like any key with no KeyTip, ignored.
        #expect(engine.key("H", at: 0.3) == AltModeEngine.Result(swallow: true, event: .ignored(typed: [])))
        let fired = engine.key("V", at: 0.4)
        #expect(fired == AltModeEngine.Result(swallow: true, event: .fired(dialog.sequences[0])))
        // Pressing the option runs like any action: keys held until it has finished.
        #expect(engine.isHoldingForAction)
        // Restored as soon as Alt mode is over.
        #expect(engine.activeTable.dialogTitle == nil)
        #expect(engine.sessionTable == nil)
        engine.actionFinished(engine.heldAction!.token)
        #expect(engine.tap(at: 1, arm: { .appTable }).event == .entered(nextKeys: ["H"]))
        #expect(engine.sessionTable == nil)
    }

    @Test func escapeEndsOnlyAltModeAndIsKeptFromTheDialog() throws {
        var (engine, dialog) = try engine()
        _ = engine.tap(at: 0, arm: { .dialog(dialog) })
        let esc = engine.handle(.keyDown(keyCode: KeyCode.escape, characters: "\u{1B}", isRepeat: false, modifiers: []), at: 0.3)
        // Swallowed: Excel never sees it, so the dialog stays open.
        #expect(esc == AltModeEngine.Result(swallow: true, event: .cancelled(.escape)))
        #expect(engine.activeTable.dialogTitle == nil)
        #expect(engine.tap(at: 1, arm: { .appTable }).event == .entered(nextKeys: ["H"]))
    }

    @Test func anAppSwitchOrAnotherTapRestoresTheAppsLetters() throws {
        var (engine, dialog) = try engine()
        _ = engine.tap(at: 0, arm: { .dialog(dialog) })
        #expect(engine.setExcelFrontmost(false) == .cancelled(.appSwitch))
        #expect(engine.activeTable.dialogTitle == nil)
        _ = engine.setExcelFrontmost(true)
        #expect(engine.tap(at: 1, arm: { .appTable }).event == .entered(nextKeys: ["H"]))
        #expect(engine.activeTable.dialogTitle == nil)

        // A letter that is switched off ends the session too, and nothing is held.
        _ = engine.key("X", at: 1.2) // ignored, still in Alt mode with the app's letters
        _ = engine.handle(.keyDown(keyCode: KeyCode.escape, characters: "\u{1B}", isRepeat: false, modifiers: []), at: 1.3)
        _ = engine.tap(at: 2, arm: { .dialog(dialog) })
        #expect(engine.key("T", at: 2.3).event == .fired(dialog.sequences[1]))
        #expect(!engine.isHoldingForAction)
        #expect(engine.activeTable.dialogTitle == nil)
    }

    /// Every way out of Alt mode drops the dialog's table, not only the ones that go through a reset.
    @Test func everyWayOutOfAltModeDropsTheDialogsTable() throws {
        let shift: Modifiers = [], command: Modifiers = [.command]
        let exits: [(String, (inout AltModeEngine) -> Void)] = [
            ("Cmd shortcut", { _ = $0.handle(.keyDown(keyCode: 8, characters: "c", isRepeat: false, modifiers: command), at: 0.3) }),
            ("Cmd pressed", { _ = $0.handle(.flagsChanged(keyCode: 55, optionKeyPressed: false, modifiers: command), at: 0.3) }),
            ("held key repeating", { _ = $0.handle(.keyDown(keyCode: 9, characters: "v", isRepeat: true, modifiers: shift), at: 0.3) }),
            ("Option tapped again", { _ = $0.handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: true, modifiers: [.option]), at: 0.3) }),
            ("scroll", { _ = $0.handle(.otherActivity, at: 0.3) }),
            ("click", { _ = $0.handle(.mouseDown, at: 0.3) }),
            ("letter that runs", { _ = $0.key("V", at: 0.3) }),
            ("letter that is off", { _ = $0.key("T", at: 0.3) }),
            ("Esc", { _ = $0.handle(.keyDown(keyCode: KeyCode.escape, characters: "\u{1B}", isRepeat: false, modifiers: []), at: 0.3) }),
            ("pause", { _ = $0.setPaused(true) }),
            ("tap interrupted", { _ = $0.tapInterrupted(at: 0.3) }),
        ]
        for (name, exit) in exits {
            var (engine, dialog) = try engine()
            _ = engine.tap(at: 0, arm: { .dialog(dialog) })
            #expect(engine.sessionTable != nil, "\(name)")
            exit(&engine)
            #expect(!engine.isInAltMode, "\(name)")
            #expect(engine.sessionTable == nil, "\(name)")
            #expect(engine.activeTable.dialogTitle == nil, "\(name)")
        }
        // A key with no KeyTip keeps the session, as it keeps Alt mode.
        var (engine, dialog) = try engine()
        _ = engine.tap(at: 0, arm: { .dialog(dialog) })
        _ = engine.key("X", at: 0.3)
        #expect(engine.sessionTable?.dialogTitle == "Paste Special")
    }

    /// With every letter of the dialog switched off (as they ship until the self-test passes
    /// them), an Option tap there does nothing, as before: no session that only swallows keys.
    @Test func aDialogWhoseLettersAreAllOffGetsNoAltMode() throws {
        let (engineWithTable, dialog) = try engine()
        var engine = engineWithTable
        let allOff = dialog.gated(by: SelfTestResults(), runner: "r", check: { _ in "c" })
        #expect(allOff.sequences.allSatisfy { !$0.runsAction })
        #expect(engine.tap(at: 0, arm: { .dialog(allOff) }) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.handle(.keyDown(keyCode: 36, characters: "\r", isRepeat: false, modifiers: []), at: 0.3) == .pass)
        #expect(engine.tap(at: 1, arm: { .dialog(dialog) }).event == .entered(nextKeys: ["L", "T", "V"]))
    }

    /// The keys a dialog itself answers to, as (name, key code, characters).
    private static let nonLetters: [(String, UInt16, String)] = [
        ("Return", 36, "\r"), ("Enter", 76, "\u{3}"), ("Tab", 48, "\t"), ("Space", 49, " "),
        ("Left", 123, "\u{F702}"), ("Right", 124, "\u{F703}"), ("Down", 125, "\u{F701}"), ("Up", 126, "\u{F700}"),
        ("Delete", 51, "\u{7F}"), ("Comma", 43, ","), ("1", 18, "1"), ("0", 29, "0"),
    ]

    private func press(_ keyCode: UInt16, _ characters: String, in engine: inout AltModeEngine, at time: Double) -> AltModeEngine.Result {
        engine.handle(.keyDown(keyCode: keyCode, characters: characters, isRepeat: false, modifiers: []), at: time)
    }

    /// Return, Tab, Space, an arrow...: in a dialog's session they end it and reach the
    /// dialog (Return is its OK button), and nothing is held or cooled down afterwards.
    @Test func aKeyThatIsNotALetterEndsTheSessionAndGoesToTheDialog() throws {
        for (name, keyCode, characters) in Self.nonLetters {
            var (engine, dialog) = try engine()
            _ = engine.tap(at: 0, arm: { .dialog(dialog) })
            #expect(press(keyCode, characters, in: &engine, at: 0.3) == AltModeEngine.Result(swallow: false, event: .cancelled(.passedToDialog)), "\(name)")
            #expect(!engine.isInAltMode, "\(name)")
            #expect(engine.sessionTable == nil, "\(name)")
            // Straight to idle: the next key, a Return straight after, goes through too.
            #expect(press(36, "\r", in: &engine, at: 0.35) == .pass, "\(name)")
            #expect(engine.key("V", at: 0.4) == .pass, "\(name)")
            // And an Option tap right after starts a new session.
            #expect(engine.tap(at: 0.5, arm: { .dialog(dialog) }).event == .entered(nextKeys: ["L", "T", "V"]), "\(name)")
        }
        // Esc is the exception: it ends only Alt mode and is kept from the dialog.
        var (engine, dialog) = try engine()
        _ = engine.tap(at: 0, arm: { .dialog(dialog) })
        #expect(press(KeyCode.escape, "\u{1B}", in: &engine, at: 0.3) == AltModeEngine.Result(swallow: true, event: .cancelled(.escape)))
    }

    /// The main table is untouched: there a key that is not a letter is ignored and swallowed,
    /// Alt mode stays open, and leaving it without a clear "done" still cools down.
    @Test func theAppsOwnAltModeTreatsThoseKeysAsBefore() throws {
        for (name, keyCode, characters) in Self.nonLetters {
            var (engine, _) = try engine()
            _ = engine.tap(at: 0, arm: { .appTable })
            #expect(press(keyCode, characters, in: &engine, at: 0.3) == AltModeEngine.Result(swallow: true, event: .ignored(typed: [])), "\(name)")
            #expect(engine.isInAltMode, "\(name)")
        }
        var (engine, _) = try engine()
        _ = engine.tap(at: 0, arm: { .appTable })
        #expect(engine.handle(.otherActivity, at: 0.3).event == .cancelled(.otherInput))
        #expect(press(36, "\r", in: &engine, at: 0.4) == .swallowed)
        _ = engine.tap(at: 2, arm: { .appTable })
        #expect(engine.handle(.keyDown(keyCode: 9, characters: "v", isRepeat: true, modifiers: []), at: 2.3).event == .cancelled(.heldKey))
        #expect(press(36, "\r", in: &engine, at: 2.4) == .swallowed)
    }

    /// A scroll or a held key repeating ends a dialog's session with no cooldown: there is
    /// no cell under a dialog for a stray key to land in.
    @Test func leavingADialogsSessionNeedsNoCooldown() throws {
        for exit in [AltModeEngine.Input.otherActivity, .keyDown(keyCode: 9, characters: "v", isRepeat: true, modifiers: [])] {
            var (engine, dialog) = try engine()
            _ = engine.tap(at: 0, arm: { .dialog(dialog) })
            #expect(engine.handle(exit, at: 0.3).swallow == false)
            #expect(!engine.isInAltMode)
            #expect(press(36, "\r", in: &engine, at: 0.4) == .pass)
        }
    }

    /// After a letter fires, keys are held only while the press itself runs: once the app
    /// reports it finished, a Return typed straight after reaches the dialog's OK button.
    @Test func aReturnAfterTheLetterHasBeenPressedReachesTheDialog() throws {
        var (engine, dialog) = try engine()
        _ = engine.tap(at: 0, arm: { .dialog(dialog) })
        #expect(engine.key("V", at: 0.3).event == .fired(dialog.sequences[0]))
        // While the press is landing, Return is held back, so OK cannot beat the option.
        #expect(press(36, "\r", in: &engine, at: 0.31) == .swallowed)
        engine.actionFinished(engine.heldAction!.token)
        #expect(press(36, "\r", in: &engine, at: 0.35) == .pass)
        #expect(engine.tap(at: 0.5, arm: { .dialog(dialog) }).event == .entered(nextKeys: ["L", "T", "V"]))
        #expect(engine.sessionTable?.dialogTitle == "Paste Special")
    }

    /// The badge read found another dialog of that title (no marker): the session ends.
    @Test func theAppCanEndADialogsSession() throws {
        var (engine, dialog) = try engine()
        #expect(engine.endDialogSession() == nil)
        _ = engine.tap(at: 0, arm: { .appTable })
        #expect(engine.endDialogSession() == nil)
        #expect(engine.isInAltMode)
        _ = engine.handle(.keyDown(keyCode: KeyCode.escape, characters: "\u{1B}", isRepeat: false, modifiers: []), at: 0.3)
        _ = engine.tap(at: 1, arm: { .dialog(dialog) })
        #expect(engine.endDialogSession() == .cancelled(.wrongDialog))
        #expect(!engine.isInAltMode)
        #expect(engine.sessionTable == nil)
        #expect(engine.key("V", at: 1.3) == .pass)
        #expect(engine.endDialogSession() == nil)
    }

    @Test func aRefusedTapStartsNothing() throws {
        var (engine, _) = try engine()
        #expect(engine.tap(at: 0, arm: { .refuse }) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.activeTable.dialogTitle == nil)
    }
}

@Suite struct ShippedDialogLetters {
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    /// The Windows Paste Special dialog's underlined letters, with the Mac dialog's control titles.
    private static let windowsLetters: [String: String] = [
        "A": "All", "F": "Formulas", "V": "Values", "T": "Formats", "C": "Comments and notes", "N": "Validation",
        "H": "All using Source theme", "X": "All except borders", "W": "Column widths", "R": "Formulas and number formats",
        "U": "Values and number formats", "G": "All merging conditional formats", "O": "None", "D": "Add", "S": "Subtract",
        "M": "Multiply", "I": "Divide", "B": "Skip blanks", "E": "Transpose", "L": "Paste Link",
    ]

    private func table() throws -> SequenceTable {
        try SequenceTable(jsonData: Data(contentsOf: Self.root.appendingPathComponent("Resources/sequences.json")))
    }

    @Test func pasteSpecialHasEveryWindowsLetterInTheDialogAndAfterAltES() throws {
        let table = try table()
        let dialog = try #require(table.dialogs["Paste Special"])
        // A title the self-test has proven (E S E), shown only in the cell Paste Special dialog.
        #expect(dialog.dialogMarker == "Transpose")
        #expect(Set(dialog.sequences.map { $0.keys.joined() }) == Set(Self.windowsLetters.keys))
        for sequence in dialog.sequences {
            #expect(sequence.action.route == .dialog(title: "Paste Special", press: Self.windowsLetters[sequence.keys[0]]!, marker: "Transpose"))
            #expect(table.dialogs["Paste Special"]?.tipAnchor(for: sequence.keys) != nil, "\(sequence.keys) has no badge")
            if !sequence.enabled { #expect(sequence.reason?.isEmpty == false) }
        }
        for (letter, title) in Self.windowsLetters {
            guard case .complete(let sequence) = table.lookup(["E", "S", letter]) else {
                Issue.record("E S \(letter) is missing")
                continue
            }
            #expect(sequence.action.route == .menu(path: ["Edit", "Paste Special..."], then: [title]), "E S \(letter)")
        }
    }

    @Test func onlyPasteSpecialHasDialogLetters() throws {
        #expect(try table().dialogs.keys.sorted() == ["Paste Special"])
    }
}
