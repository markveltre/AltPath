# Decisions the spec did not pin down

One line each: choice | alternatives | why.

- Every key pressed in Alt mode is swallowed, including Esc and the wrong key that cancels it | pass the cancelling key through to Excel | a mistyped letter reaching Excel would overwrite the selected cell, the spec's worst failure.
- A swallowed key's auto-repeats and key-up are swallowed too | only swallow the first key-down | holding the last letter of a sequence would otherwise type "iii" into the cell.
- Option tap = down and up of an Option key within 0.4 s, nothing else in between, no other modifier held | 0.25 s / 0.5 s / no limit | long enough for a relaxed tap, short enough that resting on Option does nothing.
- Idle timeout is 2.0 s since the last Alt-mode key (clock restarts on each letter) | 2 s from entering Alt mode | matches "about 2 seconds idle".
- Pressing any modifier (Shift, Cmd, Ctrl, Option) in Alt mode cancels it; modifier events are never swallowed | ignore Shift | swallowing modifier events risks stuck modifiers, and sequences are plain letters.
- Sequence keys are single letters or digits, matched on the character the keyboard layout produces | match physical key positions | follows the letters printed on the keys; digits are needed for sequences like Alt H 9.
- A sequence with `"enabled": false` is still recognised and its letters swallowed, but its action is never run (log line only) | drop disabled sequences from matching | step 3 can show them as "off" in the hint panel, and the behaviour is the same whether a sequence is on or off.
- A sequence file with duplicate keys, or one sequence that is the start of another, is rejected whole and the menu shows a problem line | load the valid entries | an ambiguous list must not silently pick one action.
- sequences.json schema: `keys` as a spaced string ("H O I"), `name`, `action: { "type": ... }`, `enabled` | array of keys, action as a plain string | easy to hand-edit; `action` is an object so step 3 can add fields.
- The event tap is switched off entirely (not just passing through) while paused or while Excel is not the front app | keep it on and pass events through | strongest form of "leaving Excel returns the keyboard to 100% normal".
- The tap runs on the main thread's run loop; actions are dispatched after the callback returns | dedicated tap thread with locking | the callback only does in-memory work, and one thread means no locks.
- Time comes from the system uptime clock at callback time | the event's own timestamp | same clock as the idle timer, no unit conversion.
- Permission is detected with AXIsProcessTrusted, re-checked every 2 s and when the menu opens; the tap is removed if permission is revoked | only check at launch | works without relaunch, and a live tap after revocation can stall input.
- The macOS permission prompt is only triggered when the user clicks "Open keyboard permission settings…" | prompt at launch | nothing touches system permission state unless the user asks; the prompt is what makes the app appear in the Accessibility list.
- Pause is not remembered between launches (always starts active) | persist in UserDefaults | simplest; revisit with "start at login" in step 8.
- A second copy of the app quits immediately | allow several | two taps would process every key twice.
- Icons are SF Symbols: keyboard.fill (active), pause.circle (paused), exclamationmark.triangle (no permission), with "WK" text fallbacks | custom artwork | no assets to maintain.
- The "Active in Excel" icon is shown whenever the app is armed, also while another app is in front | a fourth "idle" icon | the spec lists three states.
- Bundle id `local.WinKeysForExcel`, ad-hoc signed, built into `dist/` by `build.sh` | self-signed certificate for a stable identity | creating a certificate changes the keychain; cost is that a rebuild may need the permission re-granted (README explains).
- Swift Package with a `WinKeysCore` library (pure logic) and an app target; sequences.json copied into the bundle by build.sh | Xcode project, SwiftPM resources | builds from the command line with no generated bundle to locate.
- Unit tests use Swift Testing | XCTest | ships with the installed toolchain, less boilerplate.
- Minimum macOS 14 in the manifest | macOS 26 only | nothing newer is needed.
