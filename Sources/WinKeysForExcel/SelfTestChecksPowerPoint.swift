import Foundation

/// PowerPoint's checks. Each check's setup and read lines run inside `tell application
/// "Microsoft PowerPoint"` with `pres` bound to the scratch presentation and `sld` to a
/// fresh slide added at its end for this check.
extension Check {
    static let powerpoint: [Check] = []
}
