import Foundation
import WinKeysCore

/// The Office apps Altitude works in. Each has its own sequence file and self-test results
/// in the app bundle (and in Resources/ of the project).
enum OfficeApp: String, CaseIterable, Sendable {
    case excel, word, powerpoint

    var bundleID: String {
        switch self {
        case .excel: "com.microsoft.Excel"
        case .word: "com.microsoft.Word"
        case .powerpoint: "com.microsoft.Powerpoint"
        }
    }

    var name: String {
        switch self {
        case .excel: "Excel"
        case .word: "Word"
        case .powerpoint: "PowerPoint"
        }
    }

    /// The name AppleScript knows the app by.
    var scriptName: String { "Microsoft \(name)" }

    /// Excel keeps the file names it had before Word and PowerPoint joined.
    var sequencesResource: String { self == .excel ? "sequences" : "sequences-\(rawValue)" }
    var resultsResource: String { self == .excel ? "selftest-results" : "selftest-results-\(rawValue)" }

    init?(bundleID: String?) {
        guard let app = Self.allCases.first(where: { $0.bundleID == bundleID }) else { return nil }
        self = app
    }

    /// The self-test check signature that goes into each result's fingerprint: which of
    /// this app's checks tried the sequence out, and exactly what they did.
    func checkSignature(_ sequence: KeySequence) -> String {
        let checks = Check.checks(for: self)
        let keys = sequence.keys.joined(separator: " ")
        // Word and PowerPoint: a sequence nobody wrote a check for keeps the signature its
        // "located" pass was earned with.
        if self != .excel, !(checks.all + checks.off).contains(where: { $0.keys.contains(keys) }) { return "no checks" }
        return Check.signature(sequence, among: checks.all + checks.off)
    }

    /// AppleScript lines run inside `tell application "Microsoft <name>"`.
    func script(_ lines: [String], timeoutSeconds: Int = 5) -> String {
        self == .excel ? ExcelScript.source(lines: lines, timeoutSeconds: timeoutSeconds)
            : (["with timeout of \(timeoutSeconds) seconds", "tell application \"\(scriptName)\""] + lines + ["end tell", "end timeout"])
                .joined(separator: "\n")
    }

    /// What one open file is called in the app's scripting: workbook, document, presentation.
    var fileKind: String {
        switch self {
        case .excel: "workbook"
        case .word: "document"
        case .powerpoint: "presentation"
        }
    }

    /// The other ribbon tab a check starts from, so the action has to find its own way.
    func otherTab(than tab: String) -> String {
        self == .excel ? (tab == "Data" ? "Home" : "Data") : (tab == "Insert" ? "Home" : "Insert")
    }

    /// Accessibility roles of the document area: where the keyboard must be after a command.
    var documentFocusRoles: Set<String> {
        switch self {
        case .excel: ["AXLayoutArea"]
        case .word: ["AXTextArea", "AXLayoutArea", "AXSplitGroup"]
        case .powerpoint: ["AXLayoutArea", "AXTextArea", "AXScrollArea", "AXGroup"]
        }
    }
}
