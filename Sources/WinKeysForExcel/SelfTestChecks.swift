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

    /// Bump when the code that carries a check out (`Session.run` and what it calls in
    /// SelfTest.swift) changes what a pass means. Every earlier pass then stops counting.
    static let procedureVersion = "2"

    /// Everything this check does and expects, so that editing any of it changes the signature.
    private var written: String {
        let opened = opens.map { "\($0.kind)|\($0.showing)|\($0.selected ?? "")|\($0.confirm ?? "")|\($0.standardWindow)" } ?? ""
        return ([keys.joined(separator: ","), opened, expect, unverifiable ?? "", cannotUndo ?? ""] + setup + ["read"] + read)
            .joined(separator: "\u{1F}")
    }

    /// Goes into the self-test fingerprint of a sequence: which checks tried it out, what
    /// exactly they did and expected, and the version of the checking procedure. A pass
    /// earned with a different check does not switch the sequence on.
    static func signature(_ sequence: KeySequence) -> String {
        let keys = sequence.keys.joined(separator: " ")
        let checks = (all + offChecks).filter { $0.keys.contains(keys) }.map(\.written)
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

    static let all: [Check] = [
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
        Check(keys: ["N C 1"], setup: table + [#"select range "A1:B4" of ws"#], read: chart, expect: "1 chart: column clustered"),
        Check(keys: ["N N 1"], setup: table + [#"select range "A1:B4" of ws"#], read: chart, expect: "1 chart: line chart"),
        Check(keys: ["N Q"], setup: table + [#"select range "A1:B4" of ws"#], read: chart, expect: "1 chart: pie chart"),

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
}
