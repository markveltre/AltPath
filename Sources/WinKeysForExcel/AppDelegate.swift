import AppKit
import ApplicationServices
import os
import ServiceManagement
import WinKeysCore

extension AppStatus {
    fileprivate var title: String {
        switch self {
        case .active: "Active in Excel, Word and PowerPoint"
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
    /// Each Office app's sequences, gated by its self-test results. An app with no
    /// sequences is left alone like any other app.
    private var tables: [OfficeApp: SequenceTable] = [:]
    /// The Office app in front whose sequences the engine holds.
    private var frontApp: OfficeApp?

    private let log = Logger(subsystem: "app.altitudekeys.Altitude", category: "app")
    private let tap = KeyboardTap()
    private var engine = AltModeEngine(table: .empty) {
        didSet {
            let held = engine.heldAction
            heldAction.withLock { $0 = held }
        }
    }
    /// The engine's `heldAction`, readable from the thread an action runs on: a running
    /// action asks before every press whether the keys are still being held back for it.
    private let heldAction = OSAllocatedUnfairLock<HeldAction?>(initialState: nil)
    private var userPaused = false
    /// The group whose letters were typed, until a reading has opened it (or could not).
    private var groupAwaitingOpen: CollapsedGroupKey?
    private var status: AppStatus?
    private var excelPID: pid_t?
    private var idleTimer: Timer?
    private let hints = HintPanel()
    private let keyTips = KeyTipOverlay()
    /// Everything that waits on Excel (reading the ribbon for the badges, running an
    /// action) happens here, one thing at a time, never on the main thread. One queue for
    /// both, so a ribbon reading can never switch tabs in the middle of an action.
    private let excelQueue = DispatchQueue(label: "app.altitudekeys.Altitude.excel")
    /// Counts hint changes. A ribbon reading asked for under an older count is no longer
    /// wanted: it must not switch a tab and its answer is dropped. Read off the main thread.
    private let hintTicket = RequestTicket()
    private var actionRunning = false
    /// The ribbon drop-down opened to show its items' badges. Only touched on `excelQueue`.
    private let dropDown = OpenDropDown()

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let pauseItem = NSMenuItem(title: "Pause", action: #selector(togglePause), keyEquivalent: "")
    private let permissionItem = NSMenuItem(title: "Open keyboard permission settings…", action: #selector(openPermissionSettings), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Start at Login", action: #selector(toggleStartAtLogin), keyEquivalent: "")
    private let soundMenu: NSMenu = {
        let menu = NSMenu()
        menu.autoenablesItems = false
        return menu
    }()
    private let keyListItem = NSMenuItem(title: "Show Key List Panel", action: #selector(toggleKeyList), keyEquivalent: "")
    /// The floating panel's list of next keys and its "done" notices. Off: only the ribbon
    /// badges show, and the panel appears only to say something went wrong.
    private var showKeyList: Bool {
        get { UserDefaults.standard.object(forKey: "showKeyList") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "showKeyList") }
    }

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
        if !AXIsProcessTrusted() {
            showWelcome()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        tap.remove()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        refresh()
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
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

        // `excelPID` is the pid of whichever Office app is in front and has sequences.
        let frontmost = NSWorkspace.shared.frontmostApplication
        let office = OfficeApp(bundleID: frontmost?.bundleIdentifier).flatMap { tables[$0] == nil ? nil : $0 }
        let pid = office == nil ? nil : frontmost?.processIdentifier
        if office != frontApp || pid != excelPID {
            // Going straight from one Office app to another ends Alt mode in the first.
            report(engine.setExcelFrontmost(false))
            if let office, let table = tables[office] { engine.table = table }
            frontApp = office
        }
        excelPID = pid
        report(engine.setExcelFrontmost(excelPID != nil))
        if excelPID == nil || userPaused {
            // Nothing of ours stays on screen over another app, not even a result message.
            hints.hide()
            hideKeyTips()
            closeDropDown()
        }
        updateTapEnabled()
        pauseItem.title = userPaused ? "Resume" : "Pause"

        let newStatus = AppStatus(
            hasPermission: tap.isInstalled, hasSequences: !tables.isEmpty, paused: userPaused)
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
        // Taken before the engine is asked anything: the closure below runs inside its handling.
        // Only dialogs with at least one letter that would run (switched on and passed by the
        // self-test) get Alt mode; in any other dialog an Option tap does nothing, as before.
        let dialogs = engine.table.dialogs.filter { $0.value.sequences.contains(where: \.runsAction) }
        let documentRoles = frontApp?.documentFocusRoles ?? []
        let markers = dialogs.compactMapValues(\.dialogMarker)
        let result = engine.handle(input, at: time, arm: {
            // Runs only when a lone Option tap has just completed.
            guard let excelPID else { return .refuse }
            let context = FocusProbe.armingContext(excelPID: excelPID, documentRoles: documentRoles, markers: markers)
            let decision = context.decision(listedDialogs: Set(dialogs.keys), needingMarker: Set(markers.keys))
            let verdict: String = switch decision {
            case .refuse: "ignored"
            case .document: "accepted"
            case .dialog(let title): "accepted in the \(title) dialog"
            }
            log.notice("""
                Option tap \(verdict, privacy: .public): \
                timedOut=\(context.timedOut) focusElsewhere=\(context.focusOwnedByAnotherApp) mouseDown=\(context.mouseButtonDown) \
                window=\(context.windowRole ?? "none", privacy: .public)/\(context.windowSubrole ?? "none", privacy: .public) \
                windowFocusedFlag=\(context.windowReportsFocused.map(String.init) ?? "unknown", privacy: .public) \
                element=\(context.focusedElementRole ?? "none", privacy: .public) \
                topLevel=\(context.topLevelRole ?? "none", privacy: .public)/\(context.topLevelSubrole ?? "none", privacy: .public)/\(context.topLevelTitle ?? "", privacy: .public) \
                sheetOnFocusedWindow=\(context.topLevelOnFocusedWindow) markerConfirmed=\(context.markerConfirmed)
                """)
            switch decision {
            case .refuse: return .refuse
            case .document: return .appTable
            case .dialog(let title): return dialogs[title].map { .dialog($0) } ?? .refuse
            }
        })
        // Esc never leads to a group opening: a group still waiting to be opened is given up
        // (the next reading finds it not held and tells the engine it is closed).
        if case .keyDown(KeyCode.escape, _, false, _) = input { groupAwaitingOpen = nil }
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
        if case .ignored = event {
            // A key with no KeyTip: nothing on screen changes, as on Windows. Just a beep.
            DispatchQueue.main.async { NSSound.beep() }
            return
        }
        // At once, not when the main queue gets to it: a ribbon reading under way for the
        // hints just replaced must stop before its next question to Excel.
        hintTicket.advance()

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

        // A dialog's letters while an Alt session is being typed in that dialog, else the app's.
        let table = engine.activeTable, excelPID = excelPID
        // The collapsed groups' KeyTips found so far in this session, and the group open now.
        let groups = engine.collapsedGroups, openGroup = engine.openGroup
        switch event {
        case .entered(let nextKeys):
            log.notice("Alt mode on; next: \(nextKeys.joined(separator: " "), privacy: .public)")
            DispatchQueue.main.async {
                SoundStyle.current.play(.open)
                self.showHints(after: [], table: table, excelPID: excelPID, groups: [], openGroup: nil)
            }
        case .progressed(let typed, let nextKeys):
            log.notice("Alt \(typed.joined(separator: " "), privacy: .public); next: \(nextKeys.joined(separator: " "), privacy: .public)")
            DispatchQueue.main.async {
                SoundStyle.current.play(.key)
                self.showHints(after: typed, table: table, excelPID: excelPID, groups: groups, openGroup: openGroup)
            }
        case .groupOpened(let group, let nextKeys):
            groupAwaitingOpen = group
            log.notice("Alt \(group.path.joined(separator: " "), privacy: .public): open the collapsed \(group.name, privacy: .public) group; next: \(nextKeys.joined(separator: " "), privacy: .public)")
            DispatchQueue.main.async {
                SoundStyle.current.play(.key)
                self.showHints(after: group.prefix, table: table, excelPID: excelPID, groups: groups, openGroup: group, opening: true)
            }
        case .cancelled(let reason):
            groupAwaitingOpen = nil
            log.notice("Alt mode cancelled: \(String(describing: reason), privacy: .public)")
            DispatchQueue.main.async {
                self.hideKeyTips()
                self.hints.hide()
                self.closeDropDown()
            }
        case .ignored:
            break
        case .fired(let sequence):
            groupAwaitingOpen = nil
            let held = engine.heldAction
            DispatchQueue.main.async {
                SoundStyle.current.play(.done)
                self.hideKeyTips()
                self.closeDropDown(keepingFor: sequence)
                if self.showKeyList {
                    self.hints.flash(sequence.firedMessage, for: 1.2, excelPID: excelPID)
                } else {
                    self.hints.hide()
                }
                self.run(sequence, held: held)
            }
        }
    }

    /// The next keys: at once in the floating panel, then, as soon as the ribbon has been
    /// read, as badges on the ribbon controls they belong to, with the panel keeping only
    /// the keys that have no control on screen. If the ribbon cannot be read the panel stays.
    /// In a narrow window, the collapsed groups' buttons on the tab get their own KeyTips
    /// (`groups`, found by the reading at the tab's level and handed to the engine); while a
    /// group opened by its KeyTip is open (`openGroup`), only the controls inside it get badges.
    /// Only the reading for the KeyTip just typed (`opening`) opens the group; a group found
    /// closed later is reported to the engine and never reopened.
    private func showHints(
        after typed: [String], table: SequenceTable, excelPID: pid_t?, groups: [CollapsedGroupKey], openGroup: CollapsedGroupKey?,
        opening: Bool = false
    ) {
        hideKeyTips()
        // A group whose letters were typed and that no reading has opened yet (the keys replayed
        // after it superseded the reading that was to open it): the next reading opens it.
        let opening = opening || (openGroup != nil && openGroup == groupAwaitingOpen)
        let items = table.hints(after: typed)
        let groupItems = openGroup == nil ? NarrowRibbon.groupHints(groups, after: typed) : []
        if showKeyList {
            hints.show(typed: (table.dialogTitle.map { [$0 + ":"] } ?? []) + typed, items: items + groupItems, excelPID: excelPID)
        } else {
            hints.hide()
        }
        if let dialogTitle = table.dialogTitle {
            showDialogBadges(dialogTitle, after: typed, items: items, table: table, excelPID: excelPID)
            return
        }
        // After a tab's letter Excel shows that tab, as on Windows, whether or not any of
        // its next keys has a badge; deeper keys are only matched against that same tab.
        let tab = table.tab(after: typed)
        // Keys that end on a drop-down open it, as on Windows, and its items get the badges.
        let wanted = table.dropDown(after: typed)
        let sub = table.subMenu(after: typed)
        let parentID = wanted.map { "\($0.tab)|\($0.control)" } ?? sub.map { "\($0.tab)|\($0.control)" }
        // At the tab's own level with no group open, the reading looks for collapsed groups.
        // So does the reading just past the group lead ("H Z"): typing Z supersedes the tab
        // level's reading, and a group letter typed meanwhile waits for this one.
        let tabPrefix = table.tabPrefix(of: typed)
        let findsGroups = openGroup == nil && tab != nil && tabPrefix.map { prefix in
            typed == prefix || (NarrowRibbon.groupLead(after: prefix, table: table).map { typed == prefix + [$0] } ?? false)
        } ?? false
        let dropDown = dropDown
        guard let excelPID, tab != nil || items.contains(where: { !table.tipTargets(after: typed, key: $0.key).isEmpty }) else {
            closeDropDown()
            if opening, let openGroup { groupNotOpened(openGroup) }
            return
        }

        // Every later hint change, a fired sequence, Pause and Excel leaving the front all
        // advance the ticket, so "still wanted" covers each of them without asking Excel.
        let ticket = hintTicket, number = hintTicket.advance()
        excelQueue.async {
            let stillWanted = { ticket.isCurrent(number) }
            // A collapsed group handed to an action that never took it.
            ExcelAX.closeParkedGroup()
            // New letters: a drop-down or box still in use from the last action is let go.
            if typed.isEmpty { ExcelAX.releaseInUse() }
            // A group opened by its KeyTip closes once it is no longer the open one (Esc, another group).
            if let open = dropDown.keyTipGroup, open.name != openGroup?.name || dropDown.keyTipGroupTab != tab {
                ExcelAX.closeGroup(open)
                dropDown.keyTipGroup = nil
            }
            // A drop-down left open from an earlier level is closed, unless it is the one wanted now.
            // Kept only for the same drop-down, and only if no sub-menu of it is open when its
            // own lines are wanted again (after Esc from a sub-menu).
            if let open = dropDown.menu, dropDown.control != parentID || (wanted != nil && dropDown.submenuOpen) {
                ExcelAX.closeMenu(open)
                dropDown.menu = nil
                dropDown.submenuOpen = false
                // The group it sat in stays open when it is the group opened by its KeyTip.
                if let group = dropDown.group {
                    if group.name == openGroup?.name, dropDown.keyTipGroup == nil, let tab {
                        dropDown.keyTipGroup = group
                        dropDown.keyTipGroupTab = tab
                    } else {
                        ExcelAX.closeGroup(group)
                    }
                }
                dropDown.group = nil
            }
            guard let snapshot = ExcelAX.ribbonSnapshot(excelPID, showing: tab, within: HintTiming.ribbonReadAllowance, stillWanted: stillWanted)
            else {
                // The ribbon could not be read, so the group its letters asked for was not opened.
                // Not "read, no groups": at the tab's level nothing is recorded (Z stays a key, and
                // the reading just past it tries again); just past Z, a held letter beeps.
                DispatchQueue.main.async {
                    guard stillWanted() else { return }
                    if opening, let openGroup { self.groupNotOpened(openGroup) }
                    if findsGroups, let tabPrefix, typed != tabPrefix {
                        for event in self.engine.groupReadingFailed(at: tabPrefix) { self.report(event) }
                    }
                }
                return
            }
            var elements = snapshot.elements, visible = snapshot.ribbon
            // The same drop-down again, inside a collapsed group already open: the search below
            // takes that group over instead of opening (and so toggling) its button again.
            // Parked only by a reading still wanted: a superseded one leaves it for the next reading or Esc to close.
            if let wanted, stillWanted(), let group = dropDown.group, dropDown.control == "\(wanted.tab)|\(wanted.control)" {
                ExcelAX.parkGroup(group, for: dropDown.control)
                dropDown.group = nil
            }
            var groupFailed = false, groupGone = false
            // A key replayed after a held group letter (Alt H Z A B typed straight through) asks for
            // a drop-down before any reading opened the group: it is opened first, as the reading
            // it superseded would have, so the step below goes as when typed slowly.
            if let openGroup, let tab, wanted != nil, stillWanted(),
               NarrowRibbon.opensBeforeDropDown(openGroup: openGroup, opening: opening, held: dropDown.keyTipGroup != nil) {
                if let opened = ExcelAX.openGroupForBadges(
                    excelPID, tab: tab, name: openGroup.name, within: HintTiming.groupOpenAllowance, stillWanted: stillWanted) {
                    dropDown.keyTipGroup = opened.group
                    dropDown.keyTipGroupTab = tab
                    DispatchQueue.main.async {
                        if self.groupAwaitingOpen == openGroup { self.groupAwaitingOpen = nil }
                    }
                } else {
                    groupFailed = true
                }
            }
            // A drop-down in the group opened by its KeyTip: the search takes that group over,
            // and closes it if the drop-down is not in it (then the session hears it closed).
            var handedOver: ExcelAX.OpenedGroup?
            if let wanted, stillWanted(), let group = dropDown.keyTipGroup {
                ExcelAX.parkGroup(group, for: "\(wanted.tab)|\(wanted.control)")
                dropDown.keyTipGroup = nil
                handedOver = group
            }
            if let wanted, stillWanted(), let opened = ExcelAX.openDropDown(
                excelPID, tab: wanted.tab, control: wanted.control, role: wanted.role, stillWanted: stillWanted) {
                dropDown.menu = opened.menu
                dropDown.group = opened.group
                dropDown.control = "\(wanted.tab)|\(wanted.control)"
                elements += opened.items
                visible = snapshot.window
            } else if let sub, stillWanted(), let open = dropDown.menu, dropDown.control == parentID,
                      let choices = ExcelAX.openSubmenu(open, item: sub.item, tab: sub.tab) {
                dropDown.submenuOpen = true
                elements += choices
                visible = snapshot.window
            } else if let openGroup, let tab, wanted == nil, sub == nil, stillWanted() {
                // A group opened by its KeyTip: its controls get the badges, with their normal letters.
                let held = dropDown.keyTipGroup
                switch NarrowRibbon.groupStep(
                    openGroup: openGroup, opening: opening, held: held != nil, heldShowing: held.map(ExcelAX.groupIsShown) ?? false) {
                case .none:
                    break
                case .reuse:
                    if let held {
                        elements = ExcelAX.groupElements(held, tab: tab, within: HintTiming.ribbonReadAllowance)
                        visible = snapshot.window
                    }
                case .gone:
                    // Closed by Office or for a command that was not in it: forgotten, never reopened.
                    dropDown.keyTipGroup = nil
                    groupGone = true
                case .open:
                    if let held { ExcelAX.closeGroup(held) }
                    dropDown.keyTipGroup = nil
                    if let opened = ExcelAX.openGroupForBadges(
                        excelPID, tab: tab, name: openGroup.name, within: HintTiming.groupOpenAllowance, stillWanted: stillWanted) {
                        // Kept even by a reading no longer wanted: whatever superseded it is queued
                        // behind it and decides. A command fired meanwhile (Alt H Z A A C typed
                        // fast, once the group was known, or replayed after a held Z A) is handed
                        // the group when it is on the same tab; the next reading reuses or closes
                        // it, and Esc, a click and the other endings close it.
                        dropDown.keyTipGroup = opened.group
                        dropDown.keyTipGroupTab = tab
                        DispatchQueue.main.async {
                            if self.groupAwaitingOpen == openGroup { self.groupAwaitingOpen = nil }
                        }
                        if stillWanted() {
                            elements = opened.elements
                            visible = snapshot.window
                        }
                    } else {
                        groupFailed = true
                    }
                }
            }
            if let handedOver, dropDown.group.map({ CFEqual($0.container, handedOver.container) }) != true { groupGone = true }
            // The tab's collapsed groups, with their KeyTips, from what was just read.
            var found: [CollapsedGroupKey]?
            if findsGroups, let tab, let tabPrefix {
                let app = ExcelAX.appKey(excelPID)
                // Without the sequence file nothing tells a group from a command: no group KeyTips.
                found = ExcelAX.commandNames(app: app, tab: tab).map {
                    NarrowRibbon.shownGroupKeys(snapshot.elements, app: app, tab: tab, prefix: tabPrefix, table: table, commands: $0)
                } ?? []
            }
            DispatchQueue.main.async {
                guard stillWanted() else { return }
                // The group the session counts open is closed: the session hears it, and this
                // level's badges are the tab's own, its group KeyTips included.
                var openGroup = openGroup
                if let gone = openGroup, groupGone {
                    self.log.notice("The collapsed \(gone.name, privacy: .public) group is closed; Alt mode no longer counts it open")
                    self.engine.groupDidClose(gone)
                    openGroup = nil
                }
                if let openGroup, groupFailed, self.groupNotOpened(openGroup) { return }
                var keys = groups
                if let found, let tabPrefix {
                    let result = self.engine.setCollapsedGroups(found, at: tabPrefix, now: ProcessInfo.processInfo.systemUptime)
                    if result.taken { keys = found }
                    // A group letter that waited for this reading: its group opens (a reading of
                    // its own follows) and the keys typed after it are replayed in order, or it
                    // beeps (once) and these badges stay.
                    for event in result.events { self.report(event) }
                    if case .groupOpened? = result.events.first { return }
                }
                let placed = KeyTipLayout.place(
                    items: items, after: typed, table: table, elements: elements, visible: visible)
                let groupBadges = openGroup == nil && tab != nil
                    ? NarrowRibbon.groupBadges(keys, after: typed, elements: snapshot.elements, tab: tab ?? "", visible: snapshot.ribbon) : []
                let badges = placed.badges + groupBadges
                let unplacedGroups = openGroup == nil
                    ? NarrowRibbon.groupHints(keys, after: typed).filter { item in !groupBadges.contains { $0.key == item.key } } : []
                guard !badges.isEmpty else {
                    if self.showKeyList, !unplacedGroups.isEmpty || keys != groups {
                        self.hints.show(typed: typed, items: items + unplacedGroups, excelPID: excelPID)
                    }
                    return
                }
                self.keyTips.show(badges, over: snapshot.window)
                let panel = placed.panel + unplacedGroups
                if panel.isEmpty || !self.showKeyList {
                    self.hints.hide()
                } else {
                    self.hints.show(typed: typed, items: panel, excelPID: excelPID)
                }
            }
        }
    }

    /// The group a KeyTip asked for was not opened, whatever the reason: the session must not
    /// count it open (Esc would do nothing). A beep, and the tab's badges again, its group
    /// KeyTips included. False when the session has moved on from that group.
    @discardableResult
    private func groupNotOpened(_ group: CollapsedGroupKey) -> Bool {
        if groupAwaitingOpen == group { groupAwaitingOpen = nil }
        log.notice("The collapsed \(group.name, privacy: .public) group could not be opened for its badges")
        guard let event = engine.groupDidNotOpen(group) else { return false }
        NSSound.beep()
        report(event)
        return true
    }

    /// The badges for letters typed inside an open dialog: on the dialog's own controls,
    /// read with their frames through Accessibility in the same allowance and with the same
    /// "still wanted" rule as the ribbon reading. Nothing in the dialog is pressed.
    private func showDialogBadges(_ title: String, after typed: [String], items: [HintItem], table: SequenceTable, excelPID: pid_t?) {
        // Read even with no badge to place when the dialog has a marker: a dialog of the same
        // title without it (Paste Special for a picture) must not keep the session.
        guard let excelPID, table.dialogMarker != nil || items.contains(where: { !table.tipTargets(after: typed, key: $0.key).isEmpty }) else { return }
        let ticket = hintTicket, number = hintTicket.advance()
        let marker = table.dialogMarker
        excelQueue.async {
            let stillWanted = { ticket.isCurrent(number) }
            let snapshot: ExcelAX.RibbonSnapshot
            /// Ends this session, unless a newer reading (a later key, a new session) has
            /// taken over: a stale result must never end the session that follows it.
            func endSession(_ why: String) {
                DispatchQueue.main.async {
                    guard ticket.isCurrent(number), self.engine.activeTable.dialogTitle == title else { return }
                    self.log.notice("Alt mode in \(title, privacy: .public) ended: \(why, privacy: .public)")
                    self.report(self.engine.endDialogSession())
                }
            }
            switch ExcelAX.dialogSnapshot(excelPID, title: title, marker: marker, within: HintTiming.ribbonReadAllowance, stillWanted: stillWanted) {
            case .read(let read): snapshot = read
            case .unreadable:
                // Could not be read in time: no session stays open on letters nobody can see.
                endSession("the dialog could not be read in time")
                return
            case .wrongDialog:
                // Not the dialog these letters are for: end the session, nothing on screen.
                endSession("the dialog in front is not the one its letters are for")
                return
            }
            DispatchQueue.main.async {
                guard stillWanted() else { return }
                let placed = KeyTipLayout.place(items: items, after: typed, table: table, elements: snapshot.elements, visible: snapshot.window)
                guard !placed.badges.isEmpty else { return }
                self.keyTips.show(placed.badges, over: snapshot.window)
                if placed.panel.isEmpty || !self.showKeyList {
                    self.hints.hide()
                } else {
                    self.hints.show(typed: [title + ":"] + typed, items: placed.panel, excelPID: excelPID)
                }
            }
        }
    }

    /// Closes the drop-down opened for its items' badges. A fired drop-down item or
    /// "open the drop-down" of that same control uses it as it is.
    private func closeDropDown(keepingFor sequence: KeySequence? = nil) {
        var keep = false
        if case .ribbon(let tab, let control, _, let use)? = sequence?.action.route, sequence?.runsAction == true {
            switch use {
            case .chooseItem, .openMenu: keep = true
            default: break
            }
            let id = "\(tab)|\(control)"
            excelQueue.async { [dropDown, keep] in
                if keep, dropDown.control == id {
                    // The action takes the drop-down over, with the collapsed group it sits in.
                    if let group = dropDown.group { ExcelAX.parkGroup(group, for: id) }
                    if let other = dropDown.keyTipGroup { ExcelAX.closeGroup(other) }
                    dropDown.menu = nil
                    dropDown.group = nil
                    dropDown.keyTipGroup = nil
                    dropDown.submenuOpen = false
                    ExcelAX.releaseInUse()
                    return
                }
                // A group opened by its KeyTip goes to an action on the same tab: used if the
                // control is in it (and closed after a press, as on Windows), closed otherwise.
                let keyTipGroup = dropDown.keyTipGroupTab == tab ? dropDown.keyTipGroup : nil
                if keyTipGroup != nil { dropDown.keyTipGroup = nil }
                dropDown.closeAll()
                if let keyTipGroup { ExcelAX.parkGroup(keyTipGroup, for: id) }
            }
            return
        }
        excelQueue.async { [dropDown] in
            dropDown.closeAll()
        }
    }

    /// Also cancels any ribbon reading still waiting or under way.
    private func hideKeyTips() {
        hintTicket.advance()
        keyTips.hide()
    }

    @objc private func idleTimeout() {
        report(engine.expireIfIdle(at: ProcessInfo.processInfo.systemUptime))
    }

    /// The engine swallows key presses from the moment an enabled sequence fires until
    /// `engine.actionFinished` is called for that firing; every way out of here calls it.
    private func run(_ sequence: KeySequence, held: HeldAction?) {
        let keys = sequence.keys.joined(separator: " ")
        func finish() {
            if let held { engine.actionFinished(held.token) }
        }
        let decision = FireDecision.decide(
            runsAction: sequence.runsAction && held != nil, excelInFront: excelPID != nil, actionRunning: actionRunning)
        guard decision == .run, let route = sequence.action.route, let excelPID, let held else {
            finish()
            // Nothing will run: a collapsed group handed over for this action is closed now.
            excelQueue.async { ExcelAX.closeParkedGroup() }
            switch decision {
            case .excelNotInFront:
                log.notice("Alt \(keys, privacy: .public): Excel is no longer in front, nothing done")
            case .excelBusy:
                log.notice("Alt \(keys, privacy: .public): the previous action is still running, nothing done")
                hints.flash("\(frontApp?.name ?? "The app") is still busy: not run", for: 1.5, excelPID: excelPID)
            case .nothingToRun, .run:
                log.notice("Matched Alt \(keys, privacy: .public) (\(sequence.name, privacy: .public)): disabled, nothing done")
            }
            return
        }
        actionRunning = true
        let name = sequence.name, heldAction = heldAction
        let holdLimit = engine.actionHoldLimit, cleanupLimit = engine.actionCleanupLimit
        excelQueue.async {
            let started = Date()
            let gate = ActionGate(
                deadline: ActionTiming.pressDeadline(firedAt: held.firedAt, holdLimit: holdLimit),
                cleanupDeadline: ActionTiming.cleanupDeadline(firedAt: held.firedAt, cleanupLimit: cleanupLimit),
                stillWanted: {
                    ActionTiming.mayPress(held, held: heldAction.withLock { $0 }, now: ProcessInfo.processInfo.systemUptime, holdLimit: holdLimit)
                },
                cleanupBegins: {
                    DispatchQueue.main.async { _ = self.engine.prolongActionHold(held.token) }
                })
            let outcome = ActionRunner.perform(route, excelPID: excelPID, gate: gate)
            // A drop-down or box left open in a collapsed group or ribbon: watched until the user is done.
            if ExcelAX.hasGroupInUse { ExcelAX.watchInUse(on: self.excelQueue) }
            DispatchQueue.main.async {
                self.actionRunning = false
                self.engine.actionFinished(held.token)
                let took = String(format: "%.2f", Date().timeIntervalSince(started))
                let trouble: ActionTrouble
                switch outcome {
                case .done:
                    self.log.notice("Alt \(keys, privacy: .public) (\(name, privacy: .public)) ran via \(route.summary, privacy: .public) in \(took, privacy: .public) s")
                    return
                case .notRun(let why):
                    self.log.error("Alt \(keys, privacy: .public) (\(name, privacy: .public)) was not run (\(took, privacy: .public) s): \(why, privacy: .public)")
                    trouble = .notRun
                case .failed(let why):
                    self.log.error("Alt \(keys, privacy: .public) (\(name, privacy: .public)) failed after \(took, privacy: .public) s: \(why, privacy: .public)")
                    trouble = .failed
                case .unsure(let why):
                    self.log.error("Alt \(keys, privacy: .public) (\(name, privacy: .public)) may have left something open after \(took, privacy: .public) s: \(why, privacy: .public)")
                    trouble = .unsure
                }
                if let text = ActionNotice.text(
                    for: trouble, name: name, paused: self.userPaused, inAltMode: self.engine.isInAltMode,
                    sameExcelStillInFront: self.excelPID == excelPID) {
                    self.hints.flash(text, for: ActionNotice.duration(for: trouble), excelPID: excelPID)
                }
            }
        }
    }

    private func loadSequences() {
        for app in OfficeApp.allCases {
            do {
                guard let url = Bundle.main.url(forResource: app.sequencesResource, withExtension: "json") else {
                    log.notice("No sequences for \(app.name, privacy: .public) in the app")
                    continue
                }
                // Only what the self-test passed, exactly as written now, is switched on.
                let results = Bundle.main.url(forResource: app.resultsResource, withExtension: "json")
                    .flatMap { try? Data(contentsOf: $0) }
                    .flatMap { try? JSONDecoder().decode(SelfTestResults.self, from: $0) }
                let table = try SequenceTable(jsonData: Data(contentsOf: url))
                    .gated(by: results, runnerFor: ActionRunner.version(for:), check: app.checkSignature)
                tables[app] = table
                let on = table.sequences.count(where: \.enabled)
                let untested = table.sequences.count { $0.reason == SequenceTable.untestedReason }
                log.notice("\(app.name, privacy: .public): loaded \(table.sequences.count) sequences: \(on) on, \(untested) off for want of a matching self-test pass")
            } catch {
                log.error("\(app.name, privacy: .public) sequences not loaded: \(String(describing: error), privacy: .public)")
            }
        }
    }

    // MARK: - Welcome, help, start at login

    /// Shown at launch while the keyboard permission is missing: the first run on a new
    /// Mac, or after the permission was taken away.
    private func showWelcome() {
        let alert = NSAlert()
        alert.messageText = "Welcome to AltPath"
        alert.informativeText = """
            AltPath gives Excel, Word and PowerPoint the Windows Alt keys: tap Option and letters appear on \
            the ribbon, just like Alt on a Windows PC.

            It needs one permission first. Click Open Settings, then switch on AltPath under \
            Privacy & Security > Accessibility. AltPath starts working by itself as soon as you do.

            The first time you use a key sequence, macOS also asks whether AltPath may control \
            Excel. Click OK.
            """
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Later")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            openPermissionSettings()
        }
    }

    /// "Share AltPath…": packs the running app into a disk image and opens the share menu.
    @objc private func shareApp() {
        ShareApp.shared.share(from: statusItem.button)
    }

    @objc private func showHowTo() {
        let alert = NSAlert()
        alert.messageText = "How to use AltPath"
        alert.informativeText = """
            In Excel, Word or PowerPoint, tap Option (press and let go) the way you would tap Alt on Windows. Letters \
            appear on the ribbon tabs; type them to go where they point, for example H then V then V \
            to paste values.

            Esc goes back one level. Tapping Option again closes the letters.

            A dialog can have letters of its own once they have passed AltPath's self-test (Excel's \
            Paste Special: V for Values, E for Transpose...). Where a dialog has them, tap Option in it, \
            type a letter, then press Return. In any other dialog, tapping Option does nothing.

            AltPath does nothing in other apps. The menu bar icon pauses it and shows whether it is on.
            """
        alert.addButton(withTitle: "OK")
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    /// Fills the Sound Effects menu: the styles (a tick on the one in use), the volume
    /// slider, and whether every letter makes a sound.
    private func refreshSoundMenu() {
        soundMenu.removeAllItems()
        for style in SoundStyle.allCases {
            let item = NSMenuItem(title: style.title, action: #selector(chooseSound(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = style.rawValue
            item.state = style == SoundStyle.current ? .on : .off
            soundMenu.addItem(item)
            if style == .off { soundMenu.addItem(.separator()) }
        }
        soundMenu.addItem(.separator())

        let label = NSTextField(labelWithString: "Volume")
        label.font = .menuFont(ofSize: 0)
        label.textColor = .secondaryLabelColor
        let quiet = NSImageView(image: NSImage(systemSymbolName: "speaker.fill", accessibilityDescription: "Quiet")!)
        let loud = NSImageView(image: NSImage(systemSymbolName: "speaker.wave.3.fill", accessibilityDescription: "Loud")!)
        for icon in [quiet, loud] { icon.contentTintColor = .secondaryLabelColor }
        let slider = NSSlider(value: Double(SoundStyle.volume), minValue: 0, maxValue: 1, target: self, action: #selector(volumeChanged(_:)))
        // Fires when the knob is let go, so the preview plays once at the new volume.
        slider.isContinuous = false
        slider.isEnabled = SoundStyle.current != .off
        slider.setAccessibilityLabel("Sound effects volume")
        let row = NSStackView(views: [quiet, slider, loud])
        row.spacing = 6
        let stack = NSStackView(views: [label, row])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 4
        stack.edgeInsets = NSEdgeInsets(top: 4, left: 20, bottom: 6, right: 16)
        stack.frame = NSRect(x: 0, y: 0, width: 230, height: 52)
        slider.widthAnchor.constraint(equalToConstant: 150).isActive = true
        let volumeItem = NSMenuItem()
        volumeItem.view = stack
        soundMenu.addItem(volumeItem)

        let letters = NSMenuItem(title: "Sound on Every Letter", action: #selector(toggleLetterSounds), keyEquivalent: "")
        letters.target = self
        letters.state = SoundStyle.onEveryLetter ? .on : .off
        letters.isEnabled = SoundStyle.current != .off
        soundMenu.addItem(letters)
    }

    private func previewSound() {
        let style = SoundStyle.current
        style.play(.key, ignoringSettings: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { style.play(.done) }
    }

    /// Switches style and plays it once, so the choice can be heard.
    @objc private func chooseSound(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let style = SoundStyle(rawValue: raw) else { return }
        SoundStyle.current = style
        refreshSoundMenu()
        previewSound()
    }

    @objc private func volumeChanged(_ sender: NSSlider) {
        SoundStyle.volume = sender.floatValue
        previewSound()
    }

    @objc private func toggleLetterSounds() {
        SoundStyle.onEveryLetter.toggle()
        refreshSoundMenu()
    }

    @objc private func toggleKeyList() {
        showKeyList.toggle()
        keyListItem.state = showKeyList ? .on : .off
        if !showKeyList { hints.hide() }
    }

    @objc private func toggleStartAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            log.error("Start at login change failed: \(String(describing: error), privacy: .public)")
            let alert = NSAlert()
            alert.messageText = "Could not change Start at Login"
            alert.informativeText = "Move AltPath to the Applications folder and try again. (\(error.localizedDescription))"
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
        loginItem.state = service.status == .enabled ? .on : .off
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
        keyListItem.target = self
        keyListItem.state = showKeyList ? .on : .off
        menu.addItem(keyListItem)
        let soundsItem = NSMenuItem(title: "Sound Effects", action: nil, keyEquivalent: "")
        soundsItem.submenu = soundMenu
        menu.addItem(soundsItem)
        loginItem.target = self
        menu.addItem(loginItem)
        let help = NSMenuItem(title: "How to Use AltPath…", action: #selector(showHowTo), keyEquivalent: "")
        help.target = self
        menu.addItem(help)
        let share = NSMenuItem(title: ShareApp.menuTitle, action: #selector(shareApp), keyEquivalent: "")
        share.target = self
        menu.addItem(share)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit AltPath", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
        refreshSoundMenu()
    }

    private func show(_ status: AppStatus) {
        statusLine.title = status.title
        permissionItem.isHidden = status != .waitingForPermission

        guard let button = statusItem.button else { return }
        let description = "AltPath: \(status.title)"
        let image = NSImage(systemSymbolName: status.symbol, accessibilityDescription: description)
        image?.isTemplate = true
        button.image = image
        button.toolTip = description
    }
}

/// The drop-down a ribbon reading opened, so a later key can close it or choose from it.
/// Only ever used on the one Excel queue.
final class OpenDropDown: @unchecked Sendable {
    var menu: AXUIElement?
    var control = ""
    var submenuOpen = false
    /// The collapsed ribbon group (narrow window) opened to reach the drop-down.
    var group: ExcelAX.OpenedGroup?
    /// The collapsed group opened because its KeyTip ("ZA") was typed, while no drop-down in
    /// it has taken it over (`group`).
    var keyTipGroup: ExcelAX.OpenedGroup?
    /// The tab `keyTipGroup` is on.
    var keyTipGroupTab = ""

    /// Closes the drop-down and the group it sits in. Only on the queue that talks to the app.
    /// Also closes a parked group, a group opened by its KeyTip, and lets go of a group in use.
    func closeAll() {
        if let menu { ExcelAX.closeMenu(menu) }
        if let group { ExcelAX.closeGroup(group) }
        if let keyTipGroup { ExcelAX.closeGroup(keyTipGroup) }
        keyTipGroup = nil
        ExcelAX.closeParkedGroup()
        ExcelAX.releaseInUse()
        menu = nil
        group = nil
        submenuOpen = false
    }
}
