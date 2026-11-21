import AppKit

if let flag = CommandLine.arguments.firstIndex(of: "--self-test") {
    let rest = Array(CommandLine.arguments[(flag + 1)...])
    setvbuf(stdout, nil, _IOLBF, 0)
    exit(SelfTest.run(
        onlyKeys: rest.filter { !$0.hasPrefix("--") }, onlyFailed: rest.contains("--failed"), keyTipsOnly: rest.contains("--keytips"),
        reportOnly: rest.contains("--report")))
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
