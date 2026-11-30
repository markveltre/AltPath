import Foundation

/// Word's checks. Each check's setup and read lines run inside `tell application
/// "Microsoft Word"` with `doc` bound to the scratch document; the setup starts from an
/// empty document. Written per drop-down item and menu route (see README > Word and PowerPoint).
extension Check {
    /// Two paragraphs of plain text, all selected.
    static let wordText = [
        "set content of text object of doc to \"Altitude test line one\" & return & \"Second line of text\"",
        "select text object of doc",
    ]

    // word-home
    /// Mixed-case first line, so every Change Case choice reads differently from the seed.
        static let wHomeCaseText = [
            "set content of text object of doc to \"altitude TEST line one\" & return & \"second LINE of text\"",
            "select text object of doc",
        ]
        /// The first 22 characters (the whole first line; case changes keep the length).
        static let wHomeFirstLine = ["return text 1 thru 22 of (content of text object of doc)"]
        /// Line spacing set to Exactly 20 pt, which no menu choice gives.
        static let wHomeSpacingText = wordText + [
            "set line spacing rule of paragraph format of text object of doc to line space exactly",
            "set line spacing of paragraph format of text object of doc to 20",
        ]
        static let wHomeSpacingRead = ["return \"\" & (line spacing rule of paragraph format of paragraph 1 of doc) & \"|\" & ((line spacing of paragraph format of paragraph 1 of doc) as integer)"]
        static func wHomeBorder(_ paragraph: Int, _ side: String) -> String {
            "(line style of (get border (paragraph \(paragraph) of doc) which border border \(side)))"
        }
        static func wHomeBorders(_ keys: String, setup: [String] = Check.wordText, _ parts: [String], expect: String) -> Check {
            Check(keys: [keys], setup: setup, read: ["return \"\" & " + parts.joined(separator: " & \"|\" & ")], expect: expect)
        }
        /// Top and bottom borders on both paragraphs, for No Border to take away.
        static let wHomeBordered = wordText + [
            "set b to get border (paragraph 1 of doc) which border border top", "set line style of b to line style single",
            "set b to get border (paragraph 2 of doc) which border border bottom", "set line style of b to line style single",
        ]
        /// A 2x2 table made from tabbed text, with its inside vertical border taken off and its
        /// cells selected: the diagonal and inside vertical borders are offered only in a table.
        static let wHomeTable = [
            "set content of text object of doc to \"a\" & tab & \"b\" & return & \"c\" & tab & \"d\"",
            "convert to table (text object of doc) separator separate by tabs",
            "set b to get border (table 1 of doc) which border border vertical", "set line style of b to line style none",
            "select text object of table 1 of doc",
        ]
        static func wHomeCellBorder(_ side: String) -> String {
            "(line style of (get border (get cell from table (table 1 of doc) row 1 column 1) which border border \(side)))"
        }

    // word-tabs
    /// Line numbering of the scratch document's (only) section: on or off, and how it restarts.
        static let wLayoutLineNumbering = #"return ((active line of line numbering of page setup of doc) as text) & "|" & ((restart mode of line numbering of page setup of doc) as text)"#
        static let wLayoutLinesOffPage = wordText + [
            "set active line of line numbering of page setup of doc to false",
            "set restart mode of line numbering of page setup of doc to restart page",
        ]
        static let wLayoutLinesOffContinuous = wordText + [
            "set active line of line numbering of page setup of doc to false",
            "set restart mode of line numbering of page setup of doc to restart continuous",
        ]
        static let wLayoutLinesOnContinuous = wordText + [
            "set active line of line numbering of page setup of doc to true",
            "set restart mode of line numbering of page setup of doc to restart continuous",
        ]
        static let wLayoutLinesNotSuppressed = wLayoutLinesOnContinuous + [
            "set no line number of paragraph format of paragraph 1 of doc to false",
            "set no line number of paragraph format of paragraph 2 of doc to false",
        ]
        static let wLayoutSuppressed = #"return ((no line number of paragraph format of paragraph 1 of doc) as text) & "|" & ((no line number of paragraph format of paragraph 2 of doc) as text)"#
        static let wLayoutShapeOnly = "needs a selected shape, and the scratch document has none: Word's dictionary offers no documented way to insert and select one by script, so the item stays disabled and its effect (rotation, flip, z order position, grouping) cannot be read back"
        static let wDrawInkTool = "the ink tool chosen in the Eraser drop-down is not in Word's dictionary"

