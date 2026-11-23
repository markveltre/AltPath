import Testing
@testable import WinKeysCore

private let keyCodes: [String: UInt16] = ["H": 4, "O": 31, "I": 34, "A": 0, "E": 14, "S": 1, "V": 9, "X": 7, "1": 18]
private let returnKey: UInt16 = 36
private let deleteKey: UInt16 = 51
private let swallowed = AltModeEngine.Result(swallow: true, event: nil)

private func sequence(_ keys: String, enabled: Bool = false) -> KeySequence {
    KeySequence(keys: keys.split(separator: " ").map(String.init), name: keys, action: SequenceAction(type: "log"), enabled: enabled)
}

private func makeEngine(excelFrontmost: Bool = true, idleTimeout: Double? = nil) throws -> AltModeEngine {
    let table = try SequenceTable(sequences: [sequence("H O I"), sequence("H O A"), sequence("E S V"), sequence("H 1")])
    var engine = AltModeEngine(table: table, idleTimeout: idleTimeout)
    _ = engine.setExcelFrontmost(excelFrontmost)
    return engine
}

extension AltModeEngine {
    fileprivate mutating func optionDown(_ keyCode: UInt16 = KeyCode.leftOption, at time: Double) -> Result {
        handle(.flagsChanged(keyCode: keyCode, optionKeyPressed: true, modifiers: [.option]), at: time)
    }

    /// `otherOptionHeld`: the other Option key is still down, so the Option flag stays set.
    fileprivate mutating func optionUp(_ keyCode: UInt16 = KeyCode.leftOption, otherOptionHeld: Bool = false, at time: Double) -> Result {
        handle(.flagsChanged(keyCode: keyCode, optionKeyPressed: false, modifiers: otherOptionHeld ? [.option] : []), at: time)
    }

    fileprivate mutating func tapOption(at time: Double) -> Result {
        _ = optionDown(at: time)
        return optionUp(at: time + 0.1)
    }

    fileprivate mutating func type(_ key: String, at time: Double, isRepeat: Bool = false, modifiers: Modifiers = []) -> Result {
        handle(.keyDown(keyCode: keyCodes[key]!, characters: key.lowercased(), isRepeat: isRepeat, modifiers: modifiers), at: time)
    }

    fileprivate mutating func press(_ keyCode: UInt16, _ characters: String = "", at time: Double) -> Result {
        handle(.keyDown(keyCode: keyCode, characters: characters, isRepeat: false, modifiers: []), at: time)
    }

    fileprivate mutating func release(_ key: String, at time: Double) -> Result {
        handle(.keyUp(keyCode: keyCodes[key]!), at: time)
    }
}

@Suite struct OptionTapDetection {
    @Test func optionTapAloneEntersAltMode() throws {
        var engine = try makeEngine()
        let down = engine.optionDown(at: 0)
        #expect(down == .pass)
        #expect(!engine.isInAltMode)

        let up = engine.optionUp(at: 0.1)
        #expect(up == AltModeEngine.Result(swallow: false, event: .entered(nextKeys: ["E", "H"])))
        #expect(engine.isInAltMode)
    }

    @Test func rightOptionTapAlsoEntersAltMode() throws {
        var engine = try makeEngine()
        _ = engine.optionDown(KeyCode.rightOption, at: 0)
        _ = engine.optionUp(KeyCode.rightOption, at: 0.1)
        #expect(engine.isInAltMode)
    }

    @Test func optionPlusKeyKeepsMacBehaviour() throws {
        var engine = try makeEngine()
        _ = engine.optionDown(at: 0)
        let key = engine.type("H", at: 0.05)
        #expect(key == .pass)
        let up = engine.optionUp(at: 0.1)
        #expect(up == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.type("O", at: 0.2) == .pass)
    }

    @Test func longHoldIsNotATap() throws {
        var engine = try makeEngine()
        _ = engine.optionDown(at: 0)
        #expect(engine.optionUp(at: 0.6) == .pass)
        #expect(!engine.isInAltMode)
    }

    @Test func optionClickIsNotATap() throws {
        var engine = try makeEngine()
        _ = engine.optionDown(at: 0)
        #expect(engine.handle(.mouseDown, at: 0.05) == .pass)
        _ = engine.optionUp(at: 0.1)
        #expect(!engine.isInAltMode)
    }

    @Test func optionWithAnotherModifierIsNotATap() throws {
        var engine = try makeEngine()
        // Shift already held when Option goes down.
        _ = engine.handle(.flagsChanged(keyCode: 56, optionKeyPressed: false, modifiers: [.shift]), at: 0)
        _ = engine.handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: true, modifiers: [.shift, .option]), at: 0.05)
        _ = engine.handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: false, modifiers: [.shift]), at: 0.1)
        #expect(!engine.isInAltMode)

        // Command pressed while Option is down.
        _ = engine.handle(.flagsChanged(keyCode: 56, optionKeyPressed: false, modifiers: []), at: 1)
        _ = engine.optionDown(at: 1.1)
        _ = engine.handle(.flagsChanged(keyCode: 55, optionKeyPressed: false, modifiers: [.option, .command]), at: 1.15)
        _ = engine.handle(.flagsChanged(keyCode: 55, optionKeyPressed: false, modifiers: [.option]), at: 1.2)
        _ = engine.optionUp(at: 1.25)
        #expect(!engine.isInAltMode)
    }

    @Test func keyReleasedDuringTheTapIsNotATap() throws {
        var engine = try makeEngine()
        // Typing rollover: A down, Option down, A up, Option up.
        #expect(engine.type("A", at: 0) == .pass)
        _ = engine.optionDown(at: 0.05)
        #expect(engine.release("A", at: 0.1) == .pass)
        #expect(engine.optionUp(at: 0.15) == .pass)
        #expect(!engine.isInAltMode)
    }

    @Test func scrollMouseUpOrMediaKeyDuringTheTapIsNotATap() throws {
        var engine = try makeEngine()
        _ = engine.optionDown(at: 0)
        #expect(engine.handle(.otherActivity, at: 0.05) == .pass)
        _ = engine.optionUp(at: 0.1)
        #expect(!engine.isInAltMode)
    }

    @Test func capsLockOrFnDuringTheTapIsNotATap() throws {
        for keyCode in [UInt16(57), 63] {
            var engine = try makeEngine()
            _ = engine.optionDown(at: 0)
            _ = engine.handle(.flagsChanged(keyCode: keyCode, optionKeyPressed: false, modifiers: keyCode == 63 ? [.option, .function] : [.option]), at: 0.05)
            _ = engine.optionUp(at: 0.1)
            #expect(!engine.isInAltMode)
        }
    }

    @Test func optionTapWithFnHeldIsNotATap() throws {
        var engine = try makeEngine()
        _ = engine.handle(.flagsChanged(keyCode: 63, optionKeyPressed: false, modifiers: [.function]), at: 0)
        _ = engine.handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: true, modifiers: [.function, .option]), at: 0.05)
        _ = engine.handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: false, modifiers: [.function]), at: 0.1)
        #expect(!engine.isInAltMode)
    }

    @Test func tapIsRefusedWhenFocusIsNotOnTheGrid() throws {
        var engine = try makeEngine()
        var asked = 0
        let refuse = { asked += 1; return false }
        #expect(engine.handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: true, modifiers: [.option]), at: 0, canArm: refuse) == .pass)
        #expect(asked == 0)
        #expect(engine.handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: false, modifiers: []), at: 0.1, canArm: refuse) == .pass)
        #expect(asked == 1)
        #expect(!engine.isInAltMode)
        // Letters go to the dialog / text box as normal, and the check is not repeated per key.
        #expect(engine.handle(.keyDown(keyCode: keyCodes["H"]!, characters: "h", isRepeat: false, modifiers: []), at: 0.2, canArm: refuse) == .pass)
        #expect(asked == 1)
    }

    @Test func focusIsNotCheckedForAVoidedTap() throws {
        var engine = try makeEngine()
        var asked = 0
        let allow = { asked += 1; return true }
        _ = engine.handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: true, modifiers: [.option]), at: 0, canArm: allow)
        _ = engine.handle(.flagsChanged(keyCode: KeyCode.leftOption, optionKeyPressed: false, modifiers: []), at: 0.9, canArm: allow)
        #expect(asked == 0)
    }

    @Test func bothOptionKeysTogetherIsNotATap() throws {
        var engine = try makeEngine()
        _ = engine.optionDown(KeyCode.leftOption, at: 0)
        _ = engine.optionDown(KeyCode.rightOption, at: 0.05)
        _ = engine.optionUp(KeyCode.rightOption, otherOptionHeld: true, at: 0.1)
        _ = engine.optionUp(KeyCode.leftOption, at: 0.15)
        #expect(!engine.isInAltMode)
    }
}

