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

    static let word: [Check] = [
        Check(keys: ["H 1"], setup: wordText, read: ["return (bold of font object of text object of paragraph 1 of doc) as text"], expect: "true"),
        Check(keys: ["H A C"], setup: wordText, read: ["return (alignment of paragraph format of paragraph 1 of doc) as text"], expect: "align paragraph center"),
    ]
}
