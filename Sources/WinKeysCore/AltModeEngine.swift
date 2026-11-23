import Foundation

public struct Modifiers: OptionSet, Equatable, Sendable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let option = Modifiers(rawValue: 1 << 0)
    public static let command = Modifiers(rawValue: 1 << 1)
    public static let control = Modifiers(rawValue: 1 << 2)
    public static let shift = Modifiers(rawValue: 1 << 3)
    public static let function = Modifiers(rawValue: 1 << 4)
}

public enum KeyCode {
    public static let leftOption: UInt16 = 58
    public static let rightOption: UInt16 = 61
    public static let escape: UInt16 = 53
    /// Keys that never type anything. Should one ever arrive as a key-down (the Globe key
    /// can), it gets the same treatment as its modifier event: Alt mode stays on.
    static let nonTyping: Set<UInt16> = [57 /* Caps Lock */, 63 /* Fn */, 179 /* Globe */]
}

public enum CancelReason: Equatable, Sendable {
    case escape, mouseClick, otherInput, appSwitch, timeout, optionTap, modifier, heldKey, invalidKey, paused, tapInterrupted
    /// In a dialog's session: a key that is not a letter (Return, Tab, Space, an arrow...)
    /// ended it and went on to the dialog.
    case passedToDialog
    /// In a dialog's session: the dialog in front turned out not to be the one its letters are for.
    case wrongDialog
}

/// What the engine reports to the outside world. Step 3 hangs the hint panel and the
/// real Excel actions off these.
public enum AltEvent: Equatable, Sendable {
    case entered(nextKeys: [String])
    case progressed(typed: [String], nextKeys: [String])
    case fired(KeySequence)
    case cancelled(CancelReason)
    /// A key with no KeyTip at this level: swallowed, Alt mode still open at `typed`.
    case ignored(typed: [String])
}

/// Pure keyboard logic: detects a lone Option tap and runs the Alt-mode sequence state
/// machine. It knows nothing about event taps or AppKit; the caller feeds it inputs with
/// the event's own time in seconds and obeys `swallow`.
///
/// The rule behind every exit from Alt mode: unless the user clearly said "I'm done"
/// (Esc, a mouse click, a Cmd/Ctrl shortcut, switching app, Pause, or the idle timeout),
/// the keys that follow are swallowed for a short cooldown instead of reaching the cell.
/// And while a fired sequence's action is still running, every key press is swallowed.
public struct AltModeEngine: Sendable {
    public enum Input: Equatable, Sendable {
        /// A modifier key went down or up. `modifiers` is what is held after the change;
        /// `optionKeyPressed` is true only when this event is an Option key going down.
        case flagsChanged(keyCode: UInt16, optionKeyPressed: Bool, modifiers: Modifiers)
        case keyDown(keyCode: UInt16, characters: String, isRepeat: Bool, modifiers: Modifiers)
        case keyUp(keyCode: UInt16)
        case mouseDown
        /// Mouse-up, a scroll that moves, or a media key: never part of a lone Option tap or a sequence.
        case otherActivity
    }

    /// Whether a modifier event is an Option key going down, read from the event itself:
    /// its flags carry one bit per physical Option key. Nothing is remembered between
    /// events, so events missed while the tap was off cannot turn a release into a press.
    /// `keyState` (the hardware state of that key) is only asked if those bits are absent.
    public static func isOptionKeyPress(keyCode: UInt16, rawFlags: UInt64, keyState: () -> Bool) -> Bool {
        let anyOption: UInt64 = 0x80000, leftOption: UInt64 = 0x20, rightOption: UInt64 = 0x40
        guard keyCode == KeyCode.leftOption || keyCode == KeyCode.rightOption, rawFlags & anyOption != 0 else {
            return false
        }
        if rawFlags & (leftOption | rightOption) == 0 { return keyState() }
        return rawFlags & (keyCode == KeyCode.leftOption ? leftOption : rightOption) != 0
    }