@Suite struct AltModeSequences {
    @Test func prefixContinuesAndCompleteMatchFires() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)

        #expect(engine.type("H", at: 0.3) == AltModeEngine.Result(swallow: true, event: .progressed(typed: ["H"], nextKeys: ["1", "O"])))
        #expect(engine.type("O", at: 0.5) == AltModeEngine.Result(swallow: true, event: .progressed(typed: ["H", "O"], nextKeys: ["A", "I"])))
        #expect(engine.type("I", at: 0.7) == AltModeEngine.Result(swallow: true, event: .fired(sequence("H O I"))))
        #expect(!engine.isInAltMode)

        // Back to normal typing straight after.
        #expect(engine.type("X", at: 0.9) == .pass)
    }

    @Test func digitsAreSequenceKeys() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        #expect(engine.type("1", at: 0.5).event == .fired(sequence("H 1")))
    }

    @Test func keyWithNoKeyTipIsIgnoredAndAltModeStaysOpen() throws {
        // As on Windows: nothing reaches the cell, and the right letter can still be typed.
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        #expect(engine.type("X", at: 0.5) == AltModeEngine.Result(swallow: true, event: .ignored(typed: ["H"])))
        #expect(engine.isInAltMode)
        #expect(engine.handle(.keyUp(keyCode: keyCodes["X"]!), at: 0.55).swallow)
        #expect(engine.type("O", at: 0.7).event == .progressed(typed: ["H", "O"], nextKeys: ["A", "I"]))
        #expect(engine.type("I", at: 0.9).event == .fired(sequence("H O I")))
    }

    @Test func altModeHasNoTimeoutByDefault() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        #expect(engine.idleDeadline == nil)
        #expect(engine.expireIfIdle(at: 600) == nil)
        #expect(engine.type("H", at: 600).event == .progressed(typed: ["H"], nextKeys: ["1", "O"]))
    }

    @Test func nonLetterKeyIsIgnoredAndSwallowed() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        let result = engine.handle(.keyDown(keyCode: returnKey, characters: "\r", isRepeat: false, modifiers: []), at: 0.3)
        #expect(result == AltModeEngine.Result(swallow: true, event: .ignored(typed: [])))
        #expect(engine.isInAltMode)
    }

    @Test func swallowedKeyAlsoSwallowsItsRepeatsAndKeyUp() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        _ = engine.type("O", at: 0.4)
        _ = engine.type("I", at: 0.5)

        // I is still held after the sequence fired: its auto-repeat must not type "iii" into the cell.
        #expect(engine.type("I", at: 1.0, isRepeat: true) == AltModeEngine.Result(swallow: true, event: nil))
        #expect(engine.handle(.keyUp(keyCode: keyCodes["I"]!), at: 1.1).swallow)
        // A fresh press afterwards is ordinary typing.
        #expect(engine.type("I", at: 1.2) == .pass)
        #expect(engine.handle(.keyUp(keyCode: keyCodes["I"]!), at: 1.3) == .pass)
    }

    @Test func repeatOrKeyUpOfAStillHeldSwallowedKeyVoidsATap() throws {
        // H O I fired; I is still held down when Option is tapped.
        for viaKeyUp in [false, true] {
            var engine = try makeEngine()
            _ = engine.tapOption(at: 0)
            _ = engine.type("H", at: 0.3)
            _ = engine.release("H", at: 0.32)
            _ = engine.type("O", at: 0.4)
            _ = engine.release("O", at: 0.42)
            #expect(engine.type("I", at: 0.5).event == .fired(sequence("H O I")))
            _ = engine.optionDown(at: 0.6)
            if viaKeyUp {
                #expect(engine.release("I", at: 0.65).swallow)
            } else {
                #expect(engine.type("I", at: 0.65, isRepeat: true) == swallowed)
            }
            #expect(engine.optionUp(at: 0.7) == .pass)
            #expect(!engine.isInAltMode, "viaKeyUp=\(viaKeyUp)")
        }
    }

    @Test func idleDeadlineIsTwoSecondsAfterTheLastAltModeEvent() throws {
        var engine = try makeEngine(idleTimeout: 2)
        #expect(engine.idleDeadline == nil)
        _ = engine.optionDown(at: 10)
        _ = engine.optionUp(at: 10.25)
        #expect(engine.idleDeadline == 12.25)
        _ = engine.type("H", at: 11.5)
        #expect(engine.idleDeadline == 13.5)
        // The timer and a late key use the same deadline.
        #expect(engine.expireIfIdle(at: 13.49) == nil)
        #expect(engine.expireIfIdle(at: 13.5) == .cancelled(.timeout))
        #expect(engine.idleDeadline == nil)
        #expect(engine.type("O", at: 13.51) == .pass)
    }

    @Test func modifierEventsAreNeverSwallowed() throws {
        var engine = try makeEngine()
        #expect(!engine.optionDown(at: 0).swallow)
        #expect(!engine.optionUp(at: 0.1).swallow)
        #expect(!engine.optionDown(at: 0.3).swallow)
        #expect(!engine.optionUp(at: 0.4).swallow)
    }
}

