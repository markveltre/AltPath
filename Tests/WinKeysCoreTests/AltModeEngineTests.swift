import Testing
@testable import WinKeysCore

private let keyCodes: [String: UInt16] = ["H": 4, "O": 31, "I": 34, "A": 0, "E": 14, "S": 1, "V": 9, "X": 7, "1": 18]
private let returnKey: UInt16 = 36

private func sequence(_ keys: String, enabled: Bool = false) -> KeySequence {
    KeySequence(keys: keys.split(separator: " ").map(String.init), name: keys, action: SequenceAction(type: "log"), enabled: enabled)
}

private func makeEngine(excelFrontmost: Bool = true) throws -> AltModeEngine {
    let table = try SequenceTable(sequences: [sequence("H O I"), sequence("H O A"), sequence("E S V"), sequence("H 1")])
    var engine = AltModeEngine(table: table)
    _ = engine.setExcelFrontmost(excelFrontmost)
    return engine
}

extension AltModeEngine {
    fileprivate mutating func optionDown(_ keyCode: UInt16 = KeyCode.leftOption, at time: Double) -> Result {
        handle(.flagsChanged(keyCode: keyCode, modifiers: [.option]), at: time)
    }

    fileprivate mutating func optionUp(_ keyCode: UInt16 = KeyCode.leftOption, at time: Double) -> Result {
        handle(.flagsChanged(keyCode: keyCode, modifiers: []), at: time)
    }

    fileprivate mutating func tapOption(at time: Double) -> Result {
        _ = optionDown(at: time)
        return optionUp(at: time + 0.1)
    }

    fileprivate mutating func type(_ key: String, at time: Double, isRepeat: Bool = false, modifiers: Modifiers = []) -> Result {
        handle(.keyDown(keyCode: keyCodes[key]!, characters: key.lowercased(), isRepeat: isRepeat, modifiers: modifiers), at: time)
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
        let key = engine.type("H", at: 0.05, modifiers: [.option])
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
        _ = engine.handle(.flagsChanged(keyCode: 56, modifiers: [.shift]), at: 0)
        _ = engine.handle(.flagsChanged(keyCode: KeyCode.leftOption, modifiers: [.shift, .option]), at: 0.05)
        _ = engine.handle(.flagsChanged(keyCode: KeyCode.leftOption, modifiers: [.shift]), at: 0.1)
        #expect(!engine.isInAltMode)

        // Command pressed while Option is down.
        _ = engine.handle(.flagsChanged(keyCode: 56, modifiers: []), at: 1)
        _ = engine.optionDown(at: 1.1)
        _ = engine.handle(.flagsChanged(keyCode: 55, modifiers: [.option, .command]), at: 1.15)
        _ = engine.handle(.flagsChanged(keyCode: 55, modifiers: [.option]), at: 1.2)
        _ = engine.optionUp(at: 1.25)
        #expect(!engine.isInAltMode)
    }

    @Test func bothOptionKeysTogetherIsNotATap() throws {
        var engine = try makeEngine()
        _ = engine.optionDown(KeyCode.leftOption, at: 0)
        _ = engine.optionDown(KeyCode.rightOption, at: 0.05)
        _ = engine.optionDown(KeyCode.rightOption, at: 0.1) // right released, left still held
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

    @Test func invalidKeyCancelsAndIsSwallowed() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        #expect(engine.type("X", at: 0.5) == AltModeEngine.Result(swallow: true, event: .cancelled(.invalidKey)))
        #expect(!engine.isInAltMode)
        #expect(engine.handle(.keyUp(keyCode: keyCodes["X"]!), at: 0.55).swallow)
        #expect(engine.type("O", at: 0.7) == .pass)
    }

    @Test func nonLetterKeyCancelsAndIsSwallowed() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        let result = engine.handle(.keyDown(keyCode: returnKey, characters: "\r", isRepeat: false, modifiers: []), at: 0.3)
        #expect(result == AltModeEngine.Result(swallow: true, event: .cancelled(.invalidKey)))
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

    @Test func modifierEventsAreNeverSwallowed() throws {
        var engine = try makeEngine()
        #expect(!engine.optionDown(at: 0).swallow)
        #expect(!engine.optionUp(at: 0.1).swallow)
        #expect(!engine.optionDown(at: 0.3).swallow)
        #expect(!engine.optionUp(at: 0.4).swallow)
    }
}

@Suite struct AltModeCancellation {
    @Test func escapeCancels() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        let result = engine.handle(.keyDown(keyCode: KeyCode.escape, characters: "\u{1B}", isRepeat: false, modifiers: []), at: 0.3)
        #expect(result == AltModeEngine.Result(swallow: true, event: .cancelled(.escape)))
        #expect(engine.type("H", at: 0.5) == .pass)
    }

    @Test func mouseClickCancelsAndPassesThrough() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        _ = engine.type("H", at: 0.3)
        #expect(engine.handle(.mouseDown, at: 0.5) == AltModeEngine.Result(swallow: false, event: .cancelled(.mouseClick)))
        #expect(engine.type("O", at: 0.6) == .pass)
    }

    @Test func idleTimeoutCancelsViaTimer() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0) // enters at 0.1
        #expect(engine.expireIfIdle(at: 1.5) == nil)
        #expect(engine.expireIfIdle(at: 2.2) == .cancelled(.timeout))
        #expect(!engine.isInAltMode)
        #expect(engine.type("H", at: 2.3) == .pass)
    }

    @Test func idleTimeoutAlsoAppliesWithoutTheTimer() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        #expect(engine.type("H", at: 5) == AltModeEngine.Result(swallow: false, event: .cancelled(.timeout)))
    }

    @Test func eachKeyRestartsTheIdleClock() throws {
        var engine = try makeEngine()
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

        // A third tap starts a fresh Alt mode.
        #expect(engine.tapOption(at: 1).event == .entered(nextKeys: ["E", "H"]))
    }

    @Test func otherModifierCancels() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        let result = engine.handle(.flagsChanged(keyCode: 55, modifiers: [.command]), at: 0.3)
        #expect(result == AltModeEngine.Result(swallow: false, event: .cancelled(.modifier)))
        #expect(engine.type("V", at: 0.4, modifiers: [.command]) == .pass)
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

    @Test func resetCancels() throws {
        var engine = try makeEngine()
        _ = engine.tapOption(at: 0)
        #expect(engine.reset(.tapInterrupted) == .cancelled(.tapInterrupted))
        #expect(engine.type("H", at: 0.3) == .pass)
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