    /// A scroll counts as activity only when it actually moves the content under the
    /// user's fingers: not trackpad momentum after the fingers lift, and not the
    /// zero-movement events sent when fingers merely rest on the trackpad.
    public static func scrollInput(momentumPhase: Int64, deltas: [Int64]) -> Input? {
        momentumPhase == 0 && deltas.contains { $0 != 0 } ? .otherActivity : nil
    }

    /// System-defined events are a grab bag: media keys, but also Caps Lock, mouse-button
    /// echoes and power events. Only a media key going down counts as activity; treating the
    /// rest as activity would cancel Alt mode behind a key that is meant to keep it alive.
    public static func systemDefinedInput(subtype: Int, data1: Int) -> Input? {
        let auxControlButtons = 8, keyDownState = 0xA
        // NX_KEYTYPE_*: sound up/down, brightness up/down, mute, eject, play, next, previous,
        // fast, rewind, keyboard light up/down/toggle. Caps Lock (4) is deliberately absent.
        let mediaKeys: Set<Int> = [0, 1, 2, 3, 7, 14, 16, 17, 18, 19, 20, 21, 22, 23]
        let key = (data1 >> 16) & 0xFFFF, state = (data1 >> 8) & 0xFF
        return subtype == auxControlButtons && state == keyDownState && mediaKeys.contains(key) ? .otherActivity : nil
    }

    public struct Result: Equatable, Sendable {
        public var swallow: Bool
        public var event: AltEvent?

        public static let pass = Result(swallow: false, event: nil)
        static let swallowed = Result(swallow: true, event: nil)
    }

    private enum State: Equatable {
        case idle
        case optionDown(since: TimeInterval)
        case altMode(typed: [String], lastActivity: TimeInterval)
        /// Alt mode just ended without the user clearly meaning to go back to typing. Fresh
        /// key presses are swallowed until `until`. `optionHeld`: it ended by pressing Option,
        /// which is still down; the normal cooldown starts when Option is released.
        case cooldown(until: TimeInterval, optionHeld: Bool)
        /// A sequence has fired and its action is still working in Excel. Every key press,
        /// repeats included, is swallowed (not kept for later) so none can land before the
        /// action does. Ends when the app reports this very action finished, on Esc, or at `until`.
        case actionHold(action: HeldAction, until: TimeInterval)
    }

    /// The app's own letters.
    public var table: SequenceTable
    /// A dialog's letters, for the Alt session started while that dialog had the focus.
    /// Cleared by every way out of Alt mode (see `state`), so the next session starts from `table`.
    private(set) var sessionTable: SequenceTable?

    /// The letters the current Alt session goes by: a dialog's while one is being typed in
    /// it, the app's own otherwise.
    public var activeTable: SequenceTable {
        isInAltMode ? (sessionTable ?? table) : table
    }

    /// What `arm` answers when a lone Option tap completes.
    public enum ArmChoice: Sendable {
        case refuse
        /// The app's own letters (the worksheet grid has the focus).
        case appTable
        /// This dialog's letters (that dialog has the focus). Refused unless at least one of
        /// them would run: a session of nothing but switched-off letters would only swallow keys.
        case dialog(SequenceTable)
    }

    public let maxTapHold: TimeInterval
    /// Nil (the default, as on Windows): Alt mode stays open until Esc, an Option tap, a click
    /// or an app switch closes it.
    public let idleTimeout: TimeInterval?
    public let cooldown: TimeInterval
    /// Longest a cooldown can be stretched by keeping Option held.
    public let optionHoldBound: TimeInterval = 3
    /// How long a swallowed key is remembered without hearing from it (repeat or key-up).
    public let swallowedKeyLifetime: TimeInterval = 3
    /// Longest keys are held back for a running action, whatever the app reports.
    public let actionHoldLimit: TimeInterval = 2
    /// Longest the hold can be stretched, counted from the firing key, while the app is
    /// still trying to close a dialog its failed action may have left open.
    public let actionCleanupLimit: TimeInterval = 6