@Suite struct AltModeCancellation {
    @Test func escapeAtTheTopLevelCancels() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        let result = engine.handle(.keyDown(keyCode: KeyCode.escape, characters: "\u{1B}", isRepeat: false, modifiers: []), at: 0.3)
        #expect(result == AltModeEngine.Result(swallow: true, event: .cancelled(.escape)))
        #expect(engine.type("H", at: 0.5) == .pass)
    }

    @Test func escapeGoesBackOneLevelAtATime() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.2)
        _ = engine.type("O", at: 0.3)
        #expect(engine.press(KeyCode.escape, "\u{1B}", at: 0.4) == AltModeEngine.Result(swallow: true, event: .progressed(typed: ["H"], nextKeys: ["1", "O"])))
        #expect(engine.press(KeyCode.escape, "\u{1B}", at: 0.5) == AltModeEngine.Result(swallow: true, event: .entered(nextKeys: ["E", "H"])))
        #expect(engine.isInAltMode)
        #expect(engine.press(KeyCode.escape, "\u{1B}", at: 0.6) == AltModeEngine.Result(swallow: true, event: .cancelled(.escape)))
        #expect(!engine.isInAltMode)
        #expect(engine.type("H", at: 0.7) == .pass)
    }

    @Test func optionTapClosesFromAnyLevel() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.2)
        _ = engine.type("O", at: 0.3)
        #expect(engine.optionDown(at: 0.4).event == .cancelled(.optionTap))
        #expect(engine.optionUp(at: 0.45) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.type("I", at: 0.5) == .pass)
    }

    @Test func mouseClickCancelsAndPassesThrough() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        #expect(engine.handle(.mouseDown, at: 0.5) == AltModeEngine.Result(swallow: false, event: .cancelled(.mouseClick)))
        #expect(engine.type("O", at: 0.6) == .pass)
    }

    @Test func idleTimeoutCancelsViaTimer() throws {
        var engine = try makeEngine(idleTimeout: 2)
        _ = engine.tapOption(at: 0) // enters at 0.1
        #expect(engine.expireIfIdle(at: 1.5) == nil)
        #expect(engine.expireIfIdle(at: 2.2) == .cancelled(.timeout))
        #expect(!engine.isInAltMode)
        #expect(engine.type("H", at: 2.3) == .pass)
    }

    @Test func keyThatFindsAltModeStillOpenAfterTheTimeoutIsSwallowed() throws {
        // The idle timer has not run (busy main thread), so hints could still be showing:
        // H, O, a 2.1 s pause, then I must not type "i" into the cell.
        var engine = try makeEngine(idleTimeout: 2)
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        _ = engine.type("O", at: 0.5)
        #expect(engine.isInAltMode)
        #expect(engine.type("I", at: 2.6) == AltModeEngine.Result(swallow: true, event: .cancelled(.timeout)))
        #expect(!engine.isInAltMode)
        #expect(engine.type("I", at: 2.7, isRepeat: true).swallow)
        #expect(engine.release("I", at: 2.8).swallow)
        // The sequence did not fire and typing is normal again.
        #expect(engine.type("I", at: 3.0) == .pass)
    }

    @Test func keyAfterTheTimerCancelledIsNormalTyping() throws {
        var engine = try makeEngine(idleTimeout: 2)
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        #expect(engine.expireIfIdle(at: 2.4) == .cancelled(.timeout))
        #expect(!engine.isInAltMode)
        #expect(engine.type("O", at: 2.5) == .pass)
    }

    @Test func nonKeyInputAfterTheTimeoutReportsItAndPasses() throws {
        var engine = try makeEngine(idleTimeout: 2)
        _ = engine.tapOption(at: 0)
        #expect(engine.handle(.mouseDown, at: 5) == AltModeEngine.Result(swallow: false, event: .cancelled(.timeout)))
        #expect(engine.type("H", at: 5.1) == .pass)
    }

    @Test func eachKeyRestartsTheIdleClock() throws {
        var engine = try makeEngine(idleTimeout: 2)
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 1.5)
        #expect(engine.expireIfIdle(at: 3.0) == nil)
        #expect(engine.type("O", at: 3.0).swallow)
    }

    @Test func secondOptionTapCancelsAndDoesNotReenter() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        #expect(engine.optionDown(at: 0.5) == AltModeEngine.Result(swallow: false, event: .cancelled(.optionTap)))
        #expect(engine.optionUp(at: 0.6) == .pass)
        #expect(!engine.isInAltMode)

        // Once the cooldown has run out, another tap starts a fresh Alt mode.
        #expect(engine.tapOption(at: 2).event == .entered(nextKeys: ["E", "H"]))
    }

    @Test func commandOrControlCancelsAndLetsTheShortcutThrough() throws {
        for (keyCode, modifier) in [(UInt16(55), Modifiers.command), (59, .control)] {
            var engine = try makeEngine()
            _ = engine.tapOption(at: 0)
            let result = engine.handle(.flagsChanged(keyCode: keyCode, optionKeyPressed: false, modifiers: [modifier]), at: 0.3)
            #expect(result == AltModeEngine.Result(swallow: false, event: .cancelled(.modifier)))
            #expect(engine.type("V", at: 0.4, modifiers: [modifier]) == .pass)
            #expect(engine.type("H", at: 0.5) == .pass)

            // Same if the shortcut's key-down arrives without its modifier event having been seen.
            _ = engine.tapOption(at: 1)
            #expect(engine.type("V", at: 1.3, modifiers: [modifier]) == AltModeEngine.Result(swallow: false, event: .cancelled(.modifier)))
            #expect(engine.type("H", at: 1.4) == .pass)
        }
    }

    @Test func shiftDoesNotCancelAndShiftedLetterNeverReachesTheCell() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        #expect(engine.handle(.flagsChanged(keyCode: 56, optionKeyPressed: false, modifiers: [.shift]), at: 0.3) == .pass)
        #expect(engine.isInAltMode)
        let shiftedH = engine.handle(.keyDown(keyCode: keyCodes["H"]!, characters: "H", isRepeat: false, modifiers: []), at: 0.4)
        #expect(shiftedH == AltModeEngine.Result(swallow: true, event: .progressed(typed: ["H"], nextKeys: ["1", "O"])))
        #expect(engine.handle(.flagsChanged(keyCode: 56, optionKeyPressed: false, modifiers: []), at: 0.5) == .pass)
        #expect(engine.isInAltMode)

        // Shift+1 is "!", not a sequence key: ignored and swallowed, Alt mode stays open.
        _ = engine.handle(.flagsChanged(keyCode: 56, optionKeyPressed: false, modifiers: [.shift]), at: 0.6)
        let bang = engine.handle(.keyDown(keyCode: keyCodes["1"]!, characters: "!", isRepeat: false, modifiers: []), at: 0.7)
        #expect(bang == AltModeEngine.Result(swallow: true, event: .ignored(typed: ["H"])))
    }

    @Test func optionHeldAfterCancellingSwallowsKeysUntilReleased() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        #expect(engine.optionDown(at: 0.3).event == .cancelled(.optionTap))
        // Option+H would type a symbol into the cell.
        #expect(engine.type("H", at: 0.4) == AltModeEngine.Result(swallow: true, event: nil))
        #expect(engine.release("H", at: 0.45).swallow)
        #expect(engine.type("O", at: 0.6).swallow)
        #expect(engine.optionUp(at: 0.7) == .pass)
        #expect(!engine.isInAltMode)
        // Tapping Option is a deliberate close, as on Windows: typing is normal once released.
        #expect(engine.type("X", at: 0.8) == .pass)
        _ = engine.optionDown(at: 2)
        #expect(engine.type("V", at: 2.1, modifiers: [.option]) == .pass)
    }

    @Test func capsLockAndFnDoNotCancelAndLettersStaySwallowed() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        #expect(engine.handle(.flagsChanged(keyCode: 57, optionKeyPressed: false, modifiers: []), at: 0.2) == .pass) // Caps Lock
        #expect(engine.handle(.flagsChanged(keyCode: 63, optionKeyPressed: false, modifiers: [.function]), at: 0.3) == .pass) // Fn
        #expect(engine.isInAltMode)
        // With Caps Lock on the letter arrives upper-case.
        let h = engine.handle(.keyDown(keyCode: keyCodes["H"]!, characters: "H", isRepeat: false, modifiers: []), at: 0.4)
        #expect(h == AltModeEngine.Result(swallow: true, event: .progressed(typed: ["H"], nextKeys: ["1", "O"])))
    }

    @Test func modifierLikeKeyDownsDoNotCancelAndLettersStaySwallowed() throws {
        // Caps Lock, Fn and Globe should only send modifier events; if one ever arrives
        // as a key-down it must not end Alt mode and let the next letter into the cell.
        for keyCode in [UInt16(57), 63, 179] {
            var engine = try makeEngine()
            _ = engine.tapOption(at: 0)
            #expect(engine.handle(.keyDown(keyCode: keyCode, characters: "", isRepeat: false, modifiers: []), at: 0.2) == .pass)
            #expect(engine.handle(.keyUp(keyCode: keyCode), at: 0.25) == .pass)
            #expect(engine.isInAltMode)
            #expect(engine.type("H", at: 0.4) == AltModeEngine.Result(swallow: true, event: .progressed(typed: ["H"], nextKeys: ["1", "O"])))
        }
    }

    @Test func capsLockThenLetterNeverReachesTheCellWhateverElseCapsLockSends() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.handle(.flagsChanged(keyCode: 57, optionKeyPressed: false, modifiers: []), at: 0.2)
        // The system-defined event macOS may post alongside Caps Lock maps to no input at all.
        let capsLockDown = (4 << 16) | (0xA << 8)
        #expect(AltModeEngine.systemDefinedInput(subtype: 8, data1: capsLockDown) == nil)
        #expect(engine.isInAltMode)
        #expect(engine.handle(.keyDown(keyCode: keyCodes["H"]!, characters: "H", isRepeat: false, modifiers: []), at: 0.4).swallow)
    }

    @Test func onlyMediaKeyPressesCountAsSystemDefinedActivity() {
        func data1(key: Int, state: Int, isRepeat: Bool = false) -> Int { (key << 16) | (state << 8) | (isRepeat ? 1 : 0) }
        let down = 0xA, up = 0xB
        // Volume up/down, mute, brightness up/down, play, next, previous.
        for key in [0, 1, 7, 2, 3, 16, 17, 18] {
            #expect(AltModeEngine.systemDefinedInput(subtype: 8, data1: data1(key: key, state: down)) == .otherActivity, "key \(key)")
            #expect(AltModeEngine.systemDefinedInput(subtype: 8, data1: data1(key: key, state: up)) == nil, "key-up \(key)")
        }
        // A held media key repeating is still a press.
        #expect(AltModeEngine.systemDefinedInput(subtype: 8, data1: data1(key: 0, state: down, isRepeat: true)) == .otherActivity)
        // Caps Lock, Num Lock, Help, Power, and unknown keys.
        for key in [4, 10, 5, 6, 99] {
            #expect(AltModeEngine.systemDefinedInput(subtype: 8, data1: data1(key: key, state: down)) == nil, "key \(key)")
        }
        // Other subtypes (7 = mouse-button echo, 1 = power, 0) with the same payload.
        for subtype in [0, 1, 7, 9] {
            #expect(AltModeEngine.systemDefinedInput(subtype: subtype, data1: data1(key: 0, state: down)) == nil, "subtype \(subtype)")
        }
        #expect(AltModeEngine.systemDefinedInput(subtype: 8, data1: 0) == nil)
        #expect(AltModeEngine.systemDefinedInput(subtype: 8, data1: -1) == nil)
    }

    @Test func scrollMouseUpOrMediaKeyCancels() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        #expect(engine.handle(.otherActivity, at: 0.5) == AltModeEngine.Result(swallow: false, event: .cancelled(.otherInput)))
        #expect(engine.type("O", at: 0.6) == swallowed)
        #expect(engine.type("O", at: 1.4) == .pass)
    }

    @Test func heldKeyRepeatIsNotASequenceLetter() throws {
        var engine = try makeEngine()
        // H is held down (its key-down went to Excel), then Option is tapped between repeats.
        #expect(engine.type("H", at: 0) == .pass)
        _ = engine.tapOption(at: 0.1)
        #expect(engine.isInAltMode)
        #expect(engine.type("H", at: 0.5, isRepeat: true) == AltModeEngine.Result(swallow: false, event: .cancelled(.heldKey)))
        #expect(!engine.isInAltMode)
        // Excel keeps a matched down/up pair.
        #expect(engine.type("H", at: 0.6, isRepeat: true) == .pass)
        #expect(engine.release("H", at: 0.7) == .pass)
        #expect(engine.type("O", at: 0.8) == swallowed)
        #expect(engine.type("O", at: 1.4) == .pass)
    }

    @Test func swallowedKeyStaysSwallowedAcrossAReset() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        // The system disabled and re-enabled the tap while H is still held.
        #expect(engine.tapInterrupted(at: 0.5) == .cancelled(.tapInterrupted))
        #expect(engine.type("H", at: 0.9, isRepeat: true) == AltModeEngine.Result(swallow: true, event: nil))
        #expect(engine.release("H", at: 1.0).swallow)
        #expect(engine.type("H", at: 1.3) == .pass)
    }

    @Test func appSwitchCancels() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        #expect(engine.setExcelFrontmost(false) == .cancelled(.appSwitch))
        #expect(engine.type("O", at: 0.5) == .pass)

        // Coming back to Excel does not resume the old sequence.
        #expect(engine.setExcelFrontmost(true) == nil)
        #expect(engine.type("O", at: 0.7) == .pass)
    }

    @Test func pausingCancels() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        #expect(engine.setPaused(true) == .cancelled(.paused))
        #expect(!engine.isInAltMode)
    }

    @Test func tapInterruptionCancelsAndTheNextLetterStaysOutOfTheCell() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        #expect(engine.tapInterrupted(at: 0.2) == .cancelled(.tapInterrupted))
        #expect(!engine.isInAltMode)
        #expect(engine.type("H", at: 0.3) == swallowed)
        #expect(engine.type("H", at: 1.0) == .pass)
    }

    @Test func tapInterruptionOutsideAltModeLeavesTypingAlone() throws {
        var engine = try makeEngine()
        #expect(engine.tapInterrupted(at: 0.2) == nil)
        #expect(engine.type("H", at: 0.3) == .pass)
    }
}

