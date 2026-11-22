import Foundation

/// Word's checks. Each check's setup and read lines run inside `tell application
/// "Microsoft Word"` with `doc` bound to the scratch document; the setup starts from an
/// empty document. Written per drop-down item and menu route (see README > Word and PowerPoint).
extension Check {
    static let word: [Check] = []
}
