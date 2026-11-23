import CryptoKit
import Foundation
import WinKeysCore

/// What an action is expected to open instead of changing the sheet directly.
struct Opens {
    enum Kind {
        case dialog, popup, textEdit, ribbonToggle
    }

    var kind = Kind.dialog
    /// A dialog: its exact title. A drop-down: the exact title of an item that only this
    /// drop-down has. A ribbon toggle: the checkbox's title.
    var showing: String
    /// A radio button or checkbox that must be switched on in the dialog.
    var selected: String?
    /// Button to press instead of Cancel, when the effect is then read back.
    var confirm: String?
    /// Set when what opens is an ordinary window, not a dialog (Find & Replace is one).
    var standardWindow = false
}

/// How one action is tried out: AppleScript lines that seed a fresh sheet `ws` of the
/// scratch workbook `wb` and select the cells to act on, then what must be true afterwards.
struct Check {
    var keys: [String]
    var setup: [String] = []
    var opens: Opens?
    /// AppleScript lines returning text, with `wb` and `ws` bound to the scratch workbook and sheet.
    var read: [String] = []
    /// `$SHEET` stands for the test sheet's name.
    var expect = ""
    /// Set when Excel offers no way to read the effect back: why. Such a check can show
    /// that nothing broke, never that the action worked.
    var unverifiable: String?
    /// Set when Excel itself cannot undo this command: why. Every other command that goes
    /// through the menu bar or the ribbon must be undone by Edit > Undo to pass.
    var cannotUndo: String?
    /// PowerPoint only: the shape on the check's slide (1 = title, 2 = body) whose text is
    /// selected with the keyboard after the setup, since PowerPoint cannot select by script.
    /// 0 = select nothing (the slide itself has the focus).
    var selectShape: Int?
    /// For the letters of an open dialog (keys such as "Paste Special: V"): the menu path
    /// that opens that dialog in the scratch workbook after the setup, before the action.
    var dialogOpenedBy: [String]?
    /// For the letters of an open dialog: a control the test presses in the freshly opened
    /// dialog before the action, so that an option which is on by default ("All", "None")
    /// is off when the action has to switch it on.
    var dialogPreset: String?

    /// Bump when the code that carries a check out (`Session.run` and what it calls in
    /// SelfTest.swift) changes what a pass means. Every earlier pass then stops counting.
    static let procedureVersion = "2"

    /// Everything this check does and expects, so that editing any of it changes the signature.
    private var written: String {
        let opened = opens.map { "\($0.kind)|\($0.showing)|\($0.selected ?? "")|\($0.confirm ?? "")|\($0.standardWindow)" } ?? ""
        return ([keys.joined(separator: ","), opened, expect, unverifiable ?? "", cannotUndo ?? ""] + setup + ["read"] + read
            + (selectShape.map { ["select shape \($0)"] } ?? [])
            + (dialogOpenedBy.map { ["dialog opened by " + $0.joined(separator: " > ")] } ?? [])
            + (dialogPreset.map { ["dialog preset " + $0] } ?? []))
            .joined(separator: "\u{1F}")
    }

    /// Goes into the self-test fingerprint of a sequence: which checks tried it out, what
    /// exactly they did and expected, and the version of the checking procedure. A pass
    /// earned with a different check does not switch the sequence on.
    static func signature(_ sequence: KeySequence) -> String {
        signature(sequence, among: all + offChecks)
    }

    /// The checks for one app: Excel's own, or Word's or PowerPoint's.
    static func checks(for app: OfficeApp) -> (all: [Check], off: [Check]) {
        switch app {
        case .excel: (all, offChecks)
        case .word: (word, [])
        case .powerpoint: (powerpoint, [])
        }
    }

    static func signature(_ sequence: KeySequence, among checks: [Check]) -> String {
        let keys = sequence.recordKey
        let checks = checks.filter { $0.keys.contains(keys) }.map(\.written)
        let digest = SHA256.hash(data: Data(checks.joined(separator: "\u{1E}").utf8)).map { String(format: "%02x", $0) }.joined()
        return "procedure \(procedureVersion), \(checks.count) check\(checks.count == 1 ? "" : "s") \(digest.prefix(16))"
    }