/// After any exit from Alt mode the user did not clearly intend, the next keys are swallowed.
@Suite struct Cooldown {
    /// Each returns an engine that has just left Alt mode at about t = 0.5 by that cause.
    private static let unintendedExits: [(name: String, exit: @Sendable (inout AltModeEngine) -> AltEvent?)] = [
        ("scroll / mouse-up / media key", { $0.handle(.otherActivity, at: 0.5).event }),
        ("held-key repeat", { $0.type("A", at: 0.5, isRepeat: true).event }),
        ("tap switched off by the system", { $0.tapInterrupted(at: 0.5) }),
    ]

    private func engineInAltMode() throws -> AltModeEngine {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        _ = engine.release("H", at: 0.35)
        return engine
    }

    @Test func unintendedExitSwallowsTheNextKeysThenEndsOnItsOwn() throws {
        for (name, exit) in Self.unintendedExits {
            var engine = try engineInAltMode()
            guard case .cancelled = exit(&engine) else {
                Issue.record("\(name): did not cancel")
                continue
            }
            #expect(!engine.isInAltMode, "\(name)")
            // Immediately after: letters, digits, shifted letters, punctuation and Delete all stay out of the cell.
            #expect(engine.type("O", at: 0.55) == swallowed, "\(name)")
            #expect(engine.type("O", at: 0.6, isRepeat: true) == swallowed, "\(name)")
            #expect(engine.release("O", at: 0.65).swallow, "\(name)")
            #expect(engine.type("1", at: 0.7) == swallowed, "\(name)")
            #expect(engine.press(keyCodes["I"]!, "I", at: 0.8) == swallowed, "\(name)")
            #expect(engine.press(41, ";", at: 0.9) == swallowed, "\(name)")
            #expect(engine.press(deleteKey, "\u{7F}", at: 1.0) == swallowed, "\(name)")
            #expect(engine.release("1", at: 1.05).swallow, "\(name)")
            // Hard bound: 0.75 s after the exit it is over, with no further input needed.
            #expect(engine.type("O", at: 1.3) == .pass, "\(name)")
            #expect(engine.release("O", at: 1.35) == .pass, "\(name)")
        }
    }

    @Test func cooldownNeverSwallowsModifiersShortcutsOrHeldKeys() throws {
        for (name, exit) in Self.unintendedExits {
            var engine = try engineInAltMode()
            // V is held from before the exit; its key-down already reached Excel.
            _ = exit(&engine)
            #expect(!engine.handle(.flagsChanged(keyCode: 56, optionKeyPressed: false, modifiers: [.shift]), at: 0.55).swallow, "\(name)")
            #expect(!engine.handle(.flagsChanged(keyCode: 56, optionKeyPressed: false, modifiers: []), at: 0.56).swallow, "\(name)")
            #expect(engine.type("V", at: 0.57, isRepeat: true) == .pass, "\(name)")
            #expect(engine.release("V", at: 0.58) == .pass, "\(name)")
            #expect(engine.press(57, at: 0.59) == .pass, "\(name)") // Caps Lock as a key-down
            #expect(engine.type("O", at: 0.6) == swallowed, "\(name): still cooling down")
            #expect(engine.type("V", at: 0.65, modifiers: [.command]) == .pass, "\(name)")
            // A shortcut is a clear "I'm done": the cooldown is over.
            #expect(engine.type("E", at: 0.7) == .pass, "\(name)")
        }
    }

    @Test func escEndsTheCooldownAndIsNotPassedToExcel() throws {
        // Excel must not see this Esc: it would, for example, drop a pending copy.
        for (name, exit) in Self.unintendedExits {
            var engine = try engineInAltMode()
            _ = exit(&engine)
            #expect(engine.press(KeyCode.escape, "\u{1B}", at: 0.6) == swallowed, "\(name)")
            #expect(engine.handle(.keyDown(keyCode: KeyCode.escape, characters: "\u{1B}", isRepeat: true, modifiers: []), at: 0.62) == swallowed, "\(name)")
            #expect(engine.handle(.keyUp(keyCode: KeyCode.escape), at: 0.63).swallow, "\(name)")
            #expect(engine.type("O", at: 0.65) == .pass, "\(name)")
        }
    }

    @Test func escWhileOptionIsStillHeldIsSwallowedAndEndsTheCooldown() throws {
        var engine = try engineInAltMode()
        _ = engine.optionDown(at: 0.5)
        #expect(engine.handle(.keyDown(keyCode: KeyCode.escape, characters: "\u{1B}", isRepeat: false, modifiers: [.option]), at: 0.6) == swallowed)
        #expect(engine.optionUp(at: 0.7) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.type("O", at: 0.75) == .pass)
    }

    @Test func clickWhileOptionIsStillHeldEndsTheCooldown() throws {
        var engine = try engineInAltMode()
        #expect(engine.optionDown(at: 0.5).event == .cancelled(.optionTap))
        #expect(engine.type("O", at: 0.55, modifiers: [.option]) == swallowed)
        _ = engine.release("O", at: 0.58)
        #expect(engine.handle(.mouseDown, at: 0.6) == .pass)
        // Option is still down: this is now ordinary Option+key.
        #expect(engine.type("V", at: 0.65, modifiers: [.option]) == .pass)
        // Releasing that Option is not a lone tap, and typing is normal at once.
        #expect(engine.optionUp(at: 0.7) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.type("O", at: 0.72) == .pass)
    }

    @Test func clickThenQuickOptionReleaseIsNotATap() throws {
        var engine = try engineInAltMode()
        _ = engine.optionDown(at: 0.5)
        _ = engine.handle(.mouseDown, at: 0.55)
        #expect(engine.optionUp(at: 0.6) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.type("H", at: 0.65) == .pass)
    }

    @Test func releasingOptionLateLeavesTypingNormal() throws {
        var engine = try engineInAltMode()
        _ = engine.optionDown(at: 0.5)
        #expect(engine.optionUp(at: 3.4) == .pass)
        #expect(engine.type("O", at: 3.6) == .pass)
    }

    @Test func releasingOptionAfterTheHoldCapLeavesTypingNormal() throws {
        var engine = try engineInAltMode()
        _ = engine.optionDown(at: 0.5)
        #expect(engine.optionUp(at: 3.6) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.type("O", at: 3.65) == .pass)
    }

    @Test func mouseClickEndsTheCooldown() throws {
        var engine = try engineInAltMode()
        _ = engine.handle(.otherActivity, at: 0.5)
        #expect(engine.handle(.mouseDown, at: 0.6) == .pass)
        #expect(engine.type("O", at: 0.65) == .pass)
    }

    @Test func resetPauseAndAppSwitchClearTheCooldown() throws {
        var afterReset = try engineInAltMode()
        _ = afterReset.handle(.otherActivity, at: 0.5)
        #expect(afterReset.tapInterrupted(at: 0.55) == nil)
        #expect(afterReset.type("O", at: 0.6) == .pass)

        var afterPause = try engineInAltMode()
        _ = afterPause.handle(.otherActivity, at: 0.5)
        _ = afterPause.setPaused(true)
        _ = afterPause.setPaused(false)
        #expect(afterPause.type("O", at: 0.6) == .pass)

        var afterSwitch = try engineInAltMode()
        _ = afterSwitch.handle(.otherActivity, at: 0.5)
        _ = afterSwitch.setExcelFrontmost(false)
        _ = afterSwitch.setExcelFrontmost(true)
        #expect(afterSwitch.type("O", at: 0.6) == .pass)
    }