    public private(set) var isPaused = false
    public private(set) var isExcelFrontmost = false

    private var state = State.idle {
        didSet {
            // Every way out of Alt mode (Esc, firing, a click, a shortcut, a held key, an Option
            // tap, an app switch, pause...) ends a dialog's session.
            if case .altMode = state {} else { sessionTable = nil }
        }
    }
    private var actionsFired = 0
    /// Keys whose key-down we swallowed, with the time we last heard from them. Their
    /// auto-repeats and key-up are swallowed too, so a held sequence letter never types
    /// into the sheet. Deliberately survives `reset`, pause and leaving Excel; an entry
    /// goes when the key is released, pressed afresh, or silent for `swallowedKeyLifetime`.
    private var swallowedKeys: [UInt16: TimeInterval] = [:]

    public init(
        table: SequenceTable, maxTapHold: TimeInterval = 0.4, idleTimeout: TimeInterval? = nil, cooldown: TimeInterval = 0.75
    ) {
        self.table = table
        self.maxTapHold = maxTapHold
        self.idleTimeout = idleTimeout
        self.cooldown = cooldown
    }

    /// With no usable sequences there is nothing Alt mode could do, so it stays off.
    public var isIntercepting: Bool { isExcelFrontmost && !isPaused && !table.sequences.isEmpty }

    /// Whether the event tap must be on. True beyond `isIntercepting` only while a swallowed
    /// key is still held: then the engine does nothing but swallow that key's repeats and
    /// key-up, so pausing or clicking away mid-press cannot type "hhh" somewhere.
    public func wantsEvents(at now: TimeInterval) -> Bool {
        isIntercepting || swallowedKeys.values.contains { now - $0 < swallowedKeyLifetime }
    }

    public var isInAltMode: Bool {
        if case .altMode = state { true } else { false }
    }

    public var isHoldingForAction: Bool {
        if case .actionHold = state { true } else { false }
    }

    /// The action keys are being held back for, if any. Each firing gets its own token.
    public var heldAction: HeldAction? {
        if case .actionHold(let action, _) = state { action } else { nil }
    }

    /// The app calls this when an action has ended, whether it worked, failed or was never
    /// started. Only the action the hold belongs to can end it: a slow earlier action
    /// reporting late does not release the keys held for a newer one.
    public mutating func actionFinished(_ token: Int) {
        if heldAction?.token == token { state = .idle }
    }

    /// Keeps the hold on up to `actionCleanupLimit` after the firing key. False: the hold
    /// for this action is already over (Esc, pause, a newer action), and stays over.
    public mutating func prolongActionHold(_ token: Int) -> Bool {
        guard let action = heldAction, action.token == token else { return false }
        state = .actionHold(action: action, until: action.firedAt + actionCleanupLimit)
        return true
    }

    /// A single ASCII letter: the only keys a dialog's session keeps.
    static func isLetter(_ characters: String) -> Bool {
        characters.count == 1 && characters.first.map { $0.isASCII && $0.isLetter } == true
    }

    /// Ends a dialog's session at once (its dialog is not the expected one after all). Nil
    /// when no dialog's session is open.
    public mutating func endDialogSession() -> AltEvent? {
        guard isInAltMode, sessionTable != nil else { return nil }
        state = .idle
        return .cancelled(.wrongDialog)
    }

    /// Leaving Alt mode without a clear "I'm done": the main table's keys get the cooldown,
    /// so a stray key cannot land in a cell. A dialog has no cell under it: straight to idle.
    private mutating func leaveWithCooldown(at now: TimeInterval) {
        state = sessionTable != nil ? .idle : .cooldown(until: now + cooldown, optionHeld: false)
    }

    public mutating func setPaused(_ paused: Bool) -> AltEvent? {
        isPaused = paused
        return paused ? reset(.paused) : nil
    }

