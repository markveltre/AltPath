import AppKit
import ApplicationServices
import WinKeysCore

/// `AltPath --probe-narrow [--app excel|word|powerpoint]`: a diagnostic for narrow windows,
/// to run while nobody uses the Mac. On a scratch file made the way the self-test makes one
/// (and closed unsaved the same way), it sets the window to several widths and, at each,
/// writes what Accessibility shows of every main tab's commands (and of each collapsed group
/// on Home, opened and closed again) to dist/narrow-probe/<app>/width-<w>.txt, with the badges
/// the live app would draw there (the tab's control badges, the collapsed groups' "Z" KeyTips,
/// and on Home, with each group opened the way its KeyTip opens it, the badges inside), then runs the
/// self-test's own checks for some Home entries in commonly collapsing groups and writes
/// pass/fail per width to dist/narrow-probe/<app>/results.md.
@MainActor
enum NarrowProbe {
    /// The open files as a list; the app answers "missing value" when none is open.
    static func names(_ list: String) -> [String] {
        list.isEmpty || list == "missing value" ? [] : list.components(separatedBy: ", ")
    }

    static let widths: [CGFloat] = [1400, 1100, 900, 750, 600]
    static let height: CGFloat = 800

    static func tabs(_ app: OfficeApp) -> [String] {
        switch app {
        case .excel: ["Home", "Insert", "Page Layout", "Formulas", "Data", "Review", "View"]
        case .word: ["Home", "Insert", "Design", "Layout", "References", "Review", "View"]
        case .powerpoint: ["Home", "Insert", "Design", "Transitions", "Animations", "Slide Show", "Review", "View"]
        }
    }

    /// Home entries in groups that collapse first; those not in the app's file are skipped.
    static func entries(_ app: OfficeApp) -> [String] {
        switch app {
        case .excel: ["H A C", "H A L", "H A R", "H 1", "H N", "H O I", "H B B", "H W", "H M C"]  // H F C left out: its colour menu does not close again in Excel 16.115 even on a wide ribbon
        case .word: ["H 1", "H A C", "H A L", "H A R", "H B B", "H F C M", "H E"]
        case .powerpoint: ["H 1", "H A C", "H A L", "H A R", "H F C M", "H E"]
        }
    }

