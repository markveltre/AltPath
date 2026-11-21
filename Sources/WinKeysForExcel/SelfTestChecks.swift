/// What an action is expected to open instead of changing the sheet directly.
struct Opens {
    enum Kind {
        case dialog, popup, textEdit, ribbonToggle
    }

    var kind = Kind.dialog
    /// Text that must appear in the dialog's title or contents (or the ribbon button's title).
    var showing: String
    /// A radio button or checkbox that must be switched on in the dialog.
    var selected: String?
    /// Button to press instead of Cancel, when the effect is then read back.
    var confirm: String?
    /// Set when what opens is an ordinary window, not a dialog: text in its title.
    var windowTitle: String?

    var expectedWindowTitle: String { windowTitle ?? showing }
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

    private static let numbers = [
        #"set value of range "A1:B1" of ws to {{1, 2}}"#,
        #"set formula of range "D1" of ws to "=A1+B1""#,
    ]
    private static let copyFormula = numbers + [#"copy range (range "D1" of ws)"#, #"select range "F1" of ws"#]
    private static let table = [#"set value of range "A1:B4" of ws to {{"name", "amt"}, {"c", 3}, {"a", 1}, {"b", 2}}"#]
    private static let pastedValue = [#"return "" & (formula of range "F1" of ws) & "|" & (has formula of range "F1" of ws)"#]
    private static let square = [#"select range "B2:C3" of ws"#]
    private static let outlined = [#"border around (range "B2:C3" of ws) line style continuous weight border weight thin"#] + square
    private static let arrows = "tracer arrows cannot be read back from Excel (its \"navigate arrow\" command returns a parameter error on the Mac)"
    private static let grouped = [#"group (rows 2 thru 3 of ws)"#]

    private static func border(_ cell: String, _ side: String, _ property: String = "line style") -> String {
        "(\(property) of (get border (range \"\(cell)\" of ws) which border \(side)))"
    }

    private static func dialog(_ keys: [String], _ showing: String, setup: [String] = [#"select range "B2" of ws"#]) -> Check {
        Check(keys: keys, setup: setup, opens: Opens(showing: showing))
    }

    private static func pasteSpecial(_ key: String, option: String, setup: [String], read: String, expect: String) -> Check {
        Check(keys: [key], setup: setup, opens: Opens(showing: "Paste Special", selected: option, confirm: "OK"), read: [read], expect: expect)
    }

    static let all: [Check] = [
        // Paste
        Check(keys: ["H V V"], setup: copyFormula, read: pastedValue, expect: "3|false"),
        Check(keys: ["H V F"], setup: copyFormula, read: [#"return "" & (formula of range "F1" of ws)"#], expect: "=C1+D1"),
        Check(keys: ["H V R"],
              setup: numbers + [#"set number format of range "A1" of ws to "0.00""#, #"copy range (range "A1" of ws)"#, #"select range "B1" of ws"#],
              read: [#"return "" & (number format of range "B1" of ws) & "|" & ((value of range "B1" of ws) = 2)"#], expect: "0.00|true"),
        Check(keys: ["H V T"],
              setup: [#"set value of range "A1:A3" of ws to {{1}, {2}, {3}}"#, #"copy range (range "A1:A3" of ws)"#, #"select range "C1" of ws"#],
              read: [#"return "" & ((value of range "E1" of ws) = 3) & "|" & (value of range "C2" of ws)"#], expect: "true|"),
        Check(keys: ["H V S"], setup: copyFormula, opens: Opens(showing: "Paste Special"),
              read: [#"return "" & (formula of range "F1" of ws)"#], expect: ""),
        pasteSpecial("E S V", option: "Values", setup: copyFormula, read: pastedValue[0], expect: "3|false"),
        pasteSpecial("E S F", option: "Formulas", setup: copyFormula, read: #"return "" & (formula of range "F1" of ws)"#, expect: "=C1+D1"),
        pasteSpecial("E S T", option: "Formats",
                     setup: numbers + [#"set number format of range "A1" of ws to "0.00""#, #"copy range (range "A1" of ws)"#, #"select range "B1" of ws"#],
                     read: #"return "" & (number format of range "B1" of ws) & "|" & ((value of range "B1" of ws) = 2)"#, expect: "0.00|true"),
        pasteSpecial("E S W", option: "Column widths",
                     setup: [#"set value of range "A1" of ws to 7"#, #"set column width of column 1 of ws to 20"#, #"copy range (range "A1" of ws)"#, #"select range "D1" of ws"#],
                     read: #"return "" & ((column width of column 4 of ws) = 20) & "|" & (value of range "D1" of ws)"#, expect: "true|"),
        pasteSpecial("E S E", option: "Transpose",
                     setup: [#"set value of range "A1:A3" of ws to {{1}, {2}, {3}}"#, #"copy range (range "A1:A3" of ws)"#, #"select range "C1" of ws"#],
                     read: #"return "" & ((value of range "E1" of ws) = 3) & "|" & (value of range "C2" of ws)"#, expect: "true|"),

        // Rows, columns, sheets
        Check(keys: ["H O I", "O C A"], setup: [#"set value of range "B5" of ws to "a very long piece of text indeed, far wider than a column""#, #"select range "B5" of ws"#],
              read: [#"return "" & ((column width of column 2 of ws) > 25)"#], expect: "true"),
        Check(keys: ["H O A", "O R A"], setup: [#"set value of range "B5" of ws to "x""#, #"set row height of row 5 of ws to 60"#, #"select range "B5" of ws"#],
              read: [#"return "" & ((row height of row 5 of ws) < 40)"#], expect: "true"),
        dialog(["H O W", "O C W"], "Column Width"),
        dialog(["H O H", "O R E"], "Row Height"),
        Check(keys: ["H O R", "O H R"], setup: [#"select range "B2" of ws"#], opens: Opens(kind: .textEdit, showing: "sheet name"),
              read: [#"return "" & (name of ws)"#], expect: "$SHEET"),
        dialog(["H O E", "O E"], "Format Cells"),
        Check(keys: ["H O U R", "O R H"], setup: [#"select range "A2:A3" of ws"#],
              read: [#"return "" & (hidden of row 2 of ws) & (hidden of row 3 of ws) & (hidden of row 4 of ws)"#], expect: "truetruefalse"),
        Check(keys: ["H O U C", "O C H"], setup: [#"select range "B1" of ws"#],
              read: [#"return "" & (hidden of column 2 of ws) & (hidden of column 3 of ws)"#], expect: "truefalse"),
        Check(keys: ["H O U O", "O R U"], setup: [#"set hidden of row 2 of ws to true"#, #"select range "A1:A3" of ws"#],
              read: [#"return "" & (hidden of row 2 of ws)"#], expect: "false"),
        Check(keys: ["H O U L", "O C U"], setup: [#"set hidden of column 2 of ws to true"#, #"select range "A1:C1" of ws"#],
              read: [#"return "" & (hidden of column 2 of ws)"#], expect: "false"),
        Check(keys: ["H I R", "I R"], setup: [#"set value of range "A2" of ws to "x""#, #"select range "A2" of ws"#],
              read: [#"return "" & (value of range "A3" of ws) & "|" & (value of range "A2" of ws)"#], expect: "x|"),
        Check(keys: ["H I C", "I C"], setup: [#"set value of range "B1" of ws to "x""#, #"select range "B1" of ws"#],
              read: [#"return "" & (value of range "C1" of ws) & "|" & (value of range "B1" of ws)"#], expect: "x|"),
        dialog(["H I I", "I E"], "Insert"),
        Check(keys: ["H I S", "I W"], setup: [#"set value of range "A1" of ws to (count of sheets of wb)"#, #"select range "A1" of ws"#],
              read: [#"return "" & ((count of sheets of wb) - ((value of range "A1" of ws) as integer))"#], expect: "1"),
        Check(keys: ["H D R"], setup: [#"set value of range "A2:A3" of ws to {{"x"}, {"y"}}"#, #"select range "A2" of ws"#],
              read: [#"return "" & (value of range "A2" of ws) & "|" & (value of range "A3" of ws)"#], expect: "y|"),
        Check(keys: ["H D C"], setup: [#"set value of range "B1:C1" of ws to {{"x", "y"}}"#, #"select range "B1" of ws"#],
              read: [#"return "" & (value of range "B1" of ws) & "|" & (value of range "C1" of ws)"#], expect: "y|"),
        dialog(["H D D", "E D"], "Delete"),
        Check(keys: ["H D S", "E L"], setup: [#"select range "A1" of ws"#],
              read: ["try", "get name of ws", #"return "still there""#, "on error", #"return "deleted, " & ((count of sheets of wb) > 0)"#, "end try"], expect: "deleted, true"),
        dialog(["E M"], "Move or Copy"),

        // Borders
        Check(keys: ["H B A"], setup: square,
              read: ["return \"\" & \(border("B2", "edge right")) & \"|\" & \(border("C3", "edge bottom")) & \"|\" & \(border("B2", "edge top", "weight"))"],
              expect: "continuous|continuous|border weight thin"),
        Check(keys: ["H B S"], setup: square,
              read: ["return \"\" & \(border("B2", "edge left")) & \"|\" & \(border("C3", "edge bottom")) & \"|\" & \(border("B2", "edge right"))"],
              expect: "continuous|continuous|line style none"),
        Check(keys: ["H B T"], setup: square,
              read: ["return \"\" & \(border("B2", "edge left", "weight")) & \"|\" & \(border("B2", "edge right"))"],
              expect: "border weight medium|line style none"),
        Check(keys: ["H B P"], setup: square,
              read: ["return \"\" & \(border("B2", "edge top")) & \"|\" & \(border("C2", "edge top")) & \"|\" & \(border("B2", "edge left")) & \"|\" & \(border("B3", "edge bottom"))"],
              expect: "continuous|continuous|line style none|line style none"),
        Check(keys: ["H B O"], setup: square,
              read: ["return \"\" & \(border("B3", "edge bottom")) & \"|\" & \(border("C3", "edge bottom")) & \"|\" & \(border("B2", "edge top"))"],
              expect: "continuous|continuous|line style none"),
        Check(keys: ["H B L"], setup: square,
              read: ["return \"\" & \(border("B2", "edge left")) & \"|\" & \(border("B3", "edge left")) & \"|\" & \(border("C2", "edge right"))"],
              expect: "continuous|continuous|line style none"),
        Check(keys: ["H B R"], setup: square,
              read: ["return \"\" & \(border("C2", "edge right")) & \"|\" & \(border("C3", "edge right")) & \"|\" & \(border("B2", "edge left"))"],
              expect: "continuous|continuous|line style none"),
        Check(keys: ["H B N"], setup: outlined,
              read: ["return \"\" & \(border("B2", "edge left")) & \"|\" & \(border("C3", "edge bottom"))"],
              expect: "line style none|line style none"),

        // Font, number format, alignment
        Check(keys: ["H H"], setup: square, opens: Opens(kind: .popup, showing: "No Fill")),
        Check(keys: ["H F C"], setup: square, opens: Opens(kind: .popup, showing: "Automatic")),
        Check(keys: ["H F P"], setup: square, opens: Opens(kind: .ribbonToggle, showing: "Format")),
        Check(keys: ["H 1"], setup: square, read: [#"return "" & (bold of font object of range "C3" of ws)"#], expect: "true"),
        Check(keys: ["H 2"], setup: square, read: [#"return "" & (italic of font object of range "C3" of ws)"#], expect: "true"),
        Check(keys: ["H 3"], setup: square, read: [#"return "" & (underline of font object of range "C3" of ws)"#], expect: "underline style single"),
        Check(keys: ["H K"], setup: [#"set value of range "B2" of ws to 1234.5"#] + square,
              read: [##"return "" & ((number format of range "C3" of ws) contains "#,##0.00")"##], expect: "true"),
        Check(keys: ["H P"], setup: [#"set value of range "B2" of ws to 0.5"#] + square,
              read: [#"return "" & (number format of range "C3" of ws)"#], expect: "0%"),
        Check(keys: ["H A N"], setup: [#"set value of range "B2" of ws to 1234.5"#] + square,
              read: [##"return "" & ((number format of range "C3" of ws) contains "#,##0.00") & "|" & ((number format of range "C3" of ws) contains "_(")"##], expect: "true|true"),
        Check(keys: ["H 0"], setup: [#"set value of range "B2" of ws to 1.5"#, #"set number format of range "B2:C3" of ws to "0.0""#] + square,
              read: [#"return "" & (number format of range "C3" of ws)"#], expect: "0.00"),
        Check(keys: ["H 9"], setup: [#"set value of range "B2" of ws to 1.5"#, #"set number format of range "B2:C3" of ws to "0.0""#] + square,
              read: [#"return "" & (number format of range "C3" of ws)"#], expect: "0"),
        Check(keys: ["H A L"], setup: square, read: [#"return "" & (horizontal alignment of range "C3" of ws)"#], expect: "horizontal align left"),
        Check(keys: ["H A C"], setup: square, read: [#"return "" & (horizontal alignment of range "C3" of ws)"#], expect: "horizontal align center"),
        Check(keys: ["H A R"], setup: square, read: [#"return "" & (horizontal alignment of range "C3" of ws)"#], expect: "horizontal align right"),
        Check(keys: ["H A T"], setup: square, read: [#"return "" & (vertical alignment of range "C3" of ws)"#], expect: "vertical alignment top"),
        Check(keys: ["H A M"], setup: square, read: [#"return "" & (vertical alignment of range "C3" of ws)"#], expect: "vertical alignment center"),
        Check(keys: ["H A B"], setup: [#"set vertical alignment of range "B2:C3" of ws to vertical alignment top"#] + square,
              read: [#"return "" & (vertical alignment of range "C3" of ws)"#], expect: "vertical alignment bottom"),
        Check(keys: ["H M C"], setup: [#"set value of range "B2" of ws to "t""#, #"select range "B2:C2" of ws"#],
              read: [#"return "" & (merge cells of range "C2" of ws) & "|" & (horizontal alignment of range "B2" of ws) & "|" & (value of range "B2" of ws)"#],
              expect: "true|horizontal align center|t"),
        Check(keys: ["H M U"], setup: [#"merge (range "B2:C2" of ws)"#, #"select range "B2" of ws"#],
              read: [#"return "" & (merge cells of range "B2" of ws)"#], expect: "false"),
        Check(keys: ["H W"], setup: square, read: [#"return "" & (wrap text of range "C3" of ws)"#], expect: "true"),
        Check(keys: ["H E A", "E A A"], setup: [#"set value of range "B2" of ws to 5"#, #"set number format of range "B2" of ws to "0.00""#, #"select range "B2" of ws"#],
              read: [#"return "" & (value of range "B2" of ws) & "|" & (number format of range "B2" of ws)"#], expect: "|General"),
        Check(keys: ["H E F", "E A F"], setup: [#"set value of range "B2" of ws to 5"#, #"set number format of range "B2" of ws to "0.00""#, #"select range "B2" of ws"#],
              read: [#"return "" & ((value of range "B2" of ws) = 5) & "|" & (number format of range "B2" of ws)"#], expect: "true|General"),
        Check(keys: ["H E C", "E A C"], setup: [#"set value of range "B2" of ws to 5"#, #"set number format of range "B2" of ws to "0.00""#, #"select range "B2" of ws"#],
              read: [#"return "" & (value of range "B2" of ws) & "|" & (number format of range "B2" of ws)"#], expect: "|0.00"),
        Check(keys: ["E I D"], setup: [#"set value of range "B2" of ws to 5"#, #"select range "B2:B4" of ws"#],
              read: [#"return "" & ((value of range "B4" of ws) = 5) & "|" & (value of range "B5" of ws)"#], expect: "true|"),
        Check(keys: ["E I R"], setup: [#"set value of range "B2" of ws to 5"#, #"select range "B2:D2" of ws"#],
              read: [#"return "" & ((value of range "D2" of ws) = 5) & "|" & (value of range "E2" of ws)"#], expect: "true|"),

        // Find
        Check(keys: ["H F D F", "E F"], setup: square, opens: Opens(showing: "Find what", windowTitle: "Find & Replace")),
        Check(keys: ["H F D R", "E E"], setup: square, opens: Opens(showing: "Replace with", windowTitle: "Find & Replace")),
        dialog(["H F D G", "E G"], "Go To"),
        dialog(["H F D S"], "Go To Special"),

        // Sort, filter, outline, data tools
        Check(keys: ["H S S", "A S A"], setup: table + [#"select range "A3" of ws"#],
              read: [#"return "" & (value of range "A1" of ws) & (value of range "A2" of ws) & (value of range "A3" of ws) & (value of range "A4" of ws) & ((value of range "B2" of ws) = 1)"#],
              expect: "nameabctrue"),
        Check(keys: ["H S O", "A S D"], setup: table + [#"select range "A3" of ws"#],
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
        dialog(["A V V", "D L"], "Validation"),
        dialog(["A E", "D E"], "Text", setup: [#"set value of range "B2" of ws to "a,b""#, #"select range "B2" of ws"#]),
        dialog(["A M"], "Duplicates", setup: table + [#"select range "A2" of ws"#]),
        dialog(["N V", "D P"], "PivotTable", setup: table + [#"select range "A2" of ws"#]),
        Check(keys: ["N C", "N N", "N Q"], setup: table + [#"select range "A1:B4" of ws"#],
              read: [#"return "" & (count of chart objects of ws)"#], expect: "1"),

        // Formulas
        Check(keys: ["M P", "T U T"], setup: numbers + [#"select range "D1" of ws"#],
              read: [#"return "" & (formula of range "D1" of ws) & (value of range "A1" of ws as integer)"#], expect: "=A1+B11", unverifiable: arrows),
        Check(keys: ["M D", "T U D"], setup: numbers + [#"select range "A1" of ws"#],
              read: [#"return "" & (formula of range "D1" of ws) & (value of range "A1" of ws as integer)"#], expect: "=A1+B11", unverifiable: arrows),
        Check(keys: ["M A A", "T U A"], setup: numbers + [#"show precedents (range "D1" of ws)"#, #"select range "F5" of ws"#],
              read: [#"return "" & (formula of range "D1" of ws) & (value of range "A1" of ws as integer)"#], expect: "=A1+B11", unverifiable: arrows),
        Check(keys: ["M H"], setup: numbers, read: [#"return "" & (display formulas of window 1 of wb)"#], expect: "true"),
        dialog(["M N"], "Name"),
        dialog(["M M D", "I N D"], "Name"),

        // View, page, print
        Check(keys: ["W F F"], setup: [#"select range "B3" of ws"#],
              read: [#"return "" & (freeze panes of window 1 of wb) & (split row of window 1 of wb) & (split column of window 1 of wb)"#], expect: "true21"),
        Check(keys: ["W F R"], setup: [#"select range "C5" of ws"#],
              read: [#"return "" & (freeze panes of window 1 of wb) & (split row of window 1 of wb) & (split column of window 1 of wb)"#], expect: "true10"),
        Check(keys: ["W F C"], setup: [#"select range "C5" of ws"#],
              read: [#"return "" & (freeze panes of window 1 of wb) & (split row of window 1 of wb) & (split column of window 1 of wb)"#], expect: "true01"),
        Check(keys: ["W V G"], setup: square, read: [#"return "" & (display gridlines of window 1 of wb)"#], expect: "false"),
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
              read: [#"return "" & (bold of font object of range "C3" of ws)"#], expect: "false"),
        Check(keys: ["H 3"], setup: [#"set underline of font object of range "B2:C3" of ws to underline style single"#] + square,
              read: [#"return "" & (underline of font object of range "C3" of ws)"#], expect: "underline style none"),
        Check(keys: ["H W"], setup: [#"set wrap text of range "B2:C3" of ws to true"#] + square,
              read: [#"return "" & (wrap text of range "C3" of ws)"#], expect: "false"),
        Check(keys: ["W V G"], setup: [#"set display gridlines of window 1 of wb to false"#] + square,
              read: [#"return "" & (display gridlines of window 1 of wb)"#], expect: "true"),
        Check(keys: ["M H"], setup: numbers + [#"set display formulas of window 1 of wb to true"#],
              read: [#"return "" & (display formulas of window 1 of wb)"#], expect: "false"),
        Check(keys: ["H M C"], setup: [#"merge (range "B2:C2" of ws)"#, #"select range "B2" of ws"#],
              read: [#"return "" & (merge cells of range "B2" of ws)"#], expect: "false"),
    ]
}