    public mutating func setExcelFrontmost(_ frontmost: Bool) -> AltEvent? {
        guard frontmost != isExcelFrontmost else { return nil }
        isExcelFrontmost = frontmost
        return reset(.appSwitch)
    }

    /// The system switched the tap off and it is being switched back on; events may have
    /// been missed. The user did not ask to leave Alt mode, so if it was open the keys that
    /// follow get the cooldown. Any tap or cooldown already in flight is simply dropped.
    public mutating func tapInterrupted(at now: TimeInterval) -> AltEvent? {
        let event = reset(.tapInterrupted)
        if event != nil { state = .cooldown(until: now + cooldown, optionHeld: false) }
        return event
    }

    /// Forget any tap, sequence or cooldown in flight. Returns a cancellation if Alt mode was open.
    private mutating func reset(_ reason: CancelReason) -> AltEvent? {
        let wasInAltMode = isInAltMode
        state = .idle
        return wasInAltMode ? .cancelled(reason) : nil
    }

    /// When Alt mode will time out if no further key arrives, on the same clock as the
    /// event times passed to `handle`. Nil outside Alt mode.
    public var idleDeadline: TimeInterval? {
        guard let idleTimeout, case .altMode(_, let lastActivity) = state else { return nil }
        return lastActivity + idleTimeout
    }

    public mutating func expireIfIdle(at now: TimeInterval) -> AltEvent? {
        guard let idleDeadline, now >= idleDeadline else { return nil }
        state = .idle
        return .cancelled(.timeout)
    }

    /// `canArm` is asked once, at the moment a lone Option tap completes, whether Alt mode
    /// may start (worksheet grid focused, no mouse button down). It is not called otherwise.
    public mutating func handle(_ input: Input, at now: TimeInterval, canArm: () -> Bool = { true }) -> Result {
        handle(input, at: now, arm: { canArm() ? .appTable : .refuse })
    }

    /// As above, where the answer also says whose letters the Alt session goes by: the
    /// app's, or those of the dialog that has the focus.
    public mutating func handle(_ input: Input, at now: TimeInterval, arm canArm: () -> ArmChoice) -> Result {
        guard isIntercepting else {
            return Result(swallow: swallowsHeldKey(input, at: now) ?? false, event: nil)
        }

        if case .cooldown(let until, _) = state, now >= until { state = .idle }
        if case .actionHold(_, let until) = state, now >= until { state = .idle }

        if let expired = expireIfIdle(at: now) {
            // This input found Alt mode still open (the idle timer had not run yet), so the
            // hints may still be on screen. A fresh key press here is swallowed, not typed.
            if case .keyDown(let keyCode, _, false, _) = input {
                swallowedKeys[keyCode] = now
                return Result(swallow: true, event: expired)
            }
            var result = handleLive(input, at: now, canArm: canArm)
            result.event = result.event ?? expired
            return result
        }
        return handleLive(input, at: now, canArm: canArm)
    }

    /// The repeats and key-up of a key whose key-down was swallowed. Nil: not such an event.
    private mutating func swallowsHeldKey(_ input: Input, at now: TimeInterval) -> Bool? {
        switch input {
        case .keyDown(let keyCode, _, let isRepeat, _):
            guard let lastHeard = swallowedKeys[keyCode] else { return nil }
            if isRepeat, now - lastHeard < swallowedKeyLifetime {
                swallowedKeys[keyCode] = now
                return true
            }
            swallowedKeys[keyCode] = nil // a fresh press, or an entry that went stale
            return nil
        case .keyUp(let keyCode):
            return swallowedKeys.removeValue(forKey: keyCode) != nil
        default:
            return nil
        }
    }

