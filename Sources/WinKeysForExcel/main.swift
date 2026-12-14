import AppKit

// Before anything writes preferences: tells a first launch from an existing user (Tutorial.swift).
TutorialGate.noteLaunch()

if let flag = CommandLine.arguments.firstIndex(of: "--self-test") {
    let rest = Array(CommandLine.arguments[(flag + 1)...])
    setvbuf(stdout, nil, _IOLBF, 0)
    exit(SelfTest.run(
        onlyKeys: rest.enumerated().filter { !$0.element.hasPrefix("--") && ($0.offset == 0 || rest[$0.offset - 1] != "--app") }.map(\.element), onlyFailed: rest.contains("--failed"), keyTipsOnly: rest.contains("--keytips"),
        reportOnly: rest.contains("--report"),
        app: rest.firstIndex(of: "--app").flatMap { rest.indices.contains($0 + 1) ? OfficeApp(rawValue: rest[$0 + 1].lowercased()) : nil } ?? .excel))
}

if let flag = CommandLine.arguments.firstIndex(of: "--probe-narrow") {
    let rest = Array(CommandLine.arguments[(flag + 1)...])
    setvbuf(stdout, nil, _IOLBF, 0)
    let named = rest.firstIndex(of: "--app").flatMap { rest.indices.contains($0 + 1) ? rest[$0 + 1].lowercased() : nil }
    guard let office = named.map({ OfficeApp(rawValue: $0) }) ?? .excel else {
        print("Unknown app \(named ?? ""): use excel, word or powerpoint.")
        exit(2)
    }
    exit(NarrowProbe.run(app: office))
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