    private static let numbers = [
        #"set value of range "A1:B1" of ws to {{1, 2}}"#,
        #"set formula of range "D1" of ws to "=A1+B1""#,
    ]
    /// A bold formula cell with a number format on the clipboard: tells "values",
    /// "formulas" and a plain paste apart.
    private static let copyFormula = numbers + [
        #"set bold of font object of range "D1" of ws to true"#, #"set number format of range "D1" of ws to "0.00""#,
        #"copy range (range "D1" of ws)"#, #"select range "F1" of ws"#,
    ]
    private static let pasted = #"return "" & (formula of range "F1" of ws) & "|" & (number format of range "F1" of ws) & "|" & (bold of font object of range "F1" of ws)"#
    private static let copyFormat = numbers + [#"set number format of range "A1" of ws to "0.00""#, #"copy range (range "A1" of ws)"#, #"select range "B1" of ws"#]
    private static let pastedFormat = #"return "" & (number format of range "B1" of ws) & "|" & ((value of range "B1" of ws) = 2)"#
    private static let copyColumn = [#"set value of range "A1:A3" of ws to {{1}, {2}, {3}}"#, #"copy range (range "A1:A3" of ws)"#, #"select range "C1" of ws"#]
    private static let transposed = #"return "" & ((value of range "E1" of ws) = 3) & "|" & (value of range "C2" of ws)"#
    private static let table = [#"set value of range "A1:B4" of ws to {{"name", "amt"}, {"c", 3}, {"a", 1}, {"b", 2}}"#]
    /// Neighbours on every side of B2: tells "entire row/column" from "shift cells".
    private static let block = [
        #"set value of range "A1:C3" of ws to {{"a1", "b1", "c1"}, {"a2", "b2", "c2"}, {"a3", "b3", "c3"}}"#, #"select range "B2" of ws"#,
    ]
    private static let rows2and3 = #"return "" & (value of range "A2" of ws) & (value of range "B2" of ws) & (value of range "C2" of ws) & "|" & (value of range "A3" of ws) & (value of range "B3" of ws) & (value of range "C3" of ws)"#
    private static let columnsBandC = #"return "" & (value of range "B1" of ws) & (value of range "B2" of ws) & (value of range "B3" of ws) & "|" & (value of range "C1" of ws) & (value of range "C2" of ws) & (value of range "C3" of ws)"#
    private static let square = [#"select range "B2:C3" of ws"#]
    private static let outlined = [#"border around (range "B2:C3" of ws) line style continuous weight border weight thin"#] + square
    private static let arrows = "tracer arrows cannot be read back from Excel (its \"navigate arrow\" command returns a parameter error on the Mac)"
    private static let grouped = [#"group (rows 2 thru 3 of ws)"#]
    private static let font = #"return "" & (bold of font object of range "C3" of ws) & "|" & (italic of font object of range "C3" of ws) & "|" & (underline of font object of range "C3" of ws)"#
    private static let horizontal = #"return "" & (horizontal alignment of range "C3" of ws) & "|" & (merge cells of range "C3" of ws)"#
    private static let numberFormat = #"return "" & (number format of range "C3" of ws)"#
    private static let hiddenRowAndColumn = [#"set hidden of row 2 of ws to true"#, #"set hidden of column 2 of ws to true"#, #"select range "A1:C3" of ws"#]
    private static let chart = [
        // Excel reports an error, not zero, when a sheet has no chart at all.
        "try", "set chartCount to count of chart objects of ws", "on error", #"return "no chart""#, "end try",
        #"if chartCount is 0 then return "no chart""#,
        #"return "" & chartCount & " chart: " & (chart type of chart of chart object 1 of ws)"#,
    ]
    private static let sheetGone = "Excel cannot undo deleting a sheet (nor can it on Windows)"

    private static func border(_ cell: String, _ side: String, _ property: String = "line style") -> String {
        "(\(property) of (get border (range \"\(cell)\" of ws) which border \(side)))"
    }

    private static func borders(_ keys: String, setup: [String] = square, _ parts: [String], expect: String) -> Check {
        Check(keys: [keys], setup: setup, read: ["return \"\" & " + parts.joined(separator: " & \"|\" & ")], expect: expect)
    }

    /// `title`: the dialog's exact title.
    private static func dialog(_ keys: [String], _ title: String, setup: [String] = [#"select range "B2" of ws"#]) -> Check {
        Check(keys: keys, setup: setup, opens: Opens(showing: title))
    }

    private static func pasteSpecial(_ key: String, option: String, setup: [String], read: String, expect: String) -> Check {
        Check(keys: [key], setup: setup, opens: Opens(showing: "Paste Special", selected: option, confirm: "OK"), read: [read], expect: expect)
    }

    private static func pasteSpecial(_ key: String, option: String, setup: [String], read: [String], expect: String) -> Check {
        Check(keys: [key], setup: setup, opens: Opens(showing: "Paste Special", selected: option, confirm: "OK"), read: read, expect: expect)
    }

    /// "Edit > Paste Special..." with something on the clipboard. Not used by H V N or E S W,
    /// whose checks are written out in full so their signatures stay as they were.
    private static let copySeven = [#"set value of range "A1" of ws to 7"#, #"copy range (range "A1" of ws)"#, #"select range "C1" of ws"#]
    private static let linked = #"return "" & ((formula of range "C1" of ws) starts with "=") & "|" & ((formula of range "C1" of ws) contains "A$1" or (formula of range "C1" of ws) contains "A1") & "|" & ((value of range "C1" of ws) = 7)"#
    private static let copyOutlined = [
        #"set value of range "A1" of ws to 7"#, #"set bold of font object of range "A1" of ws to true"#,
        #"border around (range "A1" of ws) line style continuous weight border weight thin"#,
        #"copy range (range "A1" of ws)"#, #"select range "C1" of ws"#,
    ]
    private static let pastedNoBorder = #"return "" & ((value of range "C1" of ws) = 7) & "|" & (bold of font object of range "C1" of ws) & "|" & "# + border("C1", "edge top")
    /// A note on A1: pasting comments and notes gives C1 the note and no value.
    private static let copyNote = [#"set value of range "A1" of ws to 7"#, #"add comment (range "A1" of ws) comment text "n""#, #"copy range (range "A1" of ws)"#, #"select range "C1" of ws"#]
    private static let pastedNote = ["try", "set n to count of Excel comments of ws", "on error", "set n to 0", "end try", #"return "" & n & "|" & (value of range "C1" of ws)"#]
    private static let copyValidation = [
        #"add data validation (validation of range "A1" of ws) type validate whole number operator operator between formula1 "1" formula2 "9""#,
        #"set value of range "A1" of ws to 5"#, #"copy range (range "A1" of ws)"#, #"select range "C1" of ws"#,
    ]
    private static let pastedValidation = ["try", #"set t to (validation type of (validation of range "C1" of ws)) as text"#, "on error", #"set t to "none""#, "end try",
                                           #"return t & "|" & (value of range "C1" of ws)"#]
    /// "All merging conditional formats" is only offered when what was copied has some.
    private static let copyConditional = numbers + [
        #"set bold of font object of range "D1" of ws to true"#, #"set number format of range "D1" of ws to "0.00""#,
        #"make new format condition at (range "D1" of ws) with properties {format condition type:cell value, condition operator:operator greater, formula 1:"=0"}"#,
        #"copy range (range "D1" of ws)"#, #"select range "F1" of ws"#,
    ]
    /// Excel may report an error, not zero, for a cell with no conditional formats.
    private static let pastedConditional = [
        "try", #"set n to count of format conditions of range "F1" of ws"#, "on error", "set n to 0", "end try",
        #"return "" & (formula of range "F1" of ws) & "|" & (number format of range "F1" of ws) & "|" & (bold of font object of range "F1" of ws) & "|" & n"#,
    ]
    /// 3 on the clipboard, 10 in the target, so every operation leaves its own number: none
    /// overwrites with 3, add gives 13, subtract 7, multiply 30, divide 3.333...; untouched is 10.
    private static let copyForOperation = [#"set value of range "A1" of ws to 3"#, #"set value of range "C1" of ws to 10"#, #"copy range (range "A1" of ws)"#, #"select range "C1" of ws"#]
    /// C1 times 1000, rounded, as text: 3000, 13000, 7000, 30000, 3333 (10000 before the paste).
    private static let operated = #"return "" & (((value of range "C1" of ws) * 1000) as integer)"#
    /// A blank over C1's 1 and a 7 over C2's 2: skipping blanks keeps the 1.
    private static let copyWithBlank = [
        #"set value of range "C1:C2" of ws to {{1}, {2}}"#, #"set value of range "A2" of ws to 7"#,
        #"copy range (range "A1:A2" of ws)"#, #"select range "C1" of ws"#,
    ]
    private static let skippedBlank = #"return "" & ((value of range "C1" of ws) = 1) & "|" & ((value of range "C2" of ws) = 7)"#

    /// A letter typed in the open Paste Special dialog ("Paste Special: V"): the test opens
    /// the dialog on a copied cell, the action switches `option` on, and the test then
    /// cancels the dialog. Nothing may be pasted: F1, the selected cell, stays empty.
    private static func inPasteSpecial(_ key: String, option: String, setup: [String] = copyFormula, preset: String? = nil) -> Check {
        Check(keys: ["Paste Special: \(key)"], setup: setup, opens: Opens(showing: "Paste Special", selected: option),
              read: [#"return "" & (formula of range "F1" of ws)"#], expect: "", dialogOpenedBy: ["Edit", "Paste Special..."], dialogPreset: preset)
    }

    /// The same, for the source cells that need F1 selected (setups above select C1 for the rest).
    private static func toF1(_ setup: [String]) -> [String] {
        setup.map { $0.replacingOccurrences(of: #"select range "C1" of ws"#, with: #"select range "F1" of ws"#) }
    }

    /// The letters of the open Paste Special dialog. "All" and "None" are on by default, so
    /// another option is switched on first and the letter has to switch them back.
    static let dialogChecks: [Check] = [
        inPasteSpecial("A", option: "All", preset: "Formulas"),
        inPasteSpecial("F", option: "Formulas"),
        inPasteSpecial("V", option: "Values"),
        inPasteSpecial("T", option: "Formats"),
        inPasteSpecial("C", option: "Comments and notes", setup: toF1(copyNote)),
        inPasteSpecial("N", option: "Validation", setup: toF1(copyValidation)),
        inPasteSpecial("H", option: "All using Source theme"),
        inPasteSpecial("X", option: "All except borders"),
        inPasteSpecial("W", option: "Column widths"),
        inPasteSpecial("R", option: "Formulas and number formats"),
        inPasteSpecial("U", option: "Values and number formats"),
        inPasteSpecial("G", option: "All merging conditional formats", setup: copyConditional),
        inPasteSpecial("O", option: "None", preset: "Add"),
        inPasteSpecial("D", option: "Add"),
        inPasteSpecial("S", option: "Subtract"),
        inPasteSpecial("M", option: "Multiply"),
        inPasteSpecial("I", option: "Divide"),
        inPasteSpecial("B", option: "Skip blanks"),
        inPasteSpecial("E", option: "Transpose"),
        // A button: pastes a link at once and closes the dialog; read back and undone like H V N.
        Check(keys: ["Paste Special: L"], setup: copySeven, read: [linked], expect: "true|true|true", dialogOpenedBy: ["Edit", "Paste Special..."]),
    ]

    static let all: [Check] = dialogChecks + [
        // Paste
        Check(keys: ["H V V"], setup: copyFormula, read: [pasted], expect: "3|General|false"),
        Check(keys: ["H V F"], setup: copyFormula, read: [pasted], expect: "=C1+D1|General|false"),
        Check(keys: ["H V R"], setup: copyFormat, read: [pastedFormat], expect: "0.00|true"),
        Check(keys: ["H V T"], setup: copyColumn, read: [transposed], expect: "true|"),
        Check(keys: ["H V S"], setup: copyFormula, opens: Opens(showing: "Paste Special"),
              read: [#"return "" & (formula of range "F1" of ws)"#], expect: ""),
        pasteSpecial("E S V", option: "Values", setup: copyFormula, read: pasted, expect: "3|General|false"),
        pasteSpecial("E S F", option: "Formulas", setup: copyFormula, read: pasted, expect: "=C1+D1|General|false"),
        pasteSpecial("E S T", option: "Formats", setup: copyFormat, read: pastedFormat, expect: "0.00|true"),
        pasteSpecial("E S W", option: "Column widths",
                     setup: [#"set value of range "A1" of ws to 7"#, #"set column width of column 1 of ws to 20"#, #"copy range (range "A1" of ws)"#, #"select range "D1" of ws"#],
                     read: #"return "" & ((column width of column 4 of ws) = 20) & "|" & (value of range "D1" of ws)"#, expect: "true|"),
        pasteSpecial("E S E", option: "Transpose", setup: copyColumn, read: transposed, expect: "true|"),
        // The rest of the Windows Paste Special letters (2026-11-22). Option titles other than the
        // five above and "All", "All except borders", "Values and number formats" and "Paste Link"
        // (proven by H V K, H V B, H V A, H V N) are guessed; H V O shows "Formulas and number formats" may be wrong.
        pasteSpecial("E S A", option: "All", setup: copyFormula, read: pasted, expect: "=C1+D1|0.00|true"),
        pasteSpecial("E S H", option: "All using Source theme", setup: copyFormula, read: pasted, expect: "=C1+D1|0.00|true"),
        pasteSpecial("E S X", option: "All except borders", setup: copyOutlined, read: pastedNoBorder, expect: "true|true|line style none"),
        pasteSpecial("E S C", option: "Comments and notes", setup: copyNote, read: pastedNote, expect: "2|"),
        // expected value guessed: the name AppleScript gives a whole-number rule
        pasteSpecial("E S N", option: "Validation", setup: copyValidation, read: pastedValidation, expect: "validate whole number|"),
        pasteSpecial("E S R", option: "Formulas and number formats", setup: copyFormula, read: pasted, expect: "=C1+D1|0.00|false"),
        pasteSpecial("E S U", option: "Values and number formats", setup: copyFormula, read: pasted, expect: "3|0.00|false"),
        pasteSpecial("E S G", option: "All merging conditional formats", setup: copyConditional, read: pastedConditional, expect: "=C1+D1|0.00|true|1"),
        pasteSpecial("E S O", option: "None", setup: copyForOperation, read: operated, expect: "3000"),
        pasteSpecial("E S D", option: "Add", setup: copyForOperation, read: operated, expect: "13000"),
        pasteSpecial("E S S", option: "Subtract", setup: copyForOperation, read: operated, expect: "7000"),
        pasteSpecial("E S M", option: "Multiply", setup: copyForOperation, read: operated, expect: "30000"),
        pasteSpecial("E S I", option: "Divide", setup: copyForOperation, read: operated, expect: "3333"),
        pasteSpecial("E S B", option: "Skip blanks", setup: copyWithBlank, read: skippedBlank, expect: "true|true"),
        // Paste Link is a button: it pastes at once and closes the dialog, as H V N does.
        Check(keys: ["E S L"], setup: copySeven, read: [linked], expect: "true|true|true"),

        // Rows, columns, sheets
        Check(keys: ["H O I", "O C A"], setup: [#"set value of range "B5" of ws to "a very long piece of text indeed, far wider than a column""#, #"select range "B5" of ws"#],
              read: [#"return "" & ((column width of column 2 of ws) > 25) & "|" & ((row height of row 5 of ws) < 40)"#], expect: "true|true"),
        Check(keys: ["H O A", "O R A"], setup: [#"set value of range "B5" of ws to "x""#, #"set row height of row 5 of ws to 60"#, #"select range "B5" of ws"#],
              read: [#"return "" & ((row height of row 5 of ws) < 40) & "|" & ((column width of column 2 of ws) < 25)"#], expect: "true|true"),
        dialog(["H O W", "O C W"], "Column Width"),
        dialog(["H O H", "O R E"], "Row Height"),
        Check(keys: ["H O R", "O H R"], setup: [#"select range "B2" of ws"#], opens: Opens(kind: .textEdit, showing: "sheet name"),
              read: [#"return "" & (name of ws)"#], expect: "$SHEET"),
        dialog(["H O E", "O E"], "Format Cells"),
        Check(keys: ["H O U R", "O R H"], setup: [#"select range "A2:A3" of ws"#],
              read: [#"return "" & (hidden of row 2 of ws) & (hidden of row 3 of ws) & (hidden of row 4 of ws) & (hidden of column 1 of ws)"#], expect: "truetruefalsefalse"),
        Check(keys: ["H O U C", "O C H"], setup: [#"select range "B1" of ws"#],
              read: [#"return "" & (hidden of column 2 of ws) & (hidden of column 3 of ws) & (hidden of row 1 of ws)"#], expect: "truefalsefalse"),
        Check(keys: ["H O U O", "O R U"], setup: hiddenRowAndColumn,
              read: [#"return "" & (hidden of row 2 of ws) & (hidden of column 2 of ws)"#], expect: "falsetrue"),
        Check(keys: ["H O U L", "O C U"], setup: hiddenRowAndColumn,
              read: [#"return "" & (hidden of row 2 of ws) & (hidden of column 2 of ws)"#], expect: "truefalse"),
        Check(keys: ["H I R", "I R"], setup: block, read: [rows2and3], expect: "|a2b2c2"),
        Check(keys: ["H I C", "I C"], setup: block, read: [columnsBandC], expect: "|b1b2b3"),
        dialog(["H I I", "I E"], "Insert"),
        // One more sheet of any kind and one more worksheet: a chart, macro or dialog sheet would not count as the latter.
        Check(keys: ["H I S", "I W"],
              setup: [#"set value of range "A1" of ws to (count of sheets of wb)"#, #"set value of range "A2" of ws to (count of worksheets of wb)"#, #"select range "A1" of ws"#],
              read: [#"return "" & ((count of sheets of wb) - ((value of range "A1" of ws) as integer)) & " more sheet, " & ((count of worksheets of wb) - ((value of range "A2" of ws) as integer)) & " more worksheet""#],
              expect: "1 more sheet, 1 more worksheet"),
        Check(keys: ["H D R"], setup: block, read: [rows2and3], expect: "a3b3c3|"),
        Check(keys: ["H D C"], setup: block, read: [columnsBandC], expect: "c1c2c3|"),
        dialog(["H D D", "E D"], "Delete"),
        Check(keys: ["H D S", "E L"], setup: [#"select range "A1" of ws"#],
              read: ["try", "get name of ws", #"return "still there""#, "on error", #"return "deleted, " & ((count of sheets of wb) > 0)"#, "end try"],
              expect: "deleted, true", cannotUndo: sheetGone),
        dialog(["E M"], "Move or Copy"),

        // Borders: line style and weight edge by edge, so a thick or a wider variant cannot pass.
        borders("H B A", [border("B2", "edge right"), border("C3", "edge bottom"), border("B2", "edge top", "weight"), border("B2", "edge right", "weight")],
                expect: "continuous|continuous|border weight thin|border weight thin"),
        borders("H B S", [border("B2", "edge left"), border("B2", "edge left", "weight"), border("C3", "edge bottom"), border("C3", "edge bottom", "weight"), border("B2", "edge right")],
                expect: "continuous|border weight thin|continuous|border weight thin|line style none"),
        borders("H B T", [border("B2", "edge left"), border("B2", "edge left", "weight"), border("C3", "edge bottom", "weight"), border("B2", "edge right")],
                expect: "continuous|border weight medium|border weight medium|line style none"),
        borders("H B P", [border("B2", "edge top"), border("C2", "edge top"), border("B2", "edge top", "weight"), border("B2", "edge left"), border("B3", "edge bottom")],
                expect: "continuous|continuous|border weight thin|line style none|line style none"),
        borders("H B O", [border("B3", "edge bottom"), border("C3", "edge bottom"), border("B3", "edge bottom", "weight"), border("B2", "edge top"), border("B2", "edge left")],
                expect: "continuous|continuous|border weight thin|line style none|line style none"),
        borders("H B L", [border("B2", "edge left"), border("B3", "edge left"), border("B2", "edge left", "weight"), border("C2", "edge right"), border("B2", "edge top")],
                expect: "continuous|continuous|border weight thin|line style none|line style none"),
        borders("H B R", [border("C2", "edge right"), border("C3", "edge right"), border("C2", "edge right", "weight"), border("B2", "edge left"), border("B2", "edge top")],
                expect: "continuous|continuous|border weight thin|line style none|line style none"),
        borders("H B N", setup: outlined, [border("B2", "edge left"), border("C3", "edge bottom"), border("B2", "edge top"), border("C2", "edge right")],
                expect: "line style none|line style none|line style none|line style none"),

        // Font, number format, alignment
        Check(keys: ["H H"], setup: square, opens: Opens(kind: .popup, showing: "No Fill")),
        Check(keys: ["H F C"], setup: square, opens: Opens(kind: .popup, showing: "Automatic")),
        Check(keys: ["H F P"], setup: square, opens: Opens(kind: .ribbonToggle, showing: "Format")),
        Check(keys: ["H 1"], setup: square, read: [font], expect: "true|false|underline style none"),
        Check(keys: ["H 2"], setup: square, read: [font], expect: "false|true|underline style none"),
        Check(keys: ["H 3 U"], setup: square, read: [font], expect: "false|false|underline style single"),
        Check(keys: ["H K"], setup: [#"set value of range "B2" of ws to 1234.5"#] + square, read: [numberFormat],
              expect: ##"_(* #,##0.00_);_(* (#,##0.00);_(* "-"??_);_(@_)"##),
        Check(keys: ["H P"], setup: [#"set value of range "B2" of ws to 0.5"#] + square, read: [numberFormat], expect: "0%"),
        Check(keys: ["H A N"], setup: square, opens: Opens(kind: .popup, showing: "More Accounting Formats...")),
        Check(keys: ["H 0"], setup: [#"set value of range "B2" of ws to 1.5"#, #"set number format of range "B2:C3" of ws to "0.0""#] + square,
              read: [numberFormat], expect: "0.00"),
        Check(keys: ["H 9"], setup: [#"set value of range "B2" of ws to 1.5"#, #"set number format of range "B2:C3" of ws to "0.0""#] + square,
              read: [numberFormat], expect: "0"),
        Check(keys: ["H A L"], setup: square, read: [horizontal], expect: "horizontal align left|false"),
        Check(keys: ["H A C"], setup: square, read: [horizontal], expect: "horizontal align center|false"),
        Check(keys: ["H A R"], setup: square, read: [horizontal], expect: "horizontal align right|false"),
        Check(keys: ["H A T"], setup: square, read: [#"return "" & (vertical alignment of range "C3" of ws)"#], expect: "vertical alignment top"),
        Check(keys: ["H A M"], setup: square, read: [#"return "" & (vertical alignment of range "C3" of ws)"#], expect: "vertical alignment center"),
        Check(keys: ["H A B"], setup: [#"set vertical alignment of range "B2:C3" of ws to vertical alignment top"#] + square,
              read: [#"return "" & (vertical alignment of range "C3" of ws)"#], expect: "vertical alignment bottom"),
        Check(keys: ["H M C"], setup: [#"set value of range "B2" of ws to "t""#, #"select range "B2:C2" of ws"#],
              read: [#"return "" & (merge cells of range "C2" of ws) & "|" & (horizontal alignment of range "B2" of ws) & "|" & (value of range "B2" of ws)"#],
              expect: "true|horizontal align center|t"),
        Check(keys: ["H M U"], setup: [#"merge (range "B2:C2" of ws)"#, #"select range "B2" of ws"#],
              read: [#"return "" & (merge cells of range "B2" of ws)"#], expect: "false"),
        Check(keys: ["H W"], setup: square, read: [#"return "" & (wrap text of range "C3" of ws) & "|" & (merge cells of range "C3" of ws)"#], expect: "true|false"),
        Check(keys: ["H E A", "E A A"], setup: [#"set value of range "B2" of ws to 5"#, #"set number format of range "B2" of ws to "0.00""#, #"select range "B2" of ws"#],
              read: [#"return "" & (value of range "B2" of ws) & "|" & (number format of range "B2" of ws)"#], expect: "|General"),
        Check(keys: ["H E F", "E A F"], setup: [#"set value of range "B2" of ws to 5"#, #"set number format of range "B2" of ws to "0.00""#, #"select range "B2" of ws"#],
              read: [#"return "" & ((value of range "B2" of ws) = 5) & "|" & (number format of range "B2" of ws)"#], expect: "true|General"),
        Check(keys: ["H E C", "E A C"], setup: [#"set value of range "B2" of ws to 5"#, #"set number format of range "B2" of ws to "0.00""#, #"select range "B2" of ws"#],
              read: [#"return "" & (value of range "B2" of ws) & "|" & (number format of range "B2" of ws)"#], expect: "|0.00"),
        Check(keys: ["E I D"], setup: [#"set value of range "B2" of ws to 5"#, #"select range "B2:B4" of ws"#],
              read: [#"return "" & ((value of range "B4" of ws) = 5) & "|" & (value of range "B5" of ws) & "|" & (value of range "C2" of ws)"#], expect: "true||"),
        Check(keys: ["E I R"], setup: [#"set value of range "B2" of ws to 5"#, #"select range "B2:D2" of ws"#],
              read: [#"return "" & ((value of range "D2" of ws) = 5) & "|" & (value of range "E2" of ws) & "|" & (value of range "B3" of ws)"#], expect: "true||"),

        // Find: one window serves Find and Replace; which of the two is told by its selected tab.
        Check(keys: ["H F D F", "E F"], setup: square, opens: Opens(showing: "Find & Replace", selected: "Find", standardWindow: true)),
        Check(keys: ["H F D R", "E E"], setup: square, opens: Opens(showing: "Find & Replace", selected: "Replace", standardWindow: true)),
        dialog(["H F D G", "E G"], "Go To"),
        dialog(["H F D S"], "Go To Special"),

        // Sort, filter, outline, data tools
        Check(keys: ["H S S", "A S A"], setup: table + [#"select range "A3" of ws"#],
              read: [#"return "" & (value of range "A1" of ws) & (value of range "A2" of ws) & (value of range "A3" of ws) & (value of range "A4" of ws) & ((value of range "B2" of ws) = 1)"#],
              expect: "nameabctrue"),
        Check(keys: ["H S O", "A S D"], setup: [#"set value of range "A1:B4" of ws to {{"name", "amt"}, {"a", 1}, {"c", 3}, {"b", 2}}"#, #"select range "A3" of ws"#],
              read: [#"return "" & (value of range "A1" of ws) & (value of range "A2" of ws) & (value of range "A3" of ws) & (value of range "A4" of ws) & ((value of range "B2" of ws) = 3)"#],
              expect: "namecbatrue"),
        dialog(["H S U", "A S S", "D S"], "Sort", setup: table + [#"select range "A2" of ws"#]),
        Check(keys: ["H S F", "A T", "D F F"], setup: table + [#"select range "A1" of ws"#],
              read: [#"return "" & (autofilter mode of ws)"#], expect: "true"),
        Check(keys: ["H S C", "A C"], setup: table + [#"autofilter range (range "A1:B4" of ws) field 1 criteria1 "a""#, #"select range "A1" of ws"#],
              read: [#"return "" & (hidden of row 2 of ws) & (autofilter mode of ws)"#], expect: "falsetrue"),
        dialog(["A G G", "D G G"], "Group", setup: [#"select range "B2:B3" of ws"#]),
        dialog(["A U U", "D G U"], "Ungroup", setup: grouped + [#"select range "B2:B3" of ws"#]),
        Check(keys: ["A H"], setup: table + grouped + [#"select range "A2" of ws"#],
              read: [#"return "" & (hidden of row 2 of ws) & (hidden of row 3 of ws) & (hidden of row 4 of ws)"#], expect: "truetruefalse"),
        Check(keys: ["A J"], setup: table + grouped + [#"set hidden of (entire row of range "A2:A3" of ws) to true"#, #"select range "A4" of ws"#],
              read: [#"return "" & (hidden of row 2 of ws) & (hidden of row 3 of ws)"#], expect: "falsefalse"),
        dialog(["A V V", "D L"], "Data Validation"),
        dialog(["A E", "D E"], "Convert Text to Columns Wizard - Step 1 of 3", setup: [#"set value of range "B2" of ws to "a,b""#, #"select range "B2" of ws"#]),
        dialog(["A M"], "Remove Duplicates", setup: table + [#"select range "A2" of ws"#]),
        dialog(["N V T", "D P"], "Create PivotTable", setup: table + [#"select range "A2" of ws"#]),

        // Formulas
        Check(keys: ["M P", "T U T"], setup: numbers + [#"select range "D1" of ws"#],
              read: [#"return "" & (formula of range "D1" of ws) & (value of range "A1" of ws as integer)"#], expect: "=A1+B11", unverifiable: arrows),
        Check(keys: ["M D", "T U D"], setup: numbers + [#"select range "A1" of ws"#],
              read: [#"return "" & (formula of range "D1" of ws) & (value of range "A1" of ws as integer)"#], expect: "=A1+B11", unverifiable: arrows),
        Check(keys: ["M A A", "T U A"], setup: numbers + [#"show precedents (range "D1" of ws)"#, #"select range "F5" of ws"#],
              read: [#"return "" & (formula of range "D1" of ws) & (value of range "A1" of ws as integer)"#], expect: "=A1+B11", unverifiable: arrows),
        Check(keys: ["M H"], setup: numbers, read: [#"return "" & (display formulas of window 1 of wb)"#], expect: "true"),
        dialog(["M N"], "Name Manager"),
        dialog(["M M D", "I N D"], "New Name"),

        // View, page, print
        Check(keys: ["W F F"], setup: [#"select range "B3" of ws"#],
              read: [#"return "" & (freeze panes of window 1 of wb) & (split row of window 1 of wb) & (split column of window 1 of wb)"#], expect: "true21"),
        Check(keys: ["W F R"], setup: [#"select range "C5" of ws"#],
              read: [#"return "" & (freeze panes of window 1 of wb) & (split row of window 1 of wb) & (split column of window 1 of wb)"#], expect: "true10"),
        Check(keys: ["W F C"], setup: [#"select range "C5" of ws"#],
              read: [#"return "" & (freeze panes of window 1 of wb) & (split row of window 1 of wb) & (split column of window 1 of wb)"#], expect: "true01"),
        Check(keys: ["W V G"], setup: square, read: [#"return "" & (display gridlines of window 1 of wb) & (display headings of window 1 of wb)"#], expect: "falsetrue"),
        dialog(["W Q", "V Z"], "Zoom"),
        Check(keys: ["W J"], setup: [#"set zoom of window 1 of wb to 85"#] + square,
              read: [#"return "" & ((zoom of window 1 of wb) = 100)"#], expect: "true"),
        Check(keys: ["W G"], setup: [#"select range "A1:B4" of ws"#],
              read: [#"return "" & ((zoom of window 1 of wb) > 150)"#], expect: "true"),
        dialog(["P S P"], "Page Setup"),
        dialog(["F P"], "Print"),
        // Gap check: Conditional Formatting, table and cell style dialogs, File menu (titles guessed where noted).
        dialog(["H L N"], "New Formatting Rule"), // title guessed
        // Conditional Formatting sub-menus: on the Mac each opens "New Formatting Rule", set up for that rule.
        dialog(["H L H G"], "New Formatting Rule"), dialog(["H L H L"], "New Formatting Rule"), dialog(["H L H B"], "New Formatting Rule"),
        dialog(["H L H E"], "New Formatting Rule"), dialog(["H L H T"], "New Formatting Rule"), dialog(["H L H A"], "New Formatting Rule"),
        dialog(["H L H D"], "New Formatting Rule"),
        dialog(["H L T T"], "New Formatting Rule"), dialog(["H L T P"], "New Formatting Rule"), dialog(["H L T B"], "New Formatting Rule"),
        dialog(["H L T O"], "New Formatting Rule"), dialog(["H L T A"], "New Formatting Rule"), dialog(["H L T V"], "New Formatting Rule"),
        dialog(["H L H M", "H L T M", "H L D M", "H L S M", "H L I M"], "New Formatting Rule"),
        Check(keys: ["H L C S"], setup: [#"make new format condition at (range "C3" of ws) with properties {format condition type:cell value, condition operator:operator greater, formula 1:"=0"}"#, #"set value of range "C3" of ws to 5"#, #"select range "C3" of ws"#],
              read: [#"return "" & (count of format conditions of range "C3" of ws)"#], expect: "0"),
        Check(keys: ["H L C E"], setup: [#"make new format condition at (range "C3" of ws) with properties {format condition type:cell value, condition operator:operator greater, formula 1:"=0"}"#, #"set value of range "C3" of ws to 5"#, #"select range "A1" of ws"#],
              read: [#"return "" & (count of format conditions of range "C3" of ws)"#], expect: "0"),
        dialog(["H L R"], "Manage Rules"), // title guessed
        dialog(["H T N"], "New Table Style"), // title guessed
        dialog(["H T P"], "New PivotTable Quick Style"),
        dialog(["H J N"], "New Cell Style"),
        dialog(["H J M"], "Import Cell Styles"),
        dialog(["F O"], "Microsoft Excel"), // the Mac Open panel carries the app name as its title
        // Drop-down items and menu commands added with the full Windows mapping (2026-11-21).
// Paste: plain paste and the Paste Special options that run without a dialog staying open
        Check(keys: ["H V P"], setup: copyFormula, read: [pasted], expect: "=C1+D1|0.00|true"),
        Check(keys: ["H V O"], setup: copyFormula, read: [pasted], expect: "=C1+D1|0.00|false"),
        Check(keys: ["H V K"], setup: copyFormula, read: [pasted], expect: "=C1+D1|0.00|true"),
        // A bold, outlined cell: "All except borders" must keep the value and the bold but drop the border.
        Check(keys: ["H V B"],
              setup: [#"set value of range "A1" of ws to 7"#, #"set bold of font object of range "A1" of ws to true"#,
                      #"border around (range "A1" of ws) line style continuous weight border weight thin"#,
                      #"copy range (range "A1" of ws)"#, #"select range "C1" of ws"#],
              read: [#"return "" & ((value of range "C1" of ws) = 7) & "|" & (bold of font object of range "C1" of ws) & "|" & "# + border("C1", "edge top")],
              expect: "true|true|line style none"),
        Check(keys: ["H V W"],
              setup: [#"set value of range "A1" of ws to 7"#, #"set column width of column 1 of ws to 20"#, #"copy range (range "A1" of ws)"#, #"select range "D1" of ws"#],
              read: [#"return "" & ((column width of column 4 of ws) = 20) & "|" & (value of range "D1" of ws)"#], expect: "true|"),
        Check(keys: ["H V A"], setup: copyFormula, read: [pasted], expect: "3|0.00|false"),
        // The exact link formula ("=$A$1" or "=A1") differs between versions; any formula pointing at A1 that shows 7 counts.
        Check(keys: ["H V N"], setup: [#"set value of range "A1" of ws to 7"#, #"copy range (range "A1" of ws)"#, #"select range "C1" of ws"#],
              read: [#"return "" & ((formula of range "C1" of ws) starts with "=") & "|" & ((formula of range "C1" of ws) contains "A$1" or (formula of range "C1" of ws) contains "A1") & "|" & ((value of range "C1" of ws) = 7)"#],
              expect: "true|true|true"),

        // Format Cells (Mac has one entry; the Windows tab is not chosen)
        dialog(["H F N"], "Format Cells"),
        dialog(["H F A"], "Format Cells"),
        dialog(["H F M"], "Format Cells"),

        // Format menu: sheets and widths
        dialog(["H O D"], "Standard Width"), // title guessed
        dialog(["H O M"], "Move or Copy"),
        dialog(["H O P"], "Protect Sheet"), // title guessed
        // If the run shows the Edit menu reading "Can't Undo" here, add cannotUndo: "Excel cannot undo hiding a sheet".
        Check(keys: ["H O U S"], setup: [#"select range "A1" of ws"#],
              read: [#"return "" & ((visible of ws) is sheet visible)"#], expect: "false"),
        // Unhide... is greyed out unless the workbook has a hidden sheet: hide a second scratch sheet in wb, then come back to ws.
        dialog(["H O U H"], "Unhide", setup: [ // title guessed
            "set hiddenSheet to make new worksheet at end of wb",
            #"set name of hiddenSheet to ("H" & (name of ws))"#,
            #"set visible of worksheet ("H" & (name of ws)) of wb to sheet hidden"#,
            "activate object ws",
            #"select range "B2" of ws"#,
        ]),

        // Fill (H F I D / H F I R repeat E I D / E I R; their keys could instead be added to those checks)
        Check(keys: ["H F I D"], setup: [#"set value of range "B2" of ws to 5"#, #"select range "B2:B4" of ws"#],
              read: [#"return "" & ((value of range "B4" of ws) = 5) & "|" & (value of range "B5" of ws) & "|" & (value of range "C2" of ws)"#], expect: "true||"),
        Check(keys: ["H F I R"], setup: [#"set value of range "B2" of ws to 5"#, #"select range "B2:D2" of ws"#],
              read: [#"return "" & ((value of range "D2" of ws) = 5) & "|" & (value of range "E2" of ws) & "|" & (value of range "B3" of ws)"#], expect: "true||"),
        Check(keys: ["H F I U"], setup: [#"set value of range "B4" of ws to 5"#, #"select range "B2:B4" of ws"#],
              read: [#"return "" & ((value of range "B2" of ws) = 5) & "|" & (value of range "B1" of ws) & "|" & (value of range "C4" of ws)"#], expect: "true||"),
        Check(keys: ["H F I L"], setup: [#"set value of range "D2" of ws to 5"#, #"select range "B2:D2" of ws"#],
              read: [#"return "" & ((value of range "B2" of ws) = 5) & "|" & (value of range "A2" of ws) & "|" & (value of range "D3" of ws)"#], expect: "true||"),
        dialog(["H F I S"], "Series", setup: [#"set value of range "B2" of ws to 1"#, #"select range "B2:B5" of ws"#]), // title guessed
        // Justify joins the selected cells' text into the top cell when it fits the column width.
        Check(keys: ["H F I J"],
              setup: [#"set value of range "A1:A2" of ws to {{"aa"}, {"bb"}}"#, #"set column width of column 1 of ws to 30"#, #"select range "A1:A2" of ws"#],
              read: [#"return "" & (value of range "A1" of ws) & "|" & (value of range "A2" of ws)"#], expect: "aa bb|"),
        Check(keys: ["H F I F"],
              setup: [#"set value of range "A1:B3" of ws to {{"John Smith", "John"}, {"Mary Jones", ""}, {"Ann Lee", ""}}"#, #"select range "B2" of ws"#],
              read: [#"return "" & (value of range "B2" of ws) & "|" & (value of range "B3" of ws)"#], expect: "Mary|Ann"),

        // Clear
        Check(keys: ["H E M"],
              setup: [#"set value of range "B2" of ws to "keep""#, #"add comment (range "B2" of ws) comment text "note""#, #"select range "B2" of ws"#],
              read: noteCount, expect: "0|keep"),
        Check(keys: ["H E L"],
              setup: [#"set value of range "B2" of ws to "link""#,
                      // AppleScript form guessed; the address is never opened.
                      #"make new hyperlink at range "B2" of ws with properties {address:"https://example.com/", text to display:"link"}"#,
                      #"select range "B2" of ws"#],
              read: linkCount, expect: "0|link"),

        // Outline
        Check(keys: ["A G A"],
              setup: [#"set value of range "A1:A3" of ws to {{1}, {2}, {3}}"#, #"set formula of range "A4" of ws to "=SUM(A1:A3)""#, #"select range "A1" of ws"#],
              read: [#"return "" & (outline level of row 2 of ws) & "|" & (outline level of row 4 of ws)"#], expect: "2|1",
              cannotUndo: "Excel for Mac cannot undo outline changes (the Edit menu shows \"Can't Undo\")"),
        Check(keys: ["A U C"], setup: grouped + [#"select range "A1" of ws"#],
              read: [#"return "" & (outline level of row 2 of ws) & "|" & (outline level of row 3 of ws)"#], expect: "1|1",
              cannotUndo: "Excel for Mac cannot undo outline changes (the Edit menu shows \"Can't Undo\")"),
        // Formulas: AutoSum. With the numbers selected, the result goes in the cell below without opening an edit box, as on Windows.
        Check(keys: ["M U S"], setup: autoSumColumn, read: [autoSummed], expect: "=SUM(B1:B3)"),
        Check(keys: ["M U A"], setup: autoSumColumn, read: [autoSummed], expect: "=AVERAGE(B1:B3)"),
        Check(keys: ["M U C"], setup: autoSumColumn, read: [autoSummed], expect: "=COUNT(B1:B3)"),
        Check(keys: ["M U M"], setup: autoSumColumn, read: [autoSummed], expect: "=MAX(B1:B3)"),
        Check(keys: ["M U I"], setup: autoSumColumn, read: [autoSummed], expect: "=MIN(B1:B3)"),
        // title guessed: on the Mac this may open the Formula Builder pane, not a dialog window. If so the check fails and the sequence stays off.
        // title guessed
        dialog(["M M A"], "Apply Names", setup: named + [#"select range "D1" of ws"#]),
        // title guessed (Windows calls it "Paste Name")
        dialog(["M S P"], "Paste Name", setup: named + [#"select range "F1" of ws"#]),
        Check(keys: ["M A P"], setup: numbers + [#"show precedents (range "D1" of ws)"#, #"select range "F5" of ws"#],
              read: [#"return "" & (formula of range "D1" of ws) & (value of range "A1" of ws as integer)"#], expect: "=A1+B11", unverifiable: arrows),
        Check(keys: ["M A D"], setup: numbers + [#"show dependents (range "A1" of ws)"#, #"select range "F5" of ws"#],
              read: [#"return "" & (formula of range "D1" of ws) & (value of range "A1" of ws as integer)"#], expect: "=A1+B11", unverifiable: arrows),
        // title guessed. A sheet with no error would only get Excel's "check is completed" alert, hence the #DIV/0! cell.
        dialog(["M K K"], "Error Checking", setup: divideByZero),
        // On a cell without an error Excel would show an alert, and the check would fail because something opened.
        Check(keys: ["M K E"], setup: divideByZero, read: [#"return "" & (formula of range "D1" of ws)"#], expect: "=1/A1", unverifiable: arrows),

        // Page Layout
        // title guessed: a macOS file panel. Cancel closes it and nothing is loaded.
        dialog(["P T H B"], "Choose Theme or Themed Document"),
        // title guessed: a macOS save panel. Cancel closes it and nothing is saved.
        dialog(["P T H A"], "Save Current Theme"),
        // Same dialog as P S P. The Margins tab being selected is what tells them apart. This assumes the tabs show up as radio buttons, as Find & Replace's do.
        Check(keys: ["P M A"], setup: [#"select range "B2" of ws"#], opens: Opens(showing: "Page Setup", selected: "Margins")),
        // Undo is required. If Excel cannot undo print-area changes on the Mac, these fail and need cannotUndo.
        Check(keys: ["P R S"], setup: square, read: printArea, expect: "$B$2:$C$3"),
        Check(keys: ["P R C"], setup: [#"set print area of page setup object of ws to "$B$2:$C$3""#] + square, read: printArea, expect: "none"),
        // A cell in column A: only a horizontal break goes in, above row 3. Column 2 is read to catch a stray vertical break.
        // Undo is required here too. If Excel cannot undo page breaks, these need cannotUndo.
        Check(keys: ["P B I"], setup: [#"select range "A3" of ws"#], read: [pageBreaks(row: 3, column: 2)], expect: "true|false"),
        Check(keys: ["P B R"], setup: [#"set page break of row 3 of ws to page break manual"#, #"select range "A3" of ws"#],
              read: [pageBreaks(row: 3, column: 2)], expect: "false|false"),
        Check(keys: ["P B A"], setup: [#"set page break of row 3 of ws to page break manual"#, #"set page break of column 3 of ws to page break manual"#, #"select range "A1" of ws"#],
              read: [pageBreaks(row: 3, column: 3)], expect: "false|false"),

        // Data
        Check(keys: ["A R A"], setup: [#"set value of range "B2" of ws to 5"#, #"select range "B2" of ws"#],
              read: [#"return "" & ((value of range "B2" of ws) = 5)"#], expect: "true",
              unverifiable: "the scratch workbook has no data connections, so Refresh All has nothing to refresh; adding one needs an outside file or network source"),
        Check(keys: ["A V I"], setup: invalidEntry, read: [#"return "" & ((value of range "B2" of ws) = 50)"#], expect: "true", unverifiable: circles),
        Check(keys: ["A V R"], setup: invalidEntry, read: [#"return "" & ((value of range "B2" of ws) = 50)"#], expect: "true", unverifiable: circles),
        // title guessed
        dialog(["A W S"], "Scenario Manager"),
        // title guessed
        dialog(["A W G"], "Goal Seek", setup: numbers + [#"select range "D1" of ws"#]),
        // title guessed
        dialog(["A W T"], "Data Table", setup: table + [#"select range "A1:B4" of ws"#]),

        // Insert: all three sparkline kinds open the same dialog, so this shows that it opened, not which kind was picked.
        // title guessed (the Windows title. The Mac may say "Insert Sparklines")
        dialog(["N S L"], "Create Sparklines", setup: table + [#"select range "B2:B4" of ws"#]),
        // title guessed
        dialog(["N S O"], "Create Sparklines", setup: table + [#"select range "B2:B4" of ws"#]),
        // title guessed
        dialog(["N S W"], "Create Sparklines", setup: table + [#"select range "B2:B4" of ws"#]),
        // Underline drop-down
        Check(keys: ["H 3 D"], setup: square, read: [font], expect: "false|false|underline style double"),

        // More borders: line style and weight edge by edge, so a single, thin or thick variant cannot pass.
        borders("H B B", [border("B3", "edge bottom"), border("C3", "edge bottom"), border("B2", "edge top"), border("B2", "edge left")],
                expect: "double|double|line style none|line style none"),
        borders("H B H", [border("B3", "edge bottom"), border("B3", "edge bottom", "weight"), border("C3", "edge bottom", "weight"), border("B2", "edge top")],
                expect: "continuous|border weight medium|border weight medium|line style none"),
        borders("H B D", [border("B2", "edge top"), border("B2", "edge top", "weight"), border("C3", "edge bottom"), border("C3", "edge bottom", "weight"), border("B2", "edge left"), border("B2", "edge bottom")],
                expect: "continuous|border weight thin|continuous|border weight thin|line style none|line style none"),
        borders("H B C", [border("B2", "edge top"), border("B2", "edge top", "weight"), border("C3", "edge bottom"), border("C3", "edge bottom", "weight"), border("B2", "edge left")],
                expect: "continuous|border weight thin|continuous|border weight medium|line style none"),
        borders("H B U", [border("B2", "edge top"), border("B2", "edge top", "weight"), border("C3", "edge bottom"), border("B2", "edge left")],
                expect: "continuous|border weight thin|double|line style none"),
        // "Line Color>" opens a submenu. Title guessed. Weak check: the Borders menu stays open behind it, and the search through
        // its items may also find a submenu that is closed but still kept in memory.
        // tab title guessed ("Border" tab of Format Cells)
        Check(keys: ["H B M"], setup: square, opens: Opens(showing: "Format Cells", selected: "Border")),

        // Orientation. The expected values are guessed: Excel's XlOrientation gives named values for up, down and vertical, and plain degrees for the 45-degree angles.
        Check(keys: ["H F Q O"], setup: square, read: [orientation], expect: "45"),
        Check(keys: ["H F Q L"], setup: square, read: [orientation], expect: "-45"),
        Check(keys: ["H F Q V"], setup: square, read: [orientation], expect: "orientation vertical"),
        Check(keys: ["H F Q U"], setup: square, read: [orientation], expect: "orientation upward"),
        Check(keys: ["H F Q D"], setup: square, read: [orientation], expect: "orientation downward"),
        // tab title guessed ("Alignment" tab of Format Cells)
        Check(keys: ["H F Q M"], setup: square, opens: Opens(showing: "Format Cells", selected: "Alignment")),

        // Merge: across = one merge per row, cells = one block; neither centres.
        Check(keys: ["H M A"], setup: square, read: [mergeAreas], expect: "$B$2:$C$2|$B$3:$C$3|horizontal align general"),
        Check(keys: ["H M M"], setup: square, read: [mergeAreas], expect: "$B$2:$C$3|$B$2:$C$3|horizontal align general"),

        // Format drop-down
        // "Tab Color>" opens a submenu. Title guessed. This check has the same weakness as H B I.
        Check(keys: ["H O L"], setup: [#"select range "B2" of ws"#], read: [#"return "" & (locked of range "B2" of ws)"#], expect: "false"),

        // AutoSum: with a column of numbers selected, Excel writes the formula straight into the cell below.
        autoSum("H U S", "SUM"),
        autoSum("H U A", "AVERAGE"),
        autoSum("H U C", "COUNT"),
        autoSum("H U M", "MAX"),
        autoSum("H U I", "MIN"),

        // Clear drop-down. The setup's hyperlink syntax is guessed. The link is never followed, so nothing goes on the network.
        Check(keys: ["H E R"], setup: [#"set value of range "B2" of ws to "link""#,
                                       #"make new hyperlink at (range "B2" of ws) with properties {address:"https://example.com/"}"#,
                                       #"select range "B2" of ws"#],
              read: [#"return "" & (count of hyperlinks of ws) & "|" & (value of range "B2" of ws)"#], expect: "0|link"),

        // Reapply: the data under a filter for "a" is changed, so reapplying it hides and shows different rows.
        Check(keys: ["H S Y"], setup: table + [#"autofilter range (range "A1:B4" of ws) field 1 criteria1 "a""#,
                                                #"set value of range "A2" of ws to "a""#, #"set value of range "A3" of ws to "z""#,
                                                #"select range "A1" of ws"#],
              read: [#"return "" & (hidden of row 2 of ws) & (hidden of row 3 of ws) & (hidden of row 4 of ws)"#], expect: "falsetruetrue"),

        // Find & Select: which cells end up selected.
        selects("H F D U", setup: numbers, expect: "$D$1"),
        selects("H F D M", setup: [#"add comment (range "C3" of ws) comment text "n""#], expect: "$C$3"),
        // setup syntax guessed (make new format condition with properties)
        selects("H F D C", setup: [#"make new format condition at (range "C3" of ws) with properties {format condition type:cell value, condition operator:operator greater, formula 1:"=0"}"#],
                expect: "$C$3"),
        selects("H F D N", setup: numbers, expect: "$A$1:$B$1"),
        selects("H F D V", setup: [#"add data validation (validation of range "C3" of ws) type validate whole number operator operator between formula1 "1" formula2 "9""#],
                expect: "$C$3"),

        // Copy drop-down
        // The form of the value read back ("copy mode") is guessed. Editing B2 in setup ends any earlier copy, so before and after differ.
        Check(keys: ["H C C"], setup: [#"set value of range "B2" of ws to "x""#, #"select range "B2" of ws"#],
              read: [#"return "" & (cut copy mode)"#], expect: "copy mode",
              cannotUndo: "copying is not an edit: Excel puts nothing on its undo list (nor does it on Windows)"),
        dialog(["H C P"], "Copy Picture"), // title guessed,
    ]

    /// Second passes for the on/off sequences: the same keys must also switch the thing off.
    static let offChecks: [Check] = [
        Check(keys: ["W F F"], setup: [#"select range "B3" of ws"#, #"set freeze panes of window 1 of wb to true"#],
              read: [#"return "" & (freeze panes of window 1 of wb)"#], expect: "false"),
        Check(keys: ["H S F", "A T", "D F F"], setup: table + [#"autofilter range (range "A1:B4" of ws)"#, #"select range "A1" of ws"#],
              read: [#"return "" & (autofilter mode of ws)"#], expect: "false"),
        Check(keys: ["H 1"], setup: [#"set bold of font object of range "B2:C3" of ws to true"#] + square,
              read: [font], expect: "false|false|underline style none"),
        Check(keys: ["H 3 U"], setup: [#"set underline of font object of range "B2:C3" of ws to underline style single"#] + square,
              read: [font], expect: "false|false|underline style none"),
        Check(keys: ["H W"], setup: [#"set wrap text of range "B2:C3" of ws to true"#] + square,
              read: [#"return "" & (wrap text of range "C3" of ws)"#], expect: "false"),
        Check(keys: ["W V G"], setup: [#"set display gridlines of window 1 of wb to false"#] + square,
              read: [#"return "" & (display gridlines of window 1 of wb) & (display headings of window 1 of wb)"#], expect: "truetrue"),
        Check(keys: ["M H"], setup: numbers + [#"set display formulas of window 1 of wb to true"#],
              read: [#"return "" & (display formulas of window 1 of wb)"#], expect: "false"),
        Check(keys: ["H M C"], setup: [#"merge (range "B2:C2" of ws)"#, #"select range "B2" of ws"#],
              read: [#"return "" & (merge cells of range "B2" of ws)"#], expect: "false"),
    ]

    // Helpers for the checks added with the full Windows mapping.
    /// Excel reports an error, not zero, on some versions when a sheet has no notes or links.
    private static let noteCount = ["try", "set n to count of Excel comments of ws", "on error", "set n to 0", "end try",
                                    #"return "" & n & "|" & (value of range "B2" of ws)"#]
    private static let linkCount = ["try", "set n to count of hyperlinks of range \"B2\" of ws", "on error", "set n to 0", "end try",
                                    #"return "" & n & "|" & (value of range "B2" of ws)"#]
    /// `none` when the sheet has no print area. Excel can hand back either missing value or "".
    private static let printArea = [
        "set p to print area of page setup object of ws",
        #"if p is missing value or p is "" then return "none""#,
        #"return "" & p"#,
    ]
    private static func pageBreaks(row: Int, column: Int) -> String {
        "return \"\" & ((page break of row \(row) of ws) is page break manual) & \"|\" & ((page break of column \(column) of ws) is page break manual)"
    }
    /// A sheet-level name on A1, and D1 =A1+B1 that still uses the plain reference. Without a name, Apply Names and Paste Names are greyed out.
    private static let named = numbers + [
        #"make new named item at ws with properties {name:"first", references:("='" & (name of ws) & "'!$A$1")}"#,
    ]
    private static let autoSumColumn = [#"set value of range "B1:B3" of ws to {{1}, {2}, {3}}"#, #"select range "B1:B3" of ws"#]
    private static let autoSummed = #"return "" & (formula of range "B4" of ws)"#
    private static let divideByZero = [#"set formula of range "D1" of ws to "=1/A1""#, #"select range "D1" of ws"#]
    private static let invalidEntry = [
        #"add data validation (validation of range "B2" of ws) type validate whole number alert style valid alert stop operator operator between formula1 "1" formula2 "10""#,
        #"set value of range "B2" of ws to 50"#, #"select range "B2" of ws"#,
    ]
    private static let circles = "validation circles cannot be read back from Excel (no AppleScript property or shape shows them)"
    private static let orientation = #"return "" & (orientation of range "C3" of ws)"#
    private static let mergeAreas = #"return "" & (get address (merge area of range "B2" of ws)) & "|" & (get address (merge area of range "B3" of ws)) & "|" & (horizontal alignment of range "B2" of ws)"#
    private static let columnOfNumbers = [#"set value of range "B2:B4" of ws to {{1}, {2}, {3}}"#, #"select range "B2:B4" of ws"#]
    private static let autoSumFormula = #"return "" & (formula of range "B5" of ws)"#
    private static let selectedCells = #"return "" & (get address (selection of window 1 of wb))"#
    private static let selectingOnly = "selecting cells is not an edit: Excel puts nothing on its undo list (nor does it on Windows)"

    private static func autoSum(_ keys: String, _ function: String) -> Check {
        Check(keys: [keys], setup: columnOfNumbers, read: [autoSumFormula], expect: "=\(function)(B2:B4)")
    }

    /// Find & Select items that select cells of a kind: A1 is selected first, so the whole sheet is searched.
    private static func selects(_ keys: String, setup: [String], expect: String) -> Check {
        Check(keys: [keys], setup: setup + [#"select range "A1" of ws"#], read: [selectedCells], expect: expect, cannotUndo: selectingOnly)
    }
}