    @Test func intendedExitsDoNotStartACooldown() throws {
        let intended: [(String, (inout AltModeEngine) -> AltEvent?)] = [
            ("Esc", { engine in
                _ = engine.press(KeyCode.escape, "\u{1B}", at: 0.45) // back to the top level
                return engine.press(KeyCode.escape, "\u{1B}", at: 0.5).event
            }),
            ("mouse click", { $0.handle(.mouseDown, at: 0.5).event }),
            ("Cmd", { $0.handle(.flagsChanged(keyCode: 55, optionKeyPressed: false, modifiers: [.command]), at: 0.5).event }),
            ("Ctrl", { $0.handle(.flagsChanged(keyCode: 59, optionKeyPressed: false, modifiers: [.control]), at: 0.5).event }),
            ("app switch", { engine in
                let event = engine.setExcelFrontmost(false)
                _ = engine.setExcelFrontmost(true)
                return event
            }),
            ("pause", { engine in
                let event = engine.setPaused(true)
                _ = engine.setPaused(false)
                return event
            }),
            ("Option tap", { engine in
                let event = engine.optionDown(at: 0.45).event
                _ = engine.optionUp(at: 0.5)
                return event
            }),
        ]
        for (name, exit) in intended {
            var engine = try engineInAltMode()
            guard case .cancelled = exit(&engine) else {
                Issue.record("\(name): did not cancel")
                continue
            }
            // Cmd/Ctrl are released again before typing.
            _ = engine.handle(.flagsChanged(keyCode: 55, optionKeyPressed: false, modifiers: []), at: 2.55)
            #expect(engine.type("O", at: 2.6) == .pass, "\(name)")
        }
    }

    @Test func completedSequenceDoesNotStartACooldown() throws {
        var engine = try engineInAltMode()
        _ = engine.type("O", at: 0.4)
        #expect(engine.type("I", at: 0.5).event == .fired(sequence("H O I")))
        _ = engine.release("I", at: 0.55)
        #expect(engine.type("X", at: 0.6) == .pass)
    }

    @Test func optionTapDuringTheCooldownDoesNotArmOrShortenIt() throws {
        for (name, exit) in Self.unintendedExits {
            var engine = try engineInAltMode()
            _ = exit(&engine) // cooldown runs to 1.25
            #expect(engine.optionDown(at: 0.6) == .pass, "\(name)")
            #expect(engine.optionUp(at: 0.7) == .pass, "\(name)")
            #expect(!engine.isInAltMode, "\(name)")
            #expect(engine.type("E", at: 0.8) == swallowed, "\(name)")
            _ = engine.release("E", at: 0.85)
            #expect(engine.type("E", at: 1.2) == swallowed, "\(name)")
            _ = engine.release("E", at: 1.22)
            #expect(engine.type("E", at: 1.3) == .pass, "\(name)")
            _ = engine.release("E", at: 1.35)
            // Once it has run out, a tap arms as usual.
            #expect(engine.tapOption(at: 1.4).event == .entered(nextKeys: ["E", "H"]), "\(name)")
        }
    }

    @Test func failedOptionTapDuringTheCooldownDoesNotShortenItEither() throws {
        var engine = try engineInAltMode()
        _ = engine.handle(.otherActivity, at: 0.5)
        // Option held with a key, held too long, and with a scroll: none of it ends the wait.
        _ = engine.optionDown(at: 0.6)
        #expect(engine.type("O", at: 0.65, modifiers: [.option]) == swallowed)
        _ = engine.release("O", at: 0.68)
        #expect(engine.handle(.otherActivity, at: 0.7) == .pass)
        _ = engine.optionUp(at: 1.1)
        #expect(engine.type("O", at: 1.2) == swallowed)
        _ = engine.release("O", at: 1.22)
        #expect(engine.type("O", at: 1.3) == .pass)
    }

    @Test func optionStillHeldWhenTheCooldownRunsOutIsNotATap() throws {
        var engine = try engineInAltMode()
        _ = engine.handle(.otherActivity, at: 0.5)
        _ = engine.optionDown(at: 1.2)
        #expect(engine.optionUp(at: 1.3) == .pass) // cooldown ended at 1.25, but the press was not seen from idle
        #expect(!engine.isInAltMode)
    }

    @Test func holdingOptionAfterCancellingIsBounded() throws {
        var engine = try engineInAltMode()
        _ = engine.optionDown(at: 0.5)
        // Still held: Option+letter stays out of the cell...
        #expect(engine.type("O", at: 2.0, modifiers: [.option]) == swallowed)
        _ = engine.release("O", at: 2.1)
        // ...but not forever: after 3 s the engine lets go even if the release was never seen.
        #expect(engine.type("O", at: 3.6, modifiers: [.option]) == .pass)
    }

    @Test func cooldownStateNeverOutlivesItsBoundWhateverIsTyped() throws {
        var engine = try engineInAltMode()
        _ = engine.handle(.otherActivity, at: 0.5)
        // Hammering keys during the cooldown does not extend it.
        var time = 0.55
        while time < 1.2 {
            #expect(engine.type("O", at: time).swallow)
            _ = engine.release("O", at: time + 0.01)
            time += 0.05
        }
        #expect(engine.type("O", at: 1.3) == .pass)
    }
}

/// When interception stops while a swallowed key is still held, only that key is still handled.
/// While a fired sequence's action is still running in Excel, fresh key presses must not get there first.
@Suite struct ActionHold {
    private let downArrow: UInt16 = 125

    private func engine() throws -> AltModeEngine {
        let menu = SequenceAction(type: "menu", menu: ["Edit", "Clear", "Contents"])
        let table = try SequenceTable(sequences: [
            KeySequence(keys: ["E", "A"], name: "runs", action: menu, enabled: true),
            KeySequence(keys: ["E", "S"], name: "off", action: menu, enabled: false, reason: "untested"),
            KeySequence(keys: ["E", "V"], name: "log only", action: SequenceAction(type: "log"), enabled: true),
            KeySequence(keys: ["E", "X"], name: "no Mac equivalent", action: SequenceAction(type: "none"), enabled: false, reason: "none"),
        ])
        var engine = AltModeEngine(table: table)
        _ = engine.setExcelFrontmost(true)
        return engine
    }

    /// Fires "E A" with its last key at 0.3.
    private func holding() throws -> AltModeEngine {
        var engine = try engine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("E", at: 0.2)
        _ = engine.release("E", at: 0.25)
        let fired = engine.type("A", at: 0.3)
        #expect(fired == AltModeEngine.Result(swallow: true, event: .fired(engine.table.sequences[0])))
        #expect(engine.isHoldingForAction)
        _ = engine.release("A", at: 0.35)
        return engine
    }

    @Test func keysTypedWhileTheActionRunsAreSwallowedNotKeptForLater() throws {
        var engine = try holding()
        #expect(engine.press(downArrow, at: 0.4) == swallowed)
        #expect(engine.handle(.keyDown(keyCode: downArrow, characters: "", isRepeat: true, modifiers: []), at: 0.5) == swallowed)
        #expect(engine.handle(.keyUp(keyCode: downArrow), at: 0.6) == swallowed)
        #expect(engine.type("X", at: 0.7) == swallowed)
        #expect(engine.isHoldingForAction)
        engine.actionFinished(engine.heldAction?.token ?? 0)
        // Nothing is replayed: the next key is simply ordinary typing again.
        #expect(!engine.isHoldingForAction)
        #expect(engine.press(downArrow, at: 0.8) == .pass)
        #expect(engine.type("H", at: 0.9) == .pass)
    }

    @Test func theHoldEndsWhenTheAppReportsTheActionFinishedWhetherItWorkedOrNot() throws {
        var engine = try holding()
        engine.actionFinished(engine.heldAction?.token ?? 0)
        #expect(engine.press(downArrow, at: 0.31) == .pass)
    }

    @Test func aKeyStillDownWhenTheActionFinishesStaysSwallowedUntilReleased() throws {
        var engine = try holding()
        #expect(engine.press(downArrow, at: 0.4) == swallowed)
        engine.actionFinished(engine.heldAction?.token ?? 0)
        #expect(engine.handle(.keyDown(keyCode: downArrow, characters: "", isRepeat: true, modifiers: []), at: 0.5) == swallowed)
        #expect(engine.type("H", at: 0.55) == .pass)
        #expect(engine.handle(.keyUp(keyCode: downArrow), at: 0.6) == swallowed)
        #expect(engine.press(downArrow, at: 0.7) == .pass)
    }

    @Test func theHoldEndsByTimeEvenIfTheAppNeverReports() throws {
        var engine = try holding()
        #expect(engine.actionHoldLimit == 2)
        #expect(engine.type("H", at: 2.29) == swallowed)
        _ = engine.release("H", at: 2.295)
        #expect(engine.type("H", at: 2.3) == .pass)
        #expect(!engine.isHoldingForAction)
    }

    @Test func theHoldNeverOutlivesItsLimitWhateverIsTyped() throws {
        var engine = try holding()
        var time = 0.4
        while time < 2.3 {
            #expect(engine.type("X", at: time) == swallowed)
            _ = engine.release("X", at: time + 0.01)
            #expect(engine.handle(.otherActivity, at: time + 0.02) == .pass)
            time += 0.1
        }
        #expect(engine.type("X", at: 2.31) == .pass)
    }

