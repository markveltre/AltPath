import AppKit
import ApplicationServices
import os
import WinKeysCore

extension AppStatus {
    fileprivate var title: String {
        switch self {
        case .active: "Active in Excel"
        case .paused: "Paused"
        case .waitingForPermission: "Waiting for permission"
        case .sequenceFileProblem: "Off: the sequence file has a problem"
        }
    }

    fileprivate var symbol: String {
        switch self {
        case .active: "keyboard.fill"
        case .paused: "pause.circle"
        case .waitingForPermission: "exclamationmark.triangle"
        case .sequenceFileProblem: "xmark.octagon"
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private static let excelBundleID = "com.microsoft.Excel"

    private let log = Logger(subsystem: "local.WinKeysForExcel", category: "app")
    private let tap = KeyboardTap()
    private var engine = AltModeEngine(table: .empty)
    private var userPaused = false
    private var status: AppStatus?
    private var excelPID: pid_t?
    private var idleTimer: Timer?
    private let hints = HintPanel()
    private let keyTips = KeyTipOverlay()
    /// Reading the ribbon waits on Excel, so it happens here, never on the main thread.
    private let hintQueue = DispatchQueue(label: "local.WinKeysForExcel.hints")
    /// Counts hint changes, so a ribbon reading that arrives late is dropped.
    private var hintGeneration = 0
    /// One action at a time, off the main thread: AppleScript and Accessibility calls wait on Excel.
    private let actionQueue = DispatchQueue(label: "local.WinKeysForExcel.actions")
    private var actionRunning = false

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let pauseItem = NSMenuItem(title: "Pause", action: #selector(togglePause), keyEquivalent: "")
    private let permissionItem = NSMenuItem(title: "Open keyboard permission settings…", action: #selector(openPermissionSettings), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let bundleID = Bundle.main.bundleIdentifier,
           NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).count > 1 {
            log.notice("Already running; this second copy is quitting")
            NSApp.terminate(nil)
            return
        }

        loadSequences()
        buildMenu()

        tap.onInput = { [unowned self] input, time in self.handle(input, at: time) }
        tap.onInterrupted = { [unowned self] in
            self.log.notice("The system switched the event tap off; switching it back on")
            self.report(self.engine.tapInterrupted(at: ProcessInfo.processInfo.systemUptime))
        }

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(refresh), name: NSWorkspace.didActivateApplicationNotification, object: nil)

        // Picks up the permission being granted or revoked without a relaunch.
        let poll = Timer(timeInterval: 2, target: self, selector: #selector(refresh), userInfo: nil, repeats: true)
        RunLoop.main.add(poll, forMode: .common)

        refresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
        tap.remove()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        refresh()
    }

    // MARK: - State

    @objc private func refresh() {
        let trusted = AXIsProcessTrusted()
        if trusted && !tap.isInstalled {
            if tap.install() {
                log.notice("Event tap installed")
            }
        } else if !trusted && tap.isInstalled {
            // Leaving a live tap behind after the permission is revoked can stall input.
            tap.remove()
            report(engine.tapInterrupted(at: ProcessInfo.processInfo.systemUptime))
            log.notice("Permission revoked; event tap removed")
        }

        let frontmost = NSWorkspace.shared.frontmostApplication
        excelPID = frontmost?.bundleIdentifier == Self.excelBundleID ? frontmost?.processIdentifier : nil
        report(engine.setExcelFrontmost(excelPID != nil))
        updateTapEnabled()
        pauseItem.title = userPaused ? "Resume" : "Pause"

        let newStatus = AppStatus(
            hasPermission: tap.isInstalled, hasSequences: !engine.table.sequences.isEmpty, paused: userPaused)
        if newStatus != status {
            status = newStatus
            log.notice("Status: \(newStatus.title, privacy: .public)")
            show(newStatus)
        }
    }

    @objc private func togglePause() {
        userPaused.toggle()
        report(engine.setPaused(userPaused))
        refresh()
    }

    @objc private func openPermissionSettings() {
        // Asking with the prompt option is what makes macOS list this app in the Accessibility pane.
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Keys

    private func handle(_ input: AltModeEngine.Input, at time: TimeInterval) -> Bool {
        let excelPID = excelPID
        let log = log
        let result = engine.handle(input, at: time) {
            // Runs only when a lone Option tap has just completed.
            guard let excelPID else { return false }
            let context = FocusProbe.armingContext(excelPID: excelPID)
            log.notice("""
                Option tap \(context.allowsAltMode ? "accepted" : "ignored", privacy: .public): \
                timedOut=\(context.timedOut) focusElsewhere=\(context.focusOwnedByAnotherApp) mouseDown=\(context.mouseButtonDown) \
                window=\(context.windowRole ?? "none", privacy: .public)/\(context.windowSubrole ?? "none", privacy: .public) \
                windowFocusedFlag=\(context.windowReportsFocused.map(String.init) ?? "unknown", privacy: .public) \
                element=\(context.focusedElementRole ?? "none", privacy: .public)
                """)
            return context.allowsAltMode
        }
        report(result.event)
        // Outside Excel or paused, the tap is only still on to finish swallowing a held key.
        if !engine.isIntercepting { updateTapEnabled() }
        return result.swallow
    }

    private func updateTapEnabled() {
        tap.setEnabled(engine.wantsEvents(at: ProcessInfo.processInfo.systemUptime))
    }

    /// Single place Alt-mode events leave the engine. This can run inside the key-event
    /// callback, so the hint panel and the action are only scheduled here, never done here.
    private func report(_ event: AltEvent?) {
        guard let event else { return }

        idleTimer?.invalidate()
        idleTimer = nil
        if let deadline = engine.idleDeadline {
            // Fire at the engine's own deadline (counted from the key event, not from now),
            // so the timer and the engine agree on when the 2 seconds are up.
            let delay = max(0, deadline - ProcessInfo.processInfo.systemUptime) + 0.01
            let timer = Timer(timeInterval: delay, target: self, selector: #selector(idleTimeout), userInfo: nil, repeats: false)
            RunLoop.main.add(timer, forMode: .common)
            idleTimer = timer
        }

        let table = engine.table, excelPID = excelPID, cooldown = engine.cooldown
        switch event {
        case .entered(let nextKeys):
            log.notice("Alt mode on; next: \(nextKeys.joined(separator: " "), privacy: .public)")
            DispatchQueue.main.async { self.showHints(after: [], table: table, excelPID: excelPID) }
        case .progressed(let typed, let nextKeys):
            log.notice("Alt \(typed.joined(separator: " "), privacy: .public); next: \(nextKeys.joined(separator: " "), privacy: .public)")
            DispatchQueue.main.async { self.showHints(after: typed, table: table, excelPID: excelPID) }
        case .cancelled(let reason):
            log.notice("Alt mode cancelled: \(String(describing: reason), privacy: .public)")
            DispatchQueue.main.async {
                self.hideKeyTips()
                // A wrong key is followed by the cooldown; say so for exactly that long.
                if reason == .invalidKey {
                    self.hints.flash("Not a sequence: cancelled", for: cooldown, excelPID: excelPID)
                } else {
                    self.hints.hide()
                }
            }
        case .fired(let sequence):
            DispatchQueue.main.async {
                self.hideKeyTips()
                self.hints.flash(sequence.firedMessage, for: 1.2, excelPID: excelPID)
                self.run(sequence)
            }
        }
    }

    /// The next keys: at once in the floating panel, then, as soon as the ribbon has been
    /// read, as badges on the ribbon controls they belong to, with the panel keeping only
    /// the keys that have no control on screen. If the ribbon cannot be read the panel stays.
    private func showHints(after typed: [String], table: SequenceTable, excelPID: pid_t?) {
        hideKeyTips()
        let items = table.hints(after: typed)
        hints.show(typed: typed, items: items, excelPID: excelPID)
        guard let excelPID, items.contains(where: { table.tipAnchor(for: typed + [$0.key]) != nil }) else { return }

        let generation = hintGeneration
        // Typing a tab's letter shows that tab, as on Windows, so its controls can be badged.
        let tab: String? = if typed.count == 1, case .tab(let name)? = table.tipAnchor(for: typed) { name } else { nil }
        hintQueue.async {
            let snapshot = ExcelAX.ribbonSnapshot(excelPID, showing: tab, within: 0.7)
            DispatchQueue.main.async {
                guard generation == self.hintGeneration, let snapshot else { return }
                let placed = KeyTipLayout.place(
                    items: items, after: typed, table: table, elements: snapshot.elements, visible: snapshot.ribbon)
                guard !placed.badges.isEmpty else { return }
                self.keyTips.show(placed.badges, over: snapshot.window)
                if placed.panel.isEmpty {
                    self.hints.hide()
                } else {
                    self.hints.show(typed: typed, items: placed.panel, excelPID: excelPID)
                }
            }
        }
    }

    private func hideKeyTips() {
        hintGeneration += 1
        keyTips.hide()
    }

    @objc private func idleTimeout() {
        report(engine.expireIfIdle(at: ProcessInfo.processInfo.systemUptime))
    }

    private func run(_ sequence: KeySequence) {
        let keys = sequence.keys.joined(separator: " ")
        guard sequence.enabled, let route = sequence.action.route else {
            log.notice("Matched Alt \(keys, privacy: .public) (\(sequence.name, privacy: .public)): disabled, nothing done")
            return
        }
        guard let excelPID else {
            log.notice("Alt \(keys, privacy: .public): Excel is no longer in front, nothing done")
            return
        }
        // Never queue a second action behind a slow one: it would run late, on whatever
        // is selected by then.
        guard !actionRunning else {
            log.notice("Alt \(keys, privacy: .public): the previous action is still running, nothing done")
            hints.flash("Excel is still busy: not run", for: 1.5, excelPID: excelPID)
            return
        }
        actionRunning = true
        let name = sequence.name
        actionQueue.async {
            let started = Date()
            let outcome = ActionRunner.perform(route, excelPID: excelPID)
            DispatchQueue.main.async {
                self.actionRunning = false
                let took = String(format: "%.2f", Date().timeIntervalSince(started))
                switch outcome {
                case .done:
                    self.log.notice("Alt \(keys, privacy: .public) (\(name, privacy: .public)) ran via \(route.summary, privacy: .public) in \(took, privacy: .public) s")
                case .failed(let why):
                    self.log.error("Alt \(keys, privacy: .public) (\(name, privacy: .public)) failed after \(took, privacy: .public) s: \(why, privacy: .public)")
                    self.hints.flash("Did not work: \(name)", for: 2, excelPID: self.excelPID)
                }
            }
        }
    }

    private func loadSequences() {
        do {
            guard let url = Bundle.main.url(forResource: "sequences", withExtension: "json") else {
                throw SequenceFileError.unreadable("sequences.json is missing from the app")
            }
            engine.table = try SequenceTable(jsonData: Data(contentsOf: url))
            log.notice("Loaded \(self.engine.table.sequences.count) sequences")
        } catch {
            log.error("Sequences not loaded: \(String(describing: error), privacy: .public)")
        }
    }

    // MARK: - Menu

    private func buildMenu() {
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusLine.isEnabled = false
        pauseItem.target = self
        permissionItem.target = self

        menu.addItem(statusLine)
        menu.addItem(.separator())
        menu.addItem(pauseItem)
        menu.addItem(permissionItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit WinKeys for Excel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    private func show(_ status: AppStatus) {
        statusLine.title = status.title
        permissionItem.isHidden = status != .waitingForPermission

        guard let button = statusItem.button else { return }
        let description = "WinKeys for Excel: \(status.title)"
        let image = NSImage(systemSymbolName: status.symbol, accessibilityDescription: description)
        image?.isTemplate = true
        button.image = image
        button.toolTip = description
    }
}