    // word-menus
    /// wordText with the selection collapsed to an insertion point inside "Altitude" (position 5).
        static let wCaret = wordText + [#"select (create range doc start 5 end 5)"#]

    static let word: [Check] = [
        Check(keys: ["H 1"], setup: wordText, read: ["return (bold of font object of text object of paragraph 1 of doc) as text"], expect: "true"),
        Check(keys: ["H A C"], setup: wordText, read: ["return (alignment of paragraph format of paragraph 1 of doc) as text"], expect: "align paragraph center"),
        // word-home
        Check(keys: ["H 7 S"], setup: wHomeCaseText, read: wHomeFirstLine, expect: "Altitude test line one"),
        Check(keys: ["H 7 L"], setup: wHomeCaseText, read: wHomeFirstLine, expect: "altitude test line one"),
        Check(keys: ["H 7 U"], setup: wHomeCaseText, read: wHomeFirstLine, expect: "ALTITUDE TEST LINE ONE"),
        Check(keys: ["H 7 C"], setup: wHomeCaseText, read: wHomeFirstLine, expect: "Altitude Test Line One"),
        Check(keys: ["H 7 T"], setup: wHomeCaseText, read: wHomeFirstLine, expect: "ALTITUDE test LINE ONE"),
        Check(keys: ["H T E O M"], setup: wordText, opens: Opens(showing: "Colors")),
        Check(keys: ["H T E S S"], setup: wordText, opens: Opens(showing: "Format Text Effects")),
        Check(keys: ["H T E R R"], setup: wordText, opens: Opens(showing: "Format Text Effects")),
        Check(keys: ["H T E G G"], setup: wordText, opens: Opens(showing: "Format Text Effects")),
        Check(keys: ["H F C M"], setup: wordText, opens: Opens(showing: "Colors")),
        Check(keys: ["H F C G M"], setup: wordText, opens: Opens(showing: "Format Text Effects")),
        Check(keys: ["H U D"], setup: wordText, opens: Opens(showing: "Customize Bulleted list")),
        Check(keys: ["H N D"], setup: wordText, opens: Opens(showing: "Customize Numbered list")),
        Check(keys: ["H M D"], setup: wordText, opens: Opens(showing: "Customize Outline Numbered list")),
        Check(keys: ["H M L"], setup: wordText, opens: Opens(showing: "Define New List Style")),
        Check(keys: ["H K 1"], setup: wHomeSpacingText, read: wHomeSpacingRead, expect: "line space single|12"),
        Check(keys: ["H K 2"], setup: wHomeSpacingText, read: wHomeSpacingRead, expect: "line space multiple|14"),
        Check(keys: ["H K 3"], setup: wHomeSpacingText, read: wHomeSpacingRead, expect: "line space1 pt5|18"),
        Check(keys: ["H K 4"], setup: wHomeSpacingText, read: wHomeSpacingRead, expect: "line space double|24"),
        Check(keys: ["H K 5"], setup: wHomeSpacingText, read: wHomeSpacingRead, expect: "line space multiple|30"),
        Check(keys: ["H K 6"], setup: wHomeSpacingText, read: wHomeSpacingRead, expect: "line space multiple|36"),
        Check(keys: ["H K L"], setup: wordText, opens: Opens(showing: "Paragraph")),
        Check(keys: ["H K B"], setup: wordText + ["set space before of paragraph format of text object of doc to 0"],
        read: ["return \"\" & ((space before of paragraph format of paragraph 1 of doc) as integer)"], expect: "12"),
        Check(keys: ["H K A"], setup: wordText + ["set space after of paragraph format of text object of doc to 10"],
        read: ["return \"\" & ((space after of paragraph format of paragraph 1 of doc) as integer)"], expect: "0"),
        Check(keys: ["H H M"], setup: wordText, opens: Opens(showing: "Colors")),
        wHomeBorders("H B B", [wHomeBorder(2, "bottom")], expect: "line style single"),
        wHomeBorders("H B P", [wHomeBorder(1, "top")], expect: "line style single"),
        wHomeBorders("H B L", [wHomeBorder(1, "left")], expect: "line style single"),
        wHomeBorders("H B R", [wHomeBorder(1, "right")], expect: "line style single"),
        wHomeBorders("H B N", setup: wHomeBordered, [wHomeBorder(1, "top"), wHomeBorder(2, "bottom")], expect: "line style none|line style none"),
        wHomeBorders("H B A", [wHomeBorder(1, "top"), wHomeBorder(1, "left"), wHomeBorder(2, "bottom"), wHomeBorder(1, "right"), wHomeBorder(1, "horizontal")],
        expect: "line style single|line style single|line style single|line style single|line style single"),
        wHomeBorders("H B S", [wHomeBorder(1, "top"), wHomeBorder(1, "left"), wHomeBorder(2, "bottom"), wHomeBorder(1, "right"), wHomeBorder(1, "horizontal")],
        expect: "line style single|line style single|line style single|line style single|line style none"),
        wHomeBorders("H B I", [wHomeBorder(1, "horizontal")], expect: "line style single"),
        wHomeBorders("H B Z", [wHomeBorder(1, "horizontal")], expect: "line style single"),
        wHomeBorders("H B V", setup: wHomeTable, ["(line style of (get border (table 1 of doc) which border border vertical))"], expect: "line style single"),
        wHomeBorders("H B W", setup: wHomeTable, [wHomeCellBorder("diagonal down")], expect: "line style single"),
        wHomeBorders("H B U", setup: wHomeTable, [wHomeCellBorder("diagonal up")], expect: "line style single"),
        Check(keys: ["H B H"], setup: wordText, read: ["return \"\" & (count of inline shapes of doc)"], expect: "1"),
        Check(keys: ["H B G"], setup: wordText + ["set table gridlines of view of active window of doc to true"],
        read: ["return (table gridlines of view of active window of doc) as text"], expect: "false",
        cannotUndo: "a view setting: Word does not put it on the undo list (nor does it on Windows)"),
        Check(keys: ["H B O"], setup: wordText, opens: Opens(showing: "Borders and Shading")),
        Check(keys: ["H L C"], setup: wordText + ["set bold of font object of text object of doc to true"],
        read: ["return (bold of font object of text object of paragraph 1 of doc) as text"], expect: "false"),
        Check(keys: ["H F N"], setup: wordText, opens: Opens(showing: "Font")),
        Check(keys: ["H P G"], setup: wordText, opens: Opens(showing: "Paragraph")),
        // word-tabs
        Check(keys: ["G T H B"], setup: wordText, opens: Opens(showing: "Choose Theme or Themed Document")),
        Check(keys: ["G T H A"], setup: wordText, opens: Opens(showing: "Save Current Theme")),
        Check(keys: ["G P C M"], setup: wordText, opens: Opens(showing: "Colors")),
        Check(keys: ["P M A"], setup: wordText, opens: Opens(showing: "Document")),
        Check(keys: ["P J C"], setup: wordText, opens: Opens(showing: "Columns")),
        Check(keys: ["P L N N"], setup: wLayoutLinesOnContinuous, read: ["return (active line of line numbering of page setup of doc) as text"], expect: "false"),
        Check(keys: ["P L N C"], setup: wLayoutLinesOffPage, read: [wLayoutLineNumbering], expect: "true|restart continuous"),
        Check(keys: ["P L N R"], setup: wLayoutLinesOffContinuous, read: [wLayoutLineNumbering], expect: "true|restart page"),
        Check(keys: ["P L N S"], setup: wLayoutLinesOffContinuous, read: [wLayoutLineNumbering], expect: "true|restart section"),
        Check(keys: ["P L N P"], setup: wLayoutLinesNotSuppressed, read: [wLayoutSuppressed], expect: "true|true"),
        Check(keys: ["P L N L"], setup: wordText, opens: Opens(showing: "Line Numbers")),
        Check(keys: ["S T C"], setup: wordText, opens: Opens(showing: "Table of Contents")),
        // word-menus
        Check(keys: ["H F N"], setup: wordText, opens: Opens(showing: "Font")),
        Check(keys: ["H P G"], setup: wordText, opens: Opens(showing: "Paragraph")),
        Check(keys: ["H S L A"], setup: wCaret, read: [#"return ((selection start of selection) as text) & "|" & (((selection end of selection) > 30) as text)"#], expect: "0|true", cannotUndo: "selecting text is not an edit, so Word puts nothing on the undo list (nor does it on Windows)"),
        Check(keys: ["N B"], setup: wCaret, read: [#"return ((content of text object of doc) contains (string id 12)) as text"#], expect: "true"),
        Check(keys: ["N P O"], setup: wCaret, opens: Opens(showing: "Online Pictures")),
        Check(keys: ["N P D"], setup: wCaret, opens: Opens(showing: "Choose a Picture")),
        Check(keys: ["N I"], setup: wordText, opens: Opens(showing: "Insert Hyperlink")),
        Check(keys: ["N K"], setup: wordText, opens: Opens(showing: "Bookmark")),
        Check(keys: ["N R F"], setup: wordText, opens: Opens(showing: "Cross-reference")),
    ]
}