    @Test func modifierEventsAreNeverSwallowedAndAnOptionTapDoesNotStartAltMode() throws {
        var engine = try holding()
        let shift = engine.handle(.flagsChanged(keyCode: 56, optionKeyPressed: false, modifiers: [.shift]), at: 0.4)
        #expect(shift == .pass)
        _ = engine.handle(.flagsChanged(keyCode: 56, optionKeyPressed: false, modifiers: []), at: 0.45)
        #expect(engine.optionDown(at: 0.5) == .pass)
        #expect(engine.optionUp(at: 0.6) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.isHoldingForAction)
        #expect(engine.type("E", at: 0.7) == swallowed)
        // Caps Lock, Fn and Globe type nothing, so they pass even as key-downs.
        #expect(engine.press(57, at: 0.75) == .pass)
        #expect(engine.isHoldingForAction)
    }

    @Test func optionHeldWhenTheHoldEndsIsNotATap() throws {
        var engine = try holding()
        _ = engine.optionDown(at: 0.5)
        engine.actionFinished(engine.heldAction?.token ?? 0)
        #expect(engine.optionUp(at: 0.6) == .pass)
        #expect(!engine.isInAltMode)
        // A whole tap after the hold works as always.
        _ = engine.tapOption(at: 1)
        #expect(engine.isInAltMode)
    }

    @Test func escEndsTheHoldAndIsNotPassedToExcel() throws {
        var engine = try holding()
        #expect(engine.press(KeyCode.escape, at: 0.4) == swallowed)
        #expect(!engine.isHoldingForAction)
        #expect(engine.handle(.keyUp(keyCode: KeyCode.escape), at: 0.45) == swallowed)
        #expect(engine.type("H", at: 0.5) == .pass)
    }

    @Test func shortcutsAreHeldBackTooAndDoNotEndTheHold() throws {
        var engine = try holding()
        #expect(engine.type("V", at: 0.4, modifiers: [.command]) == swallowed)
        #expect(engine.isHoldingForAction)
        _ = engine.release("V", at: 0.45)
        engine.actionFinished(engine.heldAction?.token ?? 0)
        #expect(engine.type("V", at: 0.5, modifiers: [.command]) == .pass)
    }

    @Test func aClickPassesAndDoesNotEndTheHold() throws {
        var engine = try holding()
        #expect(engine.handle(.mouseDown, at: 0.4) == .pass)
        #expect(engine.isHoldingForAction)
        #expect(engine.type("H", at: 0.5) == swallowed)
    }

    @Test func pauseAppSwitchAndTapInterruptionClearTheHold() throws {
        var paused = try holding()
        #expect(paused.setPaused(true) == nil)
        _ = paused.setPaused(false)
        #expect(!paused.isHoldingForAction)
        #expect(paused.type("H", at: 0.5) == .pass)

        var switched = try holding()
        #expect(switched.setExcelFrontmost(false) == nil)
        _ = switched.setExcelFrontmost(true)
        #expect(!switched.isHoldingForAction)
        #expect(switched.type("H", at: 0.5) == .pass)

        var interrupted = try holding()
        #expect(interrupted.tapInterrupted(at: 0.4) == nil)
        #expect(!interrupted.isHoldingForAction)
        #expect(interrupted.type("H", at: 0.5) == .pass)
    }

    @Test func sequencesThatRunNothingDoNotHold() throws {
        for (last, name) in [("S", "off"), ("V", "log only"), ("X", "no Mac equivalent")] {
            var engine = try engine()
            _ = engine.tapOption(at: 0)
            _ = engine.type("E", at: 0.2)
            let fired = engine.type(last, at: 0.3)
            #expect(fired.swallow)
            if case .fired(let sequence)? = fired.event { #expect(sequence.name == name) } else { Issue.record("\(name) did not fire") }
            #expect(!engine.isHoldingForAction, "\(name) must not hold")
            _ = engine.release(last, at: 0.35)
            #expect(engine.type("H", at: 0.4) == .pass)
        }
    }

    @Test func reportingAFinishedActionOutsideAHoldChangesNothing() throws {
        var engine = try engine()
        engine.actionFinished(engine.heldAction?.token ?? 0)
        _ = engine.tapOption(at: 0)
        engine.actionFinished(engine.heldAction?.token ?? 0)
        #expect(engine.isInAltMode)
        #expect(engine.type("E", at: 0.2).swallow)
        #expect(engine.isInAltMode)
    }

    // A key held since before the Option tap: Excel has its key-down, so its repeats
    // normally pass. Not while an action is landing.

    private func repeatOfDownArrow(_ engine: inout AltModeEngine, at time: Double) -> AltModeEngine.Result {
        engine.handle(.keyDown(keyCode: downArrow, characters: "", isRepeat: true, modifiers: []), at: time)
    }

    @Test func repeatsOfAKeyHeldSinceBeforeTheTapAreSwallowedDuringTheHoldAndItsKeyUpStillPasses() throws {
        var engine = try engine()
        #expect(engine.press(downArrow, at: -0.1) == .pass)
        _ = engine.tapOption(at: 0)
        _ = engine.type("E", at: 0.1)
        _ = engine.release("E", at: 0.12)
        #expect(engine.type("A", at: 0.15).swallow)
        _ = engine.release("A", at: 0.17)
        #expect(engine.isHoldingForAction)
        // The first repeat arrives only now, with the action still running.
        #expect(repeatOfDownArrow(&engine, at: 0.2) == swallowed)
        #expect(repeatOfDownArrow(&engine, at: 0.25) == swallowed)
        #expect(engine.isHoldingForAction)
        // Excel has the key-down, so it must get the key-up.
        #expect(engine.handle(.keyUp(keyCode: downArrow), at: 0.3) == .pass)
        #expect(engine.isHoldingForAction)
    }

    @Test func thoseRepeatsPassAgainOnceTheActionHasFinished() throws {
        var engine = try engine()
        _ = engine.press(downArrow, at: -0.1)
        _ = engine.tapOption(at: 0)
        _ = engine.type("E", at: 0.1)
        _ = engine.type("A", at: 0.15)
        #expect(repeatOfDownArrow(&engine, at: 0.2) == swallowed)
        engine.actionFinished(engine.heldAction?.token ?? 0)
        #expect(repeatOfDownArrow(&engine, at: 0.3) == .pass)
        #expect(engine.handle(.keyUp(keyCode: downArrow), at: 0.4) == .pass)
    }

    /// The documented rule for the same repeat arriving before the sequence is complete:
    /// Alt mode is cancelled (nothing runs), the repeat passes, and the cooldown follows.
    @Test func theSameRepeatMidSequenceCancelsAltModeSoNothingRuns() throws {
        var engine = try engine()
        _ = engine.press(downArrow, at: -0.1)
        _ = engine.tapOption(at: 0)
        _ = engine.type("E", at: 0.1)
        _ = engine.release("E", at: 0.12)
        #expect(repeatOfDownArrow(&engine, at: 0.2) == AltModeEngine.Result(swallow: false, event: .cancelled(.heldKey)))
        #expect(!engine.isInAltMode)
        // The rest of the sequence is swallowed by the cooldown and fires nothing.
        #expect(engine.type("A", at: 0.25) == swallowed)
        #expect(!engine.isHoldingForAction)
        #expect(engine.handle(.keyUp(keyCode: downArrow), at: 0.3) == .pass)
    }

    @Test func theLastSequenceLetterHeldDownStaysSwallowedThroughAndPastTheHold() throws {
        var engine = try engine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("E", at: 0.2)
        _ = engine.release("E", at: 0.25)
        #expect(engine.type("A", at: 0.3).swallow)
        var time = 0.8
        while time < 3 {
            #expect(engine.type("A", at: time, isRepeat: true) == swallowed, "repeat at \(time)")
            time += 0.1
        }
        #expect(!engine.isHoldingForAction)
        #expect(engine.release("A", at: 3.05) == swallowed)
        #expect(engine.type("A", at: 3.1) == .pass)
    }

    @Test func aKeyPressedDuringTheHoldAndStillDownWhenTheLimitEndsItStaysSwallowedUntilReleased() throws {
        var engine = try holding()
        #expect(engine.press(downArrow, at: 2.0) == swallowed)
        #expect(repeatOfDownArrow(&engine, at: 2.5) == swallowed)
        #expect(!engine.isHoldingForAction)
        #expect(engine.type("H", at: 2.6) == .pass)
        #expect(engine.handle(.keyUp(keyCode: downArrow), at: 2.7) == swallowed)
        #expect(engine.press(downArrow, at: 2.8) == .pass)
    }

    @Test func anOptionTapRightAfterTheHoldStartsAltModeAsUsual() throws {
        var finished = try holding()
        finished.actionFinished(finished.heldAction?.token ?? 0)
        _ = finished.tapOption(at: 0.4)
        #expect(finished.isInAltMode)

        var timedOut = try holding()
        _ = timedOut.tapOption(at: 2.31)
        #expect(timedOut.isInAltMode)
        #expect(timedOut.heldAction == nil)
    }

    @Test func theHoldIsNotFollowedByACooldownAndDoesNotStartTheIdleTimeout() throws {
        var engine = try holding()
        #expect(engine.idleDeadline == nil)
        #expect(engine.expireIfIdle(at: 5) == nil)
        engine.actionFinished(engine.heldAction?.token ?? 0)
        #expect(engine.type("H", at: 0.36) == .pass)
    }

    // Each firing has its own token; only that action's end releases the keys.

    @Test func aLateReportFromAnEarlierActionDoesNotEndTheHoldOfANewerOne() throws {
        var engine = try holding()
        let first = try #require(engine.heldAction)
        #expect(first.firedAt == 0.3)
        // The first hold runs out with its action still going; a second sequence fires.
        _ = engine.tapOption(at: 2.4)
        _ = engine.type("E", at: 2.5)
        _ = engine.release("E", at: 2.52)
        #expect(engine.type("A", at: 2.6).swallow)
        _ = engine.release("A", at: 2.62)
        let second = try #require(engine.heldAction)
        #expect(second.token != first.token)
        engine.actionFinished(first.token)
        #expect(engine.isHoldingForAction)
        #expect(engine.type("X", at: 2.7) == swallowed)
        engine.actionFinished(second.token)
        #expect(!engine.isHoldingForAction)
    }

    @Test func onceEscOrTheLimitHasEndedTheHoldItsActionMayNoLongerPress() throws {
        var engine = try holding()
        let action = try #require(engine.heldAction)
        let limit = engine.actionHoldLimit
        #expect(ActionTiming.mayPress(action, held: engine.heldAction, now: 0.5, holdLimit: limit))
        _ = engine.press(KeyCode.escape, at: 0.6)
        #expect(engine.heldAction == nil)
        #expect(!ActionTiming.mayPress(action, held: engine.heldAction, now: 0.7, holdLimit: limit))

        // By time: even before any key shows the engine that the limit has passed.
        var silent = try holding()
        let other = try #require(silent.heldAction)
        #expect(!ActionTiming.mayPress(other, held: silent.heldAction, now: 0.3 + limit - ActionTiming.margin, holdLimit: limit))
        #expect(silent.type("H", at: 2.31) == .pass)
        #expect(!ActionTiming.mayPress(other, held: silent.heldAction, now: 0.5, holdLimit: limit))
    }

    @Test func theHoldCanBeStretchedForCleaningUpButOnlyByItsOwnActionAndOnlySoFar() throws {
        var engine = try holding()
        let action = try #require(engine.heldAction)
        let byAnother = engine.prolongActionHold(action.token + 1), byItsOwn = engine.prolongActionHold(action.token)
        #expect(!byAnother)
        #expect(byItsOwn)
        #expect(engine.type("H", at: 3) == swallowed)
        _ = engine.release("H", at: 3.01)
        #expect(engine.type("H", at: 0.3 + engine.actionCleanupLimit - 0.01) == swallowed)
        _ = engine.release("H", at: 0.3 + engine.actionCleanupLimit)
        #expect(engine.type("H", at: 0.3 + engine.actionCleanupLimit + 0.01) == .pass)

        // Not once it is over: Esc means the user wants the keyboard back.
        var ended = try holding()
        let token = try #require(ended.heldAction).token
        _ = ended.press(KeyCode.escape, at: 0.5)
        let afterEsc = ended.prolongActionHold(token)
        #expect(!afterEsc)
        #expect(!ended.isHoldingForAction)
    }

    @Test func theEventTapIsNotKeptOnByAHoldAfterLeavingExcel() throws {
        var engine = try holding()
        _ = engine.setExcelFrontmost(false)
        #expect(!engine.wantsEvents(at: 0.5))
    }
}

@Suite struct HeldKeyDrain {
    private func engineHoldingSwallowedH() throws -> AltModeEngine {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        #expect(engine.type("H", at: 0.3).swallow)
        return engine
    }

