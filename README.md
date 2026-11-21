# WinKeys for Excel

A small menu bar app for this Mac. In Excel, tap and release the Option key, then type
letters one at a time, the way Alt sequences work in Excel on Windows.

**Where it stands (step 1):** the app, the menu bar icon, Pause, Option-tap detection and
the Excel-only rule are built. The real Excel actions and the hint panel come in step 3.
For now the three sequences in `Resources/sequences.json` are placeholders that only
write a log line; they do nothing to a workbook.

**What has actually been checked so far** is listed at the bottom. Nothing involving real
key presses has been tried yet, because the app has not been given the keyboard permission.
Everything below describes how the app is built to behave.

## Build

In Terminal:

    cd ~/Projects/WinKeysForExcel
    ./build.sh

This creates `dist/WinKeysForExcel.app`. To run the automatic checks: `swift test`.

## Run

    open ~/Projects/WinKeysForExcel/dist/WinKeysForExcel.app

An icon should appear in the menu bar (there is no Dock icon). Click it for the menu.

| Icon | Meaning |
|------|---------|
| Solid keyboard | Active in Excel |
| Pause symbol | Paused: the app stops watching the keyboard |
| Warning triangle | Waiting for permission |
| X in an octagon | Off: the sequence file has a problem (fix `Resources/sequences.json`, rebuild) |

While another app is in front, or while paused, the app switches its keyboard watching off.

## Grant the keyboard permission (once)

The app cannot see key presses until you allow it.

1. Click the menu bar icon, then **Open keyboard permission settings…**
2. System Settings should open at Privacy & Security > Accessibility.
3. Switch on **WinKeys for Excel** in the list. (If it is not listed, press **+** and
   choose `dist/WinKeysForExcel.app`.)
4. The app re-checks every 2 seconds, so the icon should change to the solid keyboard
   shortly after. If it does not, quit the app and open it again.

After a rebuild (`./build.sh`) macOS may treat the app as new and the icon goes back to
the warning triangle. If so: in the same Accessibility list, remove WinKeys for Excel
with **-** and repeat the steps above.

## How Alt mode is meant to behave

**Starting it**

- Tap Option alone (either one, quickly). Holding Option with another key is normal Mac
  behaviour and does not start it. Neither does an Option tap with anything else going on
  at the same time: another key, a click, a scroll, a volume/brightness key, Shift/Cmd/Ctrl/Fn.
- It is meant to start only when the worksheet itself has focus. When you tap Option the
  app asks macOS where the keyboard focus is and refuses to start if Excel's front window
  is not an ordinary workbook window (so: dialogs and sheets) or if the focused item is a
  text box. Whether that is enough is **not yet confirmed** for the cases listed below.

**While it is on**

- Every key you press is kept away from the sheet, with or without Shift.
- Shift, Caps Lock and Fn do not end it.

**What ends it, and what happens to the next key you press**

| What you do | Alt mode | The next key |
|-------------|----------|--------------|
| Finish a sequence | ends, the action runs (step 1: a log line only) | typed normally |
| Esc | ends; the Esc itself is not passed to Excel | typed normally |
| Mouse click | ends; the click works as usual | typed normally |
| Cmd or Ctrl shortcut | ends; the shortcut works as usual | typed normally |
| Switch to another app, or Pause | ends | typed normally |
| About 2 seconds without a key | ends | typed normally |
| A letter that fits no sequence, or a non-letter key (Return, arrows, Delete, ...) | ends; that key is not typed | **not typed** for the next 0.75 s |
| Scroll, a volume/brightness/play key | ends; the scroll or key works as usual | **not typed** for the next 0.75 s |
| A key that was already held down before the Option tap starts repeating | ends; that held key carries on as before | **not typed** for the next 0.75 s |
| macOS briefly switches the key watching off (it can do this if the Mac is very busy) | ends | **not typed** for the next 0.75 s |
| Press Option again | ends | **not typed** while Option is held (up to 3 s) and for a full 0.75 s after letting go |

"Not typed" covers every fresh key press during the wait. Three things end the wait at
once: Esc (the Esc itself is not passed to Excel, so it cannot, for example, drop a
pending copy), a Cmd/Ctrl shortcut (which works as usual), and a mouse click, also while
Option is still held. An Option tap during the wait does nothing; wait for it to pass
(under a second) and tap again.

If you pause the app or click into another app while still holding down a key that Alt
mode kept away from the sheet, that one key stays hidden until you let go of it; nothing
else is touched.

## Still to check with real Excel (step 2)

These could not be tried in step 1. Each Option tap writes a line to the log (see below)
saying whether it was accepted and what focus the app saw, which is how to check them.

- Typing inside a cell (after F2 or a double-click): does an Option tap stay out of Alt mode?
- The formula bar, the Name box and the ribbon search box: same question.
- Spotlight (or a similar pop-up) open on top of Excel: same question.
- An Excel dialog (for example Format Cells) open: same question.
- In every case where Alt mode does start by mistake, the expected result is that the next
  letter is swallowed, not typed, and nothing else happens. That also needs confirming.
- Tap Option, then press Caps Lock, Shift or Fn/Globe, then a letter: Alt mode should still
  be on and the letter should not be typed. (The log shows "Alt mode cancelled" if one of
  those keys ended it.)
- The basics: the menu bar icon is visible and changes between states; an Option tap in a
  worksheet starts Alt mode; Option held with a key still types its usual symbol; Pause
  and leaving Excel give the keyboard back completely.

## Quit or remove

- Quit: menu bar icon > **Quit WinKeys for Excel**. When the app is not running it
  cannot affect the keyboard.
- Remove: quit, delete the `~/Projects/WinKeysForExcel` folder, and remove
  WinKeys for Excel from the Accessibility list in System Settings.

## See what it is doing (optional)

    /usr/bin/log stream --predicate 'subsystem == "local.WinKeysForExcel"'

Only Alt-mode letters are logged, never ordinary typing.

## What has been checked

- The app builds, and `swift test` passes. The tests cover the key-handling rules
  (what counts as an Option tap, what is swallowed, what cancels) using simulated key
  events, not a real keyboard.
- The built app starts, stays running, shows no Dock icon, and with no permission
  granted reports "Waiting for permission".
- Not checked: that the menu bar icon is visible (it could not be seen from the build
  session), and anything that needs real key presses or a real Excel window.