    private mutating func handleLive(_ input: Input, at now: TimeInterval, canArm: () -> ArmChoice) -> Result {
        if let swallow = swallowsHeldKey(input, at: now), swallow {
            // Still something else happening while Option is down: not a lone tap.
            if case .optionDown = state { state = .idle }
            return .swallowed
        }

        switch input {
        case .flagsChanged(let keyCode, let optionKeyPressed, let modifiers):
            let event = flagsChanged(
                keyCode: keyCode, optionKeyPressed: optionKeyPressed, modifiers: modifiers, at: now, canArm: canArm)
            return Result(swallow: false, event: event)

        case .keyDown(let keyCode, let characters, let isRepeat, let modifiers):
            return keyDown(keyCode: keyCode, characters: characters, isRepeat: isRepeat, modifiers: modifiers, at: now)

        case .keyUp:
            // A key released while Option is down (typing rollover) means it was not a lone tap.
            if case .optionDown = state { state = .idle }
            return .pass

        case .mouseDown:
            // A click is a clear "I'm done": straight to idle from any state, cooldown included.
            // If Option is still down, what follows is plain Option+key, and its release is
            // not a tap because arming needs an Option press.
            // Not so while an action is running: the click says nothing about that.
            if isHoldingForAction { return .pass }
            let wasInAltMode = isInAltMode
            state = .idle
            return Result(swallow: false, event: wasInAltMode ? .cancelled(.mouseClick) : nil)

        case .otherActivity:
            switch state {
            case .altMode:
                leaveWithCooldown(at: now)
                return Result(swallow: false, event: .cancelled(.otherInput))
            case .optionDown:
                state = .idle
                return .pass
            default:
                return .pass
            }
        }
    }

    private mutating func flagsChanged(
        keyCode: UInt16, optionKeyPressed: Bool, modifiers: Modifiers, at now: TimeInterval, canArm: () -> ArmChoice
    ) -> AltEvent? {
        let isOptionKey = keyCode == KeyCode.leftOption || keyCode == KeyCode.rightOption

        switch state {
        case .idle:
            // The only place a tap can begin. `modifiers == [.option]` alone is also true
            // when one of two held Option keys is released.
            if optionKeyPressed, modifiers == [.option] {
                state = .optionDown(since: now)
            }
            return nil

        case .cooldown(_, optionHeld: false), .actionHold:
            return nil

        case .optionDown(let since):
            state = .idle
            guard isOptionKey, !optionKeyPressed, modifiers.isEmpty, now - since <= maxTapHold else { return nil }
            switch canArm() {
            case .refuse: return nil
            case .appTable: sessionTable = nil
            case .dialog(let dialogTable):
                guard dialogTable.sequences.contains(where: \.runsAction) else { return nil }
                sessionTable = dialogTable
            }
            state = .altMode(typed: [], lastActivity: now)
            return .entered(nextKeys: activeTable.nextKeys(after: []))

        case .altMode:
            if modifiers.contains(.option) {
                state = .cooldown(until: now + optionHoldBound, optionHeld: true)
                return .cancelled(.optionTap)
            }
            if !modifiers.isDisjoint(with: [.command, .control]) {
                // A deliberate Cmd/Ctrl shortcut: leave Alt mode and let the shortcut through.
                state = .idle
                return .cancelled(.modifier)
            }
            // Shift, Fn, Caps Lock and modifier releases do not end Alt mode; the letters
            // that follow are still sequence keys and still swallowed.
            return nil

        case .cooldown(_, optionHeld: true):
            // Tapping Option closes Alt mode, as Alt does on Windows: a deliberate exit, so
            // typing is normal again once Option is released. Keys pressed while it was
            // still down were swallowed.
            if !modifiers.contains(.option) { state = .idle }
            return nil
        }
    }

