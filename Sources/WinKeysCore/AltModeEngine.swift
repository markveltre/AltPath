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
}

/// What the engine reports to the outside world. Step 3 hangs the hint panel and the
/// real Excel actions off these.
public enum AltEvent: Equatable, Sendable {
    case entered(nextKeys: [String])
    case progressed(typed: [String], nextKeys: [String])
    case fired(KeySequence)
    case cancelled(CancelReason)
}

/// Pure keyboard logic: detects a lone Option tap and runs the Alt-mode sequence state
/// machine. It knows nothing about event taps or AppKit; the caller feeds it inputs with
/// the event's own time in seconds and obeys `swallow`.
public struct AltModeEngine: Sendable {
    public enum Input: Equatable, Sendable {
        /// A modifier key went down or up. `modifiers` is what is held after the change;
        /// `optionKeyPressed` is true only when this event is an Option key going down.
        case flagsChanged(keyCode: UInt16, optionKeyPressed: Bool, modifiers: Modifiers)
        case keyDown(keyCode: UInt16, characters: String, isRepeat: Bool)
        case keyUp(keyCode: UInt16)
        case mouseDown
        /// Mouse-up, scroll or a media key: never part of a lone Option tap or a sequence.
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

    /// Trackpad momentum keeps sending scroll events after the fingers lift; only a real
    /// finger or wheel scroll (momentum phase 0) counts as activity.
    public static func scrollInput(momentumPhase: Int64) -> Input? {
        momentumPhase == 0 ? .otherActivity : nil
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
    }

    private enum State: Equatable {
        case idle
        case optionDown(since: TimeInterval)
        case altMode(typed: [String], lastActivity: TimeInterval)
        /// Alt mode was cancelled by pressing Option, which is still held. Keys are
        /// swallowed until it is released so Option+letter cannot type a symbol into a cell.
        case draining
    }

    public var table: SequenceTable
    public let maxTapHold: TimeInterval
    public let idleTimeout: TimeInterval

    public private(set) var isPaused = false
    public private(set) var isExcelFrontmost = false

    private var state = State.idle
    /// Keys whose key-down we swallowed: their auto-repeats and key-up are swallowed too,
    /// so holding the last letter of a sequence never types into the sheet. Deliberately
    /// survives `reset`; a stale entry clears itself on that key's next press or release.
    private var swallowedKeys: Set<UInt16> = []

    public init(table: SequenceTable, maxTapHold: TimeInterval = 0.4, idleTimeout: TimeInterval = 2.0) {
        self.table = table
        self.maxTapHold = maxTapHold
        self.idleTimeout = idleTimeout
    }

    /// With no usable sequences there is nothing Alt mode could do, so it stays off.
    public var isIntercepting: Bool { isExcelFrontmost && !isPaused && !table.sequences.isEmpty }