    @Test func tapIsWantedOnlyWhileInterceptingOrDraining() throws {
        var engine = try makeEngine(excelFrontmost: false)
        #expect(!engine.wantsEvents(at: 0))
        _ = engine.setExcelFrontmost(true)
        #expect(engine.wantsEvents(at: 0))
        _ = engine.setPaused(true)
        #expect(!engine.wantsEvents(at: 0))
    }

    @Test func pausingWithASwallowedKeyHeldKeepsSwallowingOnlyThatKey() throws {
        var engine = try engineHoldingSwallowedH()
        _ = engine.setPaused(true)
        #expect(!engine.isIntercepting)
        #expect(engine.wantsEvents(at: 0.4))

        #expect(engine.type("H", at: 0.5, isRepeat: true) == swallowed)
        #expect(engine.type("H", at: 0.6, isRepeat: true) == swallowed)
        // Nothing else is touched while paused: no taps, no other keys, no clicks.
        #expect(engine.optionDown(at: 0.62) == .pass)
        #expect(engine.optionUp(at: 0.64) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.type("O", at: 0.66) == .pass)
        #expect(engine.release("O", at: 0.68) == .pass)
        #expect(engine.handle(.mouseDown, at: 0.7) == .pass)
        #expect(engine.wantsEvents(at: 0.7))

        #expect(engine.release("H", at: 0.8).swallow)
        // Drained: the tap can go off, and H is an ordinary key again.
        #expect(!engine.wantsEvents(at: 0.8))
        #expect(engine.type("H", at: 0.9) == .pass)
    }

    @Test func leavingExcelWithASwallowedKeyHeldDrainsItToo() throws {
        var engine = try engineHoldingSwallowedH()
        _ = engine.setExcelFrontmost(false)
        #expect(engine.wantsEvents(at: 0.4))
        #expect(engine.type("H", at: 0.5, isRepeat: true) == swallowed)
        #expect(engine.release("H", at: 0.6).swallow)
        #expect(!engine.wantsEvents(at: 0.6))
    }

    @Test func drainIsBoundedIfTheKeyUpNeverArrives() throws {
        var engine = try engineHoldingSwallowedH()
        _ = engine.setPaused(true)
        #expect(engine.wantsEvents(at: 3.2))
        // 3 s without a repeat or key-up from H: stop waiting for it.
        #expect(!engine.wantsEvents(at: 3.4))
        #expect(engine.type("H", at: 3.5, isRepeat: true) == .pass)
    }

    @Test func aKeyStillRepeatingKeepsTheDrainAliveUntilItIsReleased() throws {
        var engine = try engineHoldingSwallowedH()
        _ = engine.setPaused(true)
        var time = 0.4
        while time < 6 {
            #expect(engine.type("H", at: time, isRepeat: true) == swallowed)
            time += 0.1
        }
        #expect(engine.wantsEvents(at: time))
        #expect(engine.release("H", at: time).swallow)
        #expect(!engine.wantsEvents(at: time))
    }

    @Test func freshPressOfADrainingKeyIsOrdinaryTyping() throws {
        var engine = try engineHoldingSwallowedH()
        _ = engine.setPaused(true)
        // The key-up was missed; H is pressed again.
        #expect(engine.type("H", at: 1.0) == .pass)
        #expect(!engine.wantsEvents(at: 1.0))
        #expect(engine.release("H", at: 1.1) == .pass)
    }
}

@Suite struct Gating {
    private func everythingPasses(_ engine: inout AltModeEngine) {
        #expect(engine.optionDown(at: 0) == .pass)
        #expect(engine.optionUp(at: 0.1) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.type("H", at: 0.3) == .pass)
        #expect(engine.type("O", at: 0.4) == .pass)
        #expect(engine.type("I", at: 0.5) == .pass)
        #expect(engine.handle(.keyUp(keyCode: keyCodes["I"]!), at: 0.6) == .pass)
        #expect(engine.handle(.mouseDown, at: 0.7) == .pass)
    }

    @Test func nothingInterceptedWhenExcelIsNotFrontmost() throws {
        var engine = try makeEngine(excelFrontmost: false)
        #expect(!engine.isIntercepting)
        everythingPasses(&engine)
    }

    @Test func nothingInterceptedWhenPaused() throws {
        var engine = try makeEngine()
        _ = engine.setPaused(true)
        #expect(!engine.isIntercepting)
        everythingPasses(&engine)
    }

    @Test func nothingInterceptedWithoutUsableSequences() throws {
        var engine = AltModeEngine(table: .empty)
        _ = engine.setExcelFrontmost(true)
        #expect(!engine.isIntercepting)
        everythingPasses(&engine)
    }

    @Test func bothOptionsHeldWhileSwitchingIntoExcelIsNotATap() throws {
        var engine = try makeEngine(excelFrontmost: false)
        _ = engine.optionDown(KeyCode.leftOption, at: 0) // neither press is seen
        _ = engine.optionDown(KeyCode.rightOption, at: 0.1)
        _ = engine.setExcelFrontmost(true)
        // Released within 0.4 s of each other: the first release still shows the Option flag.
        #expect(engine.optionUp(KeyCode.rightOption, otherOptionHeld: true, at: 1.0) == .pass)
        #expect(engine.optionUp(KeyCode.leftOption, at: 1.1) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.type("H", at: 1.2) == .pass)
    }

