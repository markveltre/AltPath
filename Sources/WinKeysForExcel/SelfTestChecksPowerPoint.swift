import Foundation

/// PowerPoint's checks. Each check's setup and read lines run inside `tell application
/// "Microsoft PowerPoint"` with `pres` bound to the scratch presentation and `sld` to a
/// fresh slide added at its end for this check.
extension Check {
    /// A title and a body line on the check's slide; the body text gets selected (shape 2).
    static let slideText = [
        "set content of text range of text frame of shape 1 of sld to \"Altitude title\"",
        "set content of text range of text frame of shape 2 of sld to \"Body line one\"",
    ]
    static let bodyText = "text range of text frame of shape 2 of sld"

    static let powerpoint: [Check] = [
        Check(keys: ["H 1"], setup: slideText, read: ["return (bold of font of \(bodyText)) as text"], expect: "true"),
    ]
}
