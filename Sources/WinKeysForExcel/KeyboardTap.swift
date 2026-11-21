import AppKit
import Foundation
import os
import WinKeysCore

/// Owns the CGEventTap. Fail-open by construction: every path that is not an explicit
/// "swallow" from the handler returns the event untouched, the tap is re-enabled if the
/// system disables it, and when this process dies the system removes the tap with it.
@MainActor
final class KeyboardTap {
    /// Called with the input and the event's own time in seconds. Returns true to swallow the event.
    var onInput: (AltModeEngine.Input, TimeInterval) -> Bool = { _, _ in false }
    /// The system switched the tap off while the app wanted it on; in-flight state is stale.
    var onInterrupted: () -> Void = {}

    private var port: CFMachPort?
    private var source: CFRunLoopSource?
    private var wantEnabled = false
    private var warnedAboutTimestamps = false

    var isInstalled: Bool { port != nil }

    /// Fails (returns false) when the Accessibility permission is missing.
    func install() -> Bool {
        guard port == nil else { return true }

        // Mouse-up, scroll and media keys are watched only so they can void an Option tap or end Alt mode.
        let types: [CGEventType] = [
            .keyDown, .keyUp, .flagsChanged,
            .leftMouseDown, .rightMouseDown, .otherMouseDown,
            .leftMouseUp, .rightMouseUp, .otherMouseUp, .scrollWheel,
        ]
        let mask = types.reduce(CGEventMask(1) << Self.systemDefinedEventType) { $0 | (CGEventMask(1) << $1.rawValue) }

        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: tapCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }

        let source = CFMachPortCreateRunLoopSource(nil, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: false)
        self.port = port
        self.source = source
        return true
    }

    func remove() {
        guard let port else { return }
        CGEvent.tapEnable(tap: port, enable: false)
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        CFMachPortInvalidate(port)
        self.port = nil
        self.source = nil
        wantEnabled = false
    }

    func setEnabled(_ enabled: Bool) {
        guard let port, enabled != wantEnabled else { return }
        wantEnabled = enabled
        CGEvent.tapEnable(tap: port, enable: enabled)
    }

    fileprivate func receive(type: CGEventType, event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            // The app switching its own tap off produces this notice too. It is only an
            // interruption when the tap is meant to be on and really is off.
            if wantEnabled, let port, !CGEvent.tapIsEnabled(tap: port) {
                onInterrupted()
                CGEvent.tapEnable(tap: port, enable: true)
            }
            return false
        }
        guard wantEnabled, let input = Self.input(type: type, event: event) else { return false }
        let clock = EventClock.eventTime(timestamp: event.timestamp, uptime: ProcessInfo.processInfo.systemUptime)
        if !clock.trusted, !warnedAboutTimestamps {
            warnedAboutTimestamps = true
            Logger(subsystem: "app.altitudekeys.Altitude", category: "tap")
                .error("Event timestamp \(event.timestamp) does not match the uptime clock; timing keys at arrival instead")
        }
        return onInput(input, clock.time)
    }

    /// NX_SYSDEFINED: media keys (volume, brightness, play) arrive as this type.
    private static let systemDefinedEventType: UInt32 = 14

    private static func input(type: CGEventType, event: CGEvent) -> AltModeEngine.Input? {
        let keyCode = UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
        switch type {
        case .flagsChanged:
            let pressed = AltModeEngine.isOptionKeyPress(keyCode: keyCode, rawFlags: event.flags.rawValue) {
                CGEventSource.keyState(.combinedSessionState, key: keyCode)
            }
            return .flagsChanged(keyCode: keyCode, optionKeyPressed: pressed, modifiers: modifiers(event.flags))
        case .keyDown:
            var length = 0
            var units = [UniChar](repeating: 0, count: 4)
            event.keyboardGetUnicodeString(maxStringLength: units.count, actualStringLength: &length, unicodeString: &units)
            return .keyDown(
                keyCode: keyCode,
                characters: String(utf16CodeUnits: units, count: min(length, units.count)),
                isRepeat: event.getIntegerValueField(.keyboardEventAutorepeat) != 0,
                modifiers: modifiers(event.flags)
            )
        case .keyUp:
            return .keyUp(keyCode: keyCode)
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            return .mouseDown
        case .leftMouseUp, .rightMouseUp, .otherMouseUp:
            return .otherActivity
        case .scrollWheel:
            let deltaFields: [CGEventField] = [
                .scrollWheelEventDeltaAxis1, .scrollWheelEventDeltaAxis2,
                .scrollWheelEventPointDeltaAxis1, .scrollWheelEventPointDeltaAxis2,
            ]
            return AltModeEngine.scrollInput(
                momentumPhase: event.getIntegerValueField(.scrollWheelEventMomentumPhase),
                deltas: deltaFields.map(event.getIntegerValueField))
        default:
            guard type.rawValue == systemDefinedEventType, let nsEvent = NSEvent(cgEvent: event) else { return nil }
            return AltModeEngine.systemDefinedInput(subtype: Int(nsEvent.subtype.rawValue), data1: nsEvent.data1)
        }
    }

    private static func modifiers(_ flags: CGEventFlags) -> Modifiers {
        var result: Modifiers = []
        if flags.contains(.maskAlternate) { result.insert(.option) }
        if flags.contains(.maskCommand) { result.insert(.command) }
        if flags.contains(.maskControl) { result.insert(.control) }
        if flags.contains(.maskShift) { result.insert(.shift) }
        if flags.contains(.maskSecondaryFn) { result.insert(.function) }
        return result
    }
}

/// The tap's run loop source lives on the main run loop, so this always runs on the main thread.
private func tapCallback(
    proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo, Thread.isMainThread else { return Unmanaged.passUnretained(event) }
    nonisolated(unsafe) let tapPointer = userInfo
    nonisolated(unsafe) let event = event
    let swallow = MainActor.assumeIsolated {
        Unmanaged<KeyboardTap>.fromOpaque(tapPointer).takeUnretainedValue().receive(type: type, event: event)
    }
    return swallow ? nil : Unmanaged.passUnretained(event)
}
