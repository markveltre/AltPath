import AppKit

if let flag = CommandLine.arguments.firstIndex(of: "--self-test") {
    let rest = Array(CommandLine.arguments[(flag + 1)...])
    setvbuf(stdout, nil, _IOLBF, 0)
    exit(SelfTest.run(
        onlyKeys: rest.filter { !$0.hasPrefix("--") }, onlyFailed: rest.contains("--failed"), keyTipsOnly: rest.contains("--keytips"),
        reportOnly: rest.contains("--report")))
}

if let flag = CommandLine.arguments.firstIndex(of: "--locate") {
    let rest = Array(CommandLine.arguments[(flag + 1)...])
    setvbuf(stdout, nil, _IOLBF, 0)
    guard let name = rest.first, let office = OfficeApp(rawValue: name.lowercased()) else {
        print("Usage: Altitude --locate word|powerpoint [keys ...]")
        exit(2)
    }
    exit(MainActor.assumeIsolated { SelfTest.locate(office, onlyKeys: Array(rest.dropFirst())) })
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