    @Test func bothOptionsHeldAcrossATapReEnableIsNotATap() throws {
        var engine = try makeEngine()
        _ = engine.optionDown(KeyCode.leftOption, at: 0)
        _ = engine.optionDown(KeyCode.rightOption, at: 0.1)
        _ = engine.tapInterrupted(at: 0.5)
        #expect(engine.optionUp(KeyCode.leftOption, otherOptionHeld: true, at: 1.0) == .pass)
        #expect(engine.optionUp(KeyCode.rightOption, at: 1.1) == .pass)
        #expect(!engine.isInAltMode)
        #expect(engine.type("H", at: 1.2) == .pass)
    }

    @Test func oneOptionHeldAcrossATapReEnableIsNotATap() throws {
        var engine = try makeEngine()
        _ = engine.optionDown(at: 0)
        _ = engine.tapInterrupted(at: 0.05)
        #expect(engine.optionUp(at: 0.1) == .pass)
        #expect(!engine.isInAltMode)
    }

    @Test func optionPressIsReadFromTheEventItself() {
        let option: UInt64 = 0x80000, left: UInt64 = 0x20, right: UInt64 = 0x40
        let unused = { Issue.record("hardware state should not be consulted"); return false }
        // Press and release of each key.
        #expect(AltModeEngine.isOptionKeyPress(keyCode: KeyCode.leftOption, rawFlags: option | left, keyState: unused))
        #expect(AltModeEngine.isOptionKeyPress(keyCode: KeyCode.rightOption, rawFlags: option | right, keyState: unused))
        #expect(!AltModeEngine.isOptionKeyPress(keyCode: KeyCode.leftOption, rawFlags: 0x100, keyState: unused))
        // One of two held Option keys released: the Option flag is still set, but it is a release.
        #expect(!AltModeEngine.isOptionKeyPress(keyCode: KeyCode.rightOption, rawFlags: option | left, keyState: unused))
        #expect(!AltModeEngine.isOptionKeyPress(keyCode: KeyCode.leftOption, rawFlags: option | right, keyState: unused))
        // Second Option pressed while the first is held.
        #expect(AltModeEngine.isOptionKeyPress(keyCode: KeyCode.rightOption, rawFlags: option | left | right, keyState: unused))
        // Another modifier's event is never an Option press.
        #expect(!AltModeEngine.isOptionKeyPress(keyCode: 56, rawFlags: option | left | 0x20002, keyState: unused))
        // No per-key bits on the event: fall back to the hardware state of that key.
        #expect(AltModeEngine.isOptionKeyPress(keyCode: KeyCode.leftOption, rawFlags: option, keyState: { true }))
        #expect(!AltModeEngine.isOptionKeyPress(keyCode: KeyCode.leftOption, rawFlags: option, keyState: { false }))
    }

    @Test func resumingRestoresInterception() throws {
        var engine = try makeEngine()
        _ = engine.setPaused(true)
        _ = engine.setPaused(false)
        #expect(engine.isIntercepting)
        #expect(engine.tapOption(at: 0).event == .entered(nextKeys: ["E", "H"]))
    }

    @Test func optionHeldWhileSwitchingIntoExcelIsNotATap() throws {
        var engine = try makeEngine(excelFrontmost: false)
        _ = engine.optionDown(at: 0) // not seen: Excel is not frontmost
        _ = engine.setExcelFrontmost(true)
        #expect(engine.optionUp(at: 0.1) == .pass)
        #expect(!engine.isInAltMode)
    }
}

@Suite struct PolicyTests {
    private var grid: ArmingContext {
        var context = ArmingContext()
        context.windowRole = "AXWindow"
        context.windowSubrole = "AXStandardWindow"
        context.focusedElementRole = "AXLayoutArea"
        return context
    }

    @Test func nothingKnownRefusesAltMode() {
        #expect(ArmingContext().decision(listedDialogs: []) != .document)
    }

    @Test func worksheetWindowAllowsAltMode() {
        #expect(grid.decision(listedDialogs: []) == .document)
        var unknownElement = grid
        unknownElement.focusedElementRole = nil
        #expect(unknownElement.decision(listedDialogs: []) == .document)
    }

    @Test func anythingElseRefusesAltMode() {
        var spotlight = grid
        spotlight.focusOwnedByAnotherApp = true
        #expect(spotlight.decision(listedDialogs: []) != .document)

        var dragging = grid
        dragging.mouseButtonDown = true
        #expect(dragging.decision(listedDialogs: []) != .document)

        for (role, subrole) in [("AXWindow", "AXDialog"), ("AXWindow", "AXSystemDialog"), ("AXSheet", nil), ("AXWindow", nil), (nil, nil)] as [(String?, String?)] {
            var other = grid
            other.windowRole = role
            other.windowSubrole = subrole
            #expect(other.decision(listedDialogs: []) != .document, "\(role ?? "nil")/\(subrole ?? "nil")")
        }

        for role in ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField"] {
            var editing = grid
            editing.focusedElementRole = role
            #expect(editing.decision(listedDialogs: []) != .document, "\(role)")
        }
    }

    @Test func focusCheckThatRanOutOfTimeRefusesAltMode() {
        var slow = grid
        slow.timedOut = true
        #expect(slow.decision(listedDialogs: []) != .document)
    }

    @Test func probeBudgetIsOneSharedDeadline() {
        let budget = ProbeBudget(start: 100, total: 0.2)
        #expect(abs(budget.remaining(at: 100)! - 0.2) < 1e-9)
        #expect(abs(budget.remaining(at: 100.15)! - 0.05) < 1e-9)
        #expect(budget.remaining(at: 100.199) == nil) // too little left to be worth a call
        #expect(budget.remaining(at: 100.2) == nil)
        #expect(budget.remaining(at: 101) == nil)
    }

    @Test func eventClockAcceptsNanosecondsAndRejectsMachTicks() {
        let uptime = 1_359_581.105
        let nanoseconds = UInt64(1_359_581.100 * 1_000_000_000)
        let good = EventClock.eventTime(timestamp: nanoseconds, uptime: uptime)
        #expect(good.trusted)
        #expect(abs(good.time - 1_359_581.100) < 1e-6)

        // The same instant in mach ticks (timebase 125/3 on Apple Silicon).
        let ticks = nanoseconds * 3 / 125
        #expect(EventClock.eventTime(timestamp: ticks, uptime: uptime) == (uptime, false))
        // Soon after boot the two units are closest; still told apart.
        #expect(EventClock.eventTime(timestamp: 30_000_000_000 * 3 / 125, uptime: 30) == (30, false))

        #expect(EventClock.eventTime(timestamp: 0, uptime: uptime) == (uptime, false))
        // An event queued behind a short stall keeps its own time; a wildly old or future one does not.
        #expect(EventClock.eventTime(timestamp: nanoseconds - 1_500_000_000, uptime: uptime).trusted)
        #expect(!EventClock.eventTime(timestamp: nanoseconds - 3_000_000_000, uptime: uptime).trusted)
        #expect(!EventClock.eventTime(timestamp: nanoseconds + 1_000_000_000, uptime: uptime).trusted)
    }

    @Test func onlyAScrollThatMovesCountsAsActivity() throws {
        #expect(AltModeEngine.scrollInput(momentumPhase: 0, deltas: [0, 0, -3, 0]) == .otherActivity)
        #expect(AltModeEngine.scrollInput(momentumPhase: 0, deltas: [1, 0, 0, 0]) == .otherActivity)
        #expect(AltModeEngine.scrollInput(momentumPhase: 0, deltas: [0, 0, 0, 7]) == .otherActivity)
        // Fingers resting on the trackpad: "may begin" / phase-only events with no movement.
        #expect(AltModeEngine.scrollInput(momentumPhase: 0, deltas: [0, 0, 0, 0]) == nil)
        #expect(AltModeEngine.scrollInput(momentumPhase: 0, deltas: []) == nil)
        // Momentum after the fingers lift, moving or not.
        for phase: Int64 in [1, 2, 3] {
            #expect(AltModeEngine.scrollInput(momentumPhase: phase, deltas: [0, 0, -3, 0]) == nil)
            #expect(AltModeEngine.scrollInput(momentumPhase: phase, deltas: [0, 0, 0, 0]) == nil)
        }
    }

    @Test func statusPriority() {
        #expect(AppStatus(hasPermission: true, hasSequences: true, paused: false) == .active)
        #expect(AppStatus(hasPermission: true, hasSequences: true, paused: true) == .paused)
        #expect(AppStatus(hasPermission: true, hasSequences: false, paused: false) == .sequenceFileProblem)
        #expect(AppStatus(hasPermission: true, hasSequences: false, paused: true) == .sequenceFileProblem)
        #expect(AppStatus(hasPermission: false, hasSequences: true, paused: true) == .waitingForPermission)
        #expect(AppStatus(hasPermission: false, hasSequences: false, paused: false) == .waitingForPermission)
    }
}
