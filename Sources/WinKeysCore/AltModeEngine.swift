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
}

public enum KeyCode {
    public static let leftOption: UInt16 = 58
    public static let rightOption: UInt16 = 61
    public static let escape: UInt16 = 53
}

public enum CancelReason: Equatable, Sendable {
    case escape, mouseClick, appSwitch, timeout, optionTap, modifier, invalidKey, paused, tapInterrupted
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
/// a monotonic time in seconds and obeys `swallow`.
public struct AltModeEngine: Sendable {
    public enum Input: Equatable, Sendable {
        /// A modifier key went down or up. `modifiers` is what is held after the change.
        case flagsChanged(keyCode: UInt16, modifiers: Modifiers)
        case keyDown(keyCode: UInt16, characters: String, isRepeat: Bool, modifiers: Modifiers)
        case keyUp(keyCode: UInt16)
        case mouseDown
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
    }

    public var table: SequenceTable
    public let maxTapHold: TimeInterval
    public let idleTimeout: TimeInterval

    public private(set) var isPaused = false
    public private(set) var isExcelFrontmost = false

    private var state = State.idle
    private var optionHeld = false
    /// Keys whose key-down we swallowed: their auto-repeats and key-up are swallowed too,
    /// so holding the last letter of a sequence never types into the sheet.
    private var swallowedKeys: Set<UInt16> = []

    public init(table: SequenceTable, maxTapHold: TimeInterval = 0.4, idleTimeout: TimeInterval = 2.0) {
        self.table = table
        self.maxTapHold = maxTapHold
        self.idleTimeout = idleTimeout
    }

    public var isIntercepting: Bool { isExcelFrontmost && !isPaused }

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

    /// Forget everything in flight. Returns a cancellation if Alt mode was open.
    public mutating func reset(_ reason: CancelReason) -> AltEvent? {
        let wasInAltMode = isInAltMode
        state = .idle
        optionHeld = false
        swallowedKeys = []
        return wasInAltMode ? .cancelled(reason) : nil
    }

    public mutating func expireIfIdle(at now: TimeInterval) -> AltEvent? {
        guard case .altMode(_, let lastActivity) = state, now - lastActivity >= idleTimeout else {
            return nil
        }
        state = .idle
        return .cancelled(.timeout)
    }

    public mutating func handle(_ input: Input, at now: TimeInterval) -> Result {
        guard isIntercepting else { return .pass }

        if let expired = expireIfIdle(at: now) {
            var result = handleLive(input, at: now)
            result.event = result.event ?? expired
            return result
        }
        return handleLive(input, at: now)
    }

    private mutating func handleLive(_ input: Input, at now: TimeInterval) -> Result {
        switch input {
        case .flagsChanged(let keyCode, let modifiers):
            return Result(swallow: false, event: flagsChanged(keyCode: keyCode, modifiers: modifiers, at: now))

        case .keyDown(let keyCode, let characters, let isRepeat, let modifiers):
            return keyDown(keyCode: keyCode, characters: characters, isRepeat: isRepeat, modifiers: modifiers, at: now)

        case .keyUp(let keyCode):
            return Result(swallow: swallowedKeys.remove(keyCode) != nil, event: nil)

        case .mouseDown:
            let wasInAltMode = isInAltMode
            state = .idle
            return Result(swallow: false, event: wasInAltMode ? .cancelled(.mouseClick) : nil)
        }
    }

    private mutating func flagsChanged(keyCode: UInt16, modifiers: Modifiers, at now: TimeInterval) -> AltEvent? {
        let optionWasHeld = optionHeld
        optionHeld = modifiers.contains(.option)
        let isOptionKey = keyCode == KeyCode.leftOption || keyCode == KeyCode.rightOption

        switch state {
        case .idle:
            if isOptionKey, modifiers == [.option], !optionWasHeld {
                state = .optionDown(since: now)
            }
            return nil

        case .optionDown(let since):
            if isOptionKey, modifiers.isEmpty, now - since <= maxTapHold {
                state = .altMode(typed: [], lastActivity: now)
                return .entered(nextKeys: table.nextKeys(after: []))
            }
            state = .idle
            return nil

        case .altMode:
            // A modifier being released (e.g. a late Shift-up) is harmless; one going down ends Alt mode.
            guard !modifiers.isEmpty else { return nil }
            state = .idle
            return .cancelled(isOptionKey ? .optionTap : .modifier)
        }
    }

    private mutating func keyDown(
        keyCode: UInt16, characters: String, isRepeat: Bool, modifiers: Modifiers, at now: TimeInterval
    ) -> Result {
        if swallowedKeys.contains(keyCode) {
            if isRepeat { return Result(swallow: true, event: nil) }
            swallowedKeys.remove(keyCode)
        }

        switch state {
        case .idle:
            return .pass

        case .optionDown:
            // Option held with another key: normal Mac behaviour, not a tap.
            state = .idle
            return .pass

        case .altMode(let typed, _):
            // Everything typed in Alt mode is swallowed, even the key that cancels it,
            // so a mistyped sequence can never overwrite a cell.
            swallowedKeys.insert(keyCode)
            state = .idle

            if keyCode == KeyCode.escape {
                return Result(swallow: true, event: .cancelled(.escape))
            }
            guard modifiers.isEmpty, let key = SequenceTable.normalizeKey(characters) else {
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