    private mutating func keyDown(
        keyCode: UInt16, characters: String, isRepeat: Bool, modifiers: Modifiers, at now: TimeInterval
    ) -> Result {
        let isShortcut = !modifiers.isDisjoint(with: [.command, .control])

        if isRepeat {
            // A key held since before the Option tap. Excel already has its key-down, so its
            // repeats and key-up pass untouched; it is never a sequence letter.
            switch state {
            case .altMode:
                leaveWithCooldown(at: now)
                return Result(swallow: false, event: .cancelled(.heldKey))
            case .optionDown:
                state = .idle
                return .pass
            case .actionHold:
                // Not while an action is landing: an arrow key repeating then would move the
                // selection under it. Only the repeat is dropped; the key-up still reaches
                // Excel, which has the key-down.
                return KeyCode.nonTyping.contains(keyCode) ? .pass : .swallowed
            default:
                return .pass
            }
        }

        switch state {
        case .idle:
            return .pass

        case .optionDown:
            // Option held with another key: normal Mac behaviour, not a tap.
            state = .idle
            return .pass

        case .cooldown:
            if isShortcut {
                state = .idle
                return .pass
            }
            if KeyCode.nonTyping.contains(keyCode) { return .pass }
            swallowedKeys[keyCode] = now
            // Esc ends the cooldown, and like Esc in Alt mode it is not passed on: Excel
            // would act on it (e.g. drop a pending copy).
            if keyCode == KeyCode.escape { state = .idle }
            return .swallowed

        case .actionHold:
            // Shortcuts are held back too: Cmd+V landing before a delete has finished
            // would paste in the wrong place.
            if KeyCode.nonTyping.contains(keyCode) { return .pass }
            swallowedKeys[keyCode] = now
            if keyCode == KeyCode.escape { state = .idle }
            return .swallowed

        case .altMode(let typed, _):
            if KeyCode.nonTyping.contains(keyCode) { return .pass }
            if isShortcut {
                state = .idle
                return Result(swallow: false, event: .cancelled(.modifier))
            }

            // In a dialog's session, any key that is not a letter (Return, Tab, Space, an
            // arrow, a digit...) ends the session and goes to the dialog: Return presses its OK
            // button. Dialog letters are letters only, and there is no cell under a dialog for
            // the key to overwrite. Esc still only ends Alt mode.
            if sessionTable != nil, keyCode != KeyCode.escape, !Self.isLetter(characters) {
                state = .idle
                return Result(swallow: false, event: .cancelled(.passedToDialog))
            }

            // Everything typed in Alt mode is swallowed, even the key that cancels it,
            // so a mistyped sequence can never overwrite a cell.
            swallowedKeys[keyCode] = now

            if keyCode == KeyCode.escape {
                // As on Windows: back one level, and out of Alt mode from the top level.
                guard !typed.isEmpty else {
                    state = .idle
                    return Result(swallow: true, event: .cancelled(.escape))
                }
                let back = Array(typed.dropLast())
                state = .altMode(typed: back, lastActivity: now)
                let next = activeTable.nextKeys(after: back)
                return Result(swallow: true, event: back.isEmpty ? .entered(nextKeys: next) : .progressed(typed: back, nextKeys: next))
            }
            // As on Windows, a key with no KeyTip is ignored: swallowed, Alt mode stays open.
            guard let key = SequenceTable.normalizeKey(characters) else {
                state = .altMode(typed: typed, lastActivity: now)
                return Result(swallow: true, event: .ignored(typed: typed))
            }

            let sequence = typed + [key]
            switch activeTable.lookup(sequence) {
            case .complete(let match):
                if match.runsAction {
                    actionsFired += 1
                    state = .actionHold(action: HeldAction(token: actionsFired, firedAt: now), until: now + actionHoldLimit)
                } else {
                    state = .idle
                }
                return Result(swallow: true, event: .fired(match))
            case .prefix(let nextKeys):
                state = .altMode(typed: sequence, lastActivity: now)
                return Result(swallow: true, event: .progressed(typed: sequence, nextKeys: nextKeys))
            case .invalid:
                state = .altMode(typed: typed, lastActivity: now)
                return Result(swallow: true, event: .ignored(typed: typed))
            }
        }
    }
}
