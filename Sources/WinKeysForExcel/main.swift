import AppKit

if let flag = CommandLine.arguments.firstIndex(of: "--self-test") {
    let rest = Array(CommandLine.arguments[(flag + 1)...])
    exit(SelfTest.run(onlyKeys: rest.filter { $0 != "--failed" }, onlyFailed: rest.contains("--failed")))
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
