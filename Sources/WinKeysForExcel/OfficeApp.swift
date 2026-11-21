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

    /// The self-test check signature that goes into each result's fingerprint. Only Excel
    /// has written checks; in Word and PowerPoint a ribbon control found exactly once is
    /// the test, so nothing about a check can change.
    func checkSignature(_ sequence: KeySequence) -> String {
        self == .excel ? Check.signature(sequence) : "no checks"
    }
}