    static func run(app: OfficeApp) -> Int32 {
        guard let root = SelfTest.projectRoot() else {
            print("The probe only runs from inside the project folder (dist/ or .build/). Nothing was run.")
            return 2
        }
        let table: SequenceTable
        do {
            table = try SequenceTable(jsonData: Data(contentsOf: root.appendingPathComponent("Resources/\(app.sequencesResource).json")))
        } catch {
            print("The sequence file could not be loaded: \(error)")
            return 2
        }
        // The groups' safety rules read the bundled copy (`ExcelAX.commandNames`): it must be this file.
        let resource = try? Data(contentsOf: root.appendingPathComponent("Resources/\(app.sequencesResource).json"))
        if resource == nil || (Bundle.main.url(forResource: app.sequencesResource, withExtension: "json").flatMap { try? Data(contentsOf: $0) }) != resource {
            print("This app was built from a different Resources/\(app.sequencesResource).json, or carries none (run it from dist/AltPath.app after ./build.sh). Nothing was run.")
            return 2
        }
        let folder = root.appendingPathComponent("dist/narrow-probe/\(app.rawValue)")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        guard SelfTest.waitUntilMacIsLeftAlone() else {
            print("The Mac stayed in use. Nothing was run.")
            return 2
        }
        let appInFront = NSWorkspace.shared.frontmostApplication
        // From here on, any key press, click or scroll of the user's ends the probe at once,
        // and the app is never brought to the front again.
        quietSince = Date()
        // Launched here only if it is not running; then it is also quit at the end, if nothing else is open.
        var launchedHere = false
        if NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleID).first == nil {
            if userTouched() { print("Stopped: \(inUse). Nothing was run."); return 2 }
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleID) else {
                print("\(app.name) is not installed. Nothing was run.")
                return 2
            }
            let started = DispatchSemaphore(value: 0)
            NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { _, _ in started.signal() }
            launchedHere = true
            let deadline = Date().addingTimeInterval(60)
            while Date() < deadline,
                  (try? SelfTest.workbookNames(app).get()) == nil
                    || NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleID).isEmpty {
                RunLoop.current.run(until: Date().addingTimeInterval(1))
            }
        }
        guard let running = NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleID).first else {
            print("\(app.name) did not start. Nothing was run.")
            return 2
        }
        let pid = running.processIdentifier
        // A full-screen window would take the scratch file into its own space, where sizes mean nothing.
        if ExcelAX.windows(pid).contains(where: { ExcelAX.attribute($0, "AXFullScreen") as? Bool == true }) {
            print("Put \(app.name) in a normal window first (it has a full-screen window). Nothing was run.")
            return 2
        }
        guard case .success(let before) = SelfTest.workbookNames(app) else {
            print("\(app.name) did not answer \"which files are open?\". Nothing was run.")
            return 2
        }
        print("Open \(app.fileKind)s before: \(before)")
        var session = Session(excelPID: pid, app: app)
        session.dialogTables = table.dialogs
        session.userIsBack = { NarrowProbe.userTouched() }
        // Creating the scratch file activates the app: only while nobody is at the Mac.
        if userTouched() { print("Stopped: \(inUse). Nothing was run."); return 2 }
        guard session.createScratchWorkbook(existing: before) else { return 2 }
        print("Scratch \(app.fileKind): \(session.workbook)")
        let expected = NarrowProbe.names(before) + [session.workbook]

        var results = ["# Narrow-window probe: \(app.name)", "",
                       "Written by `AltPath --probe-narrow --app \(app.rawValue)` on \(Date().formatted(date: .abbreviated, time: .shortened)).", "",
                       "| Width | Keys | Result | Detail |", "|-------|------|--------|--------|"]
        var stop: String?
        let window = scratchWindow(pid, title: session.workbook)
        let original = window.map { (position: point(ExcelAX.attribute($0, "AXPosition")), size: size(ExcelAX.attribute($0, "AXSize"))) }
        if window == nil { stop = "the scratch \(app.fileKind)'s window was not found in front" }
        if let window, ExcelAX.attribute(window, "AXFullScreen") as? Bool == true {
            stop = "put \(app.name) in a normal window first (the scratch \(app.fileKind) opened full screen)"
        }

        widthLoop: for width in widths where stop == nil {
            if userTouched() { stop = inUse; break }
            guard let window = scratchWindow(pid, title: session.workbook) else { stop = "the scratch window is no longer in front"; break }
            guard let names = try? SelfTest.workbookNames(app).get(),
                  Set(NarrowProbe.names(names)) == Set(expected) else {
                stop = "the list of open \(app.fileKind)s changed unexpectedly"
                break
            }
            resize(window, width: width)
            Thread.sleep(forTimeInterval: 1)
            let actual = size(ExcelAX.attribute(window, "AXSize"))
            var dump = ["\(app.name) window asked for \(Int(width)) x \(Int(height)), got \(Int(actual.width)) x \(Int(actual.height))", ""]
            for tab in tabs(app) {
                if userTouched() { stop = inUse; break }
                guard scratchWindow(pid, title: session.workbook) != nil else { stop = "the scratch window lost the front"; break }
                dump += dumpTab(pid, tab: tab, app: app, openGroups: tab == "Home")
                if userTouched() { stop = inUse; break }
                dump += badgeLines(pid, tab: tab, app: app, table: table, openGroups: tab == "Home")
            }
            try? dump.joined(separator: "\n").write(to: folder.appendingPathComponent("width-\(Int(width)).txt"), atomically: true, encoding: .utf8)
            print("Wrote width-\(Int(width)).txt")
            if stop != nil || userTouched() { stop = stop ?? inUse; break }

            for keys in entries(app) {
                guard let sequence = table.sequences.first(where: { $0.keys.joined(separator: " ") == keys }) else { continue }
                // The check activates the app itself: only while nobody has touched the Mac and
                // the scratch file is still the window in front.
                if userTouched() { stop = inUse; break widthLoop }
                guard scratchWindow(pid, title: session.workbook) != nil else { stop = "the scratch window lost the front"; break widthLoop }
                let row = session.test(sequence)
                if userTouched() {
                    results.append("| \(Int(width)) | \(keys) | disturbed | the keyboard or mouse was used during the check |")
                    stop = inUse
                    break widthLoop
                }
                print("\(Int(width))  \(row.result.padding(toLength: 10, withPad: " ", startingAt: 0)) \(keys)  \(row.detail)")
                results.append("| \(Int(width)) | \(keys) | \(row.result) | \(row.detail.replacingOccurrences(of: "|", with: "/").replacingOccurrences(of: "\n", with: " ")) |")
                if session.aborted { stop = session.stopReason; break widthLoop }
            }
        }

        // Put the scratch window back (found by title: it may no longer be in front); nothing is activated.
        if let window = ExcelAX.windows(pid).first(where: { ExcelAX.string($0, "AXTitle") == session.workbook }), let original {
            ExcelAX.setPoint(window, "AXPosition", original.position)
            ExcelAX.setSize(window, original.size)
        }
        let closed = session.closeScratchWorkbook(mayActivate: !userTouched())
        let after = (try? SelfTest.workbookNames(app).get()) ?? "(\(app.name) did not answer)"
        print("Open \(app.fileKind)s after:  \(after)")
        let untouched = closed && after == before
        if launchedHere, untouched, NarrowProbe.names(after).isEmpty {
            _ = ActionRunner.runAppleScript(app.script(["quit"]))
        }
        if !userTouched(), let appInFront, appInFront.bundleIdentifier != app.bundleID { appInFront.activate() }
        if let stop { results += ["", "Stopped early: \(stop)."] }
        results += ["", untouched ? "The scratch \(app.fileKind) was closed without saving; the list of open \(app.fileKind)s is as before."
            : "ATTENTION: the list of open \(app.fileKind)s is not as before (\(after)); \(session.workbook) may still be open."]
        try? results.joined(separator: "\n").appending("\n").write(to: folder.appendingPathComponent("results.md"), atomically: true, encoding: .utf8)
        print("Wrote \(folder.path)/results.md")
        if let stop { print("Stopped early: \(stop).") }
        return untouched && stop == nil ? 0 : 1
    }

    private static var quietSince = Date.distantFuture
    /// Set once the user has been seen at the Mac; stays set.
    private static var touched = false
    private static let inUse = "the keyboard or mouse was used, so the probe stopped at once"

    /// True once any real key press, click or scroll has happened since the probe began.
    static func userTouched() -> Bool {
        if !touched, SelfTest.secondsSinceUserInput() < Date().timeIntervalSince(quietSince) { touched = true }
        return touched
    }

    /// The scratch file's window, only while it is the focused standard window of the app in front.
    private static func scratchWindow(_ pid: pid_t, title: String) -> AXUIElement? {
        guard ExcelAX.isFrontmost(pid), let window = ExcelAX.focusedWindow(pid),
              ExcelAX.string(window, "AXTitle") == title, ExcelAX.string(window, "AXSubrole") == "AXStandardWindow" else { return nil }
        return window
    }

    private static func resize(_ window: AXUIElement, width: CGFloat) {
        // Near the top left of the screen it is on, so the whole width fits.
        let screen = NSScreen.screens.first?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let top = (NSScreen.screens.first?.frame.maxY ?? screen.maxY) - screen.maxY
        ExcelAX.setPoint(window, "AXPosition", CGPoint(x: screen.minX + 10, y: top + 10))
        ExcelAX.setSize(window, CGSize(width: width, height: min(height, screen.height - 20)))
    }

    private static func point(_ value: Any?) -> CGPoint {
        var result = CGPoint.zero
        if let value, CFGetTypeID(value as CFTypeRef) == AXValueGetTypeID() { AXValueGetValue(value as! AXValue, .cgPoint, &result) }
        return result
    }

    private static func size(_ value: Any?) -> CGSize {
        var result = CGSize.zero
        if let value, CFGetTypeID(value as CFTypeRef) == AXValueGetTypeID() { AXValueGetValue(value as! AXValue, .cgSize, &result) }
        return result
    }

    private static func describe(_ element: AXUIElement) -> String {
        func text(_ name: String) -> String { ExcelAX.string(element, name) ?? "" }
        var frame = CGRect.zero
        if let value = ExcelAX.attribute(element, "AXFrame"), CFGetTypeID(value as CFTypeRef) == AXValueGetTypeID() {
            AXValueGetValue(value as! AXValue, .cgRect, &frame)
        }
        let value = ExcelAX.attribute(element, "AXValue").map { "\($0)".prefix(40) } ?? ""
        return "\(text("AXRole")) sub=\(text("AXSubrole")) title=\"\(text("AXTitle"))\" desc=\"\(text("AXDescription"))\" help=\"\(text("AXHelp"))\""
            + " value=\"\(value)\" frame=(\(Int(frame.minX)),\(Int(frame.minY)) \(Int(frame.width))x\(Int(frame.height)))"
            + " actions=\(ExcelAX.actionNames(element).joined(separator: ","))"
    }

    /// Every element under `root`, indented by depth, up to 7 levels and 1500 elements.
    private static func tree(_ root: AXUIElement, indent: String = "  ") -> [String] {
        var lines: [String] = [], count = 0
        func walk(_ element: AXUIElement, _ depth: Int) {
            guard count < 1500, !(count % 25 == 0 && userTouched()) else { return }
            count += 1
            lines.append(String(repeating: indent, count: depth) + describe(element))
            guard depth < 7, ExcelAX.string(element, "AXRole") != "AXLayoutArea" else { return }
            for child in ExcelAX.children(element) { walk(child, depth + 1) }
        }
        walk(root, 0)
        return lines
    }

    private static func dumpTab(_ pid: pid_t, tab: String, app: OfficeApp, openGroups: Bool) -> [String] {
        var lines = ["", "=== \(tab) ==="]
        guard let ribbon = try? ExcelAX.selectRibbonTab(pid, tab: tab, stillWanted: { !userTouched() }) else { return lines + ["(tab not found)"] }
        Thread.sleep(forTimeInterval: 0.7)
        lines.append("Ribbon: \(describe(ribbon)); collapsed: \(ExcelAX.ribbonIsCollapsed(ribbon))")
        for child in ExcelAX.children(ribbon) where ExcelAX.string(child, "AXRole") != "AXScrollArea" {
            lines.append("  ribbon child: \(describe(child))")
        }
        let areas = ExcelAX.children(ribbon).filter {
            ExcelAX.string($0, "AXRole") == "AXScrollArea" && (ExcelAX.string($0, "AXDescription") ?? "").hasPrefix(tab + " Tab")
        }
        if areas.isEmpty { lines.append("(no commands area for \(tab) in the ribbon)") }
        for area in areas { lines += tree(area) }

        // What the fallback would do here.
        let key = app.rawValue
        guard let commands = ExcelAX.commandNames(app: key, tab: tab) else { return lines + ["(the bundled sequence file could not be read: no group is opened)"] }
        let buttons = ExcelAX.groupButtons(ExcelAX.tabItems(areas))
        let squeezed = NarrowRibbon.looksSqueezed(buttons.map(\.button), app: key, tab: tab, commands: commands)
        let order = NarrowRibbon.candidates(buttons.map(\.button), wanted: RibbonControlName("\u{1}"), app: key, tab: tab, commands: commands)
        lines.append("Looks squeezed (a group-named button shows): \(squeezed); groups the fallback would open: "
            + order.map { buttons[$0].button.label }.joined(separator: ", "))
        guard openGroups else { return lines }
        for index in order {
            if userTouched() { lines.append("(stopped: \(inUse))"); break }
            let (element, button) = buttons[index]
            lines.append("--- opening collapsed group \"\(button.label)\" (actions \(ExcelAX.actionNames(element).joined(separator: ",")))")
            do {
                let group = try ExcelAX.openGroup(pid, button: element, name: button.label, gate: nil, until: ExcelAX.now + 1.5,
                                                  stillWanted: { !NarrowProbe.userTouched() })
                Thread.sleep(forTimeInterval: 0.3)
                lines.append("    shown as \(group.isWindow ? "a new window" : "an element"):")
                lines += tree(group.container, indent: "    ").map { "    " + $0 }
                lines.append("    closed again: \(ExcelAX.closeGroup(group))")
                Thread.sleep(forTimeInterval: 0.3)
            } catch {
                lines.append("    failed: \((error as? AXFailure)?.message ?? "\(error)")")
            }
        }
        return lines
    }

    private static func rect(_ element: AXUIElement) -> CGRect {
        var frame = CGRect.zero
        if let value = ExcelAX.attribute(element, "AXFrame"), CFGetTypeID(value as CFTypeRef) == AXValueGetTypeID() {
            AXValueGetValue(value as! AXValue, .cgRect, &frame)
        }
        return frame
    }

    private static func describe(_ badge: KeyTipBadge) -> String {
        "\(badge.key)\(badge.isOff ? " (off)" : "") at (\(Int(badge.anchor.x)),\(Int(badge.anchor.y)))"
    }

    /// The badges the live app would draw after the tab's keys, read the way it reads them
    /// (`ribbonSnapshot`, `KeyTipLayout`, `NarrowRibbon.groupBadges`), and, with `openGroups`,
    /// those inside each collapsed group opened the way its KeyTip opens it
    /// (`openGroupForBadges`), each checked against the frame of what opened.
    private static func badgeLines(_ pid: pid_t, tab: String, app: OfficeApp, table: SequenceTable, openGroups: Bool) -> [String] {
        var lines = ["", "--- badges AltPath would draw on \(tab)"]
        guard let prefix = table.tabKeys(tab) else { return lines + ["(no keys show this tab)"] }
        guard let snapshot = ExcelAX.ribbonSnapshot(pid, showing: tab, within: 1.5, stillWanted: { !userTouched() }) else {
            return lines + ["(the ribbon could not be read in time)"]
        }
        let key = app.rawValue
        let groups = ExcelAX.commandNames(app: key, tab: tab).map {
            NarrowRibbon.shownGroupKeys(snapshot.elements, app: key, tab: tab, prefix: prefix, table: table, commands: $0)
        } ?? []
        let items = table.hints(after: prefix)
        let placed = KeyTipLayout.place(items: items, after: prefix, table: table, elements: snapshot.elements, visible: snapshot.ribbon)
        let groupBadges = NarrowRibbon.groupBadges(groups, after: prefix, elements: snapshot.elements, tab: tab, visible: snapshot.ribbon)
        let ribbon = snapshot.ribbon.insetBy(dx: -2, dy: -2)
        lines.append("After \(prefix.joined(separator: " ")): \(placed.badges.count) control badges, \(groupBadges.count) group badges, "
            + "\(placed.panel.count) keys left for the panel; ribbon frame (\(Int(snapshot.ribbon.minX)),\(Int(snapshot.ribbon.minY)) "
            + "\(Int(snapshot.ribbon.width))x\(Int(snapshot.ribbon.height)))")
        for badge in placed.badges {
            lines.append("  badge \(describe(badge))" + (ribbon.contains(badge.anchor) ? "" : " OUTSIDE the ribbon"))
        }
        if !placed.panel.isEmpty { lines.append("  panel: " + placed.panel.map { "\($0.key) \($0.label)" }.joined(separator: "; ")) }
        for group in groups {
            let badge = groupBadges.first { $0.key == group.label }
            lines.append("  group \(group.label) \(group.name): " + (badge.map { "badge " + describe($0) } ?? "NOT placed"))
        }
        guard openGroups else { return lines }
        for group in groups {
            if userTouched() { lines.append("(stopped: \(inUse))"); break }
            guard let opened = ExcelAX.openGroupForBadges(pid, tab: tab, name: group.name, within: 1.5, stillWanted: { !NarrowProbe.userTouched() }) else {
                lines.append("  after \(group.label): the \(group.name) group could not be opened")
                continue
            }
            Thread.sleep(forTimeInterval: 0.2)
            let frame = rect(opened.group.container)
            let inner = KeyTipLayout.place(items: items, after: prefix, table: table, elements: opened.elements, visible: snapshot.window)
            lines.append("  after \(group.label) (\(group.name) open as \(opened.group.isWindow ? "a window" : "an element") at "
                + "(\(Int(frame.minX)),\(Int(frame.minY)) \(Int(frame.width))x\(Int(frame.height))), \(opened.elements.count) things read): "
                + "\(inner.badges.count) badges")
            for badge in inner.badges {
                let inside = frame.width > 0 && frame.insetBy(dx: -2, dy: -2).contains(badge.anchor)
                lines.append("    badge \(describe(badge))" + (inside ? " inside the group" : " OUTSIDE the group's frame"))
            }
            lines.append("    closed again: \(ExcelAX.closeGroup(opened.group))")
            Thread.sleep(forTimeInterval: 0.3)
        }
        return lines
    }
}