    public var isInAltMode: Bool {
        if case .altMode = state { true } else { false }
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

    /// Forget any tap or sequence in flight. Returns a cancellation if Alt mode was open.
    public mutating func reset(_ reason: CancelReason) -> AltEvent? {
        let wasInAltMode = isInAltMode
        state = .idle
        return wasInAltMode ? .cancelled(reason) : nil
    }

    public mutating func expireIfIdle(at now: TimeInterval) -> AltEvent? {
        guard case .altMode(_, let lastActivity) = state, now - lastActivity >= idleTimeout else {
            return nil
        }
        state = .idle
        return .cancelled(.timeout)
    }

    /// `canArm` is asked once, at the moment a lone Option tap completes, whether Alt mode
    /// may start (worksheet grid focused, no mouse button down). It is not called otherwise.
    public mutating func handle(_ input: Input, at now: TimeInterval, canArm: () -> Bool = { true }) -> Result {
        guard isIntercepting else { return .pass }

        if let expired = expireIfIdle(at: now) {
            // This input found Alt mode still open (the idle timer had not run yet), so the
            // hints may still be on screen. A fresh key press here is swallowed, not typed.
            if case .keyDown(let keyCode, _, false) = input {
                swallowedKeys.insert(keyCode)
                return Result(swallow: true, event: expired)
            }
            var result = handleLive(input, at: now, canArm: canArm)
            result.event = result.event ?? expired
            return result
        }
        return handleLive(input, at: now, canArm: canArm)
    }

    private mutating func handleLive(_ input: Input, at now: TimeInterval, canArm: () -> Bool) -> Result {
        switch input {
        case .flagsChanged(let keyCode, let optionKeyPressed, let modifiers):
            let event = flagsChanged(
                keyCode: keyCode, optionKeyPressed: optionKeyPressed, modifiers: modifiers, at: now, canArm: canArm)
            return Result(swallow: false, event: event)

        case .keyDown(let keyCode, let characters, let isRepeat):
            return keyDown(keyCode: keyCode, characters: characters, isRepeat: isRepeat, at: now)

        case .keyUp(let keyCode):
            // A key released while Option is down (typing rollover) means it was not a lone tap.
            if case .optionDown = state { state = .idle }
            return Result(swallow: swallowedKeys.remove(keyCode) != nil, event: nil)

        case .mouseDown:
            return Result(swallow: false, event: interrupt(.mouseClick))

        case .otherActivity:
            return Result(swallow: false, event: interrupt(.otherInput))
        }
    }

    private mutating func interrupt(_ reason: CancelReason) -> AltEvent? {
        let wasInAltMode = isInAltMode
        if state != .draining { state = .idle }
        return wasInAltMode ? .cancelled(reason) : nil
    }

    private mutating func flagsChanged(
        keyCode: UInt16, optionKeyPressed: Bool, modifiers: Modifiers, at now: TimeInterval, canArm: () -> Bool
    ) -> AltEvent? {
        let isOptionKey = keyCode == KeyCode.leftOption || keyCode == KeyCode.rightOption

        switch state {
        case .idle:
            // `modifiers == [.option]` alone is also true when one of two held Option keys is released.
            if optionKeyPressed, modifiers == [.option] {
                state = .optionDown(since: now)
            }
            return nil

        case .optionDown(let since):
            state = .idle
            guard isOptionKey, !optionKeyPressed, modifiers.isEmpty, now - since <= maxTapHold, canArm() else { return nil }
            state = .altMode(typed: [], lastActivity: now)
            return .entered(nextKeys: table.nextKeys(after: []))

        case .altMode:
            if modifiers.contains(.option) {
                state = .draining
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

        case .draining:
            if !modifiers.contains(.option) { state = .idle }
            return nil
        }
    }

    private mutating func keyDown(keyCode: UInt16, characters: String, isRepeat: Bool, at now: TimeInterval) -> Result {
        if swallowedKeys.contains(keyCode) {
            if isRepeat { return Result(swallow: true, event: nil) }
            swallowedKeys.remove(keyCode)
        }

        if isRepeat {
            // A key held since before the Option tap. Excel already has its key-down, so its
            // repeats and key-up pass untouched; it is never a sequence letter.
            let wasInAltMode = isInAltMode
            if state != .draining { state = .idle }
            return Result(swallow: false, event: wasInAltMode ? .cancelled(.heldKey) : nil)
        }

        switch state {
        case .idle:
            return .pass

        case .optionDown:
            // Option held with another key: normal Mac behaviour, not a tap.
            state = .idle
            return .pass

        case .draining:
            swallowedKeys.insert(keyCode)
            return Result(swallow: true, event: nil)

        case .altMode(let typed, _):
            if KeyCode.nonTyping.contains(keyCode) { return .pass }

            // Everything typed in Alt mode is swallowed, even the key that cancels it,
            // so a mistyped sequence can never overwrite a cell.
            swallowedKeys.insert(keyCode)
            state = .idle

            if keyCode == KeyCode.escape {
                return Result(swallow: true, event: .cancelled(.escape))
            }
            guard let key = SequenceTable.normalizeKey(characters) else {
                return Result(swallow: true, event: .cancelled(.invalidKey))
            }

            let sequence = typed + [key]
            switch table.lookup(sequence) {
            case .complete(let match):
                return Result(swallow: true, event: .fired(match))
            case .prefix(let nextKeys):
                state = .altMode(typed: sequence, lastActivity: now)
                return Result(swallow: true, event: .progressed(typed: sequence, nextKeys: nextKeys))
            case .invalid:
                return Result(swallow: true, event: .cancelled(.invalidKey))
            }
        }
    }
}
