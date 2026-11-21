# WinKeys for Excel

A small menu bar app for this Mac. In Excel, tap and release the Option key, then type
letters one at a time, the way Alt sequences work in Excel on Windows.

**Where it stands (step 1):** the app, the menu bar icon, Pause, Option-tap detection and
the Excel-only rule are built. The real Excel actions and the hint panel come in step 3.
For now the three sequences in `Resources/sequences.json` are placeholders that only
write a log line; they do nothing to a workbook.

## Build

In Terminal:

    cd ~/Projects/WinKeysForExcel
    ./build.sh

This creates `dist/WinKeysForExcel.app`. To run the automatic checks: `swift test`.

## Run

    open ~/Projects/WinKeysForExcel/dist/WinKeysForExcel.app

An icon appears in the menu bar (there is no Dock icon). Click it for the menu.

| Icon | Meaning |
|------|---------|
| Solid keyboard | Active in Excel |
| Pause symbol | Paused: the keyboard is completely untouched |
| Warning triangle | Waiting for permission |
| X in an octagon | Off: the sequence file has a problem (fix `Resources/sequences.json`, rebuild) |

Outside Excel the app never touches the keyboard.

## Grant the keyboard permission (once)

The app cannot see key presses until you allow it.

1. Click the menu bar icon, then **Open keyboard permission settings…**
2. System Settings opens at Privacy & Security > Accessibility.
3. Switch on **WinKeys for Excel** in the list. (If it is not listed, press **+** and
   choose `dist/WinKeysForExcel.app`.)
4. Within a couple of seconds the icon changes to the solid keyboard. No restart needed.

After a rebuild (`./build.sh`) macOS may treat the app as new and the icon goes back to
the warning triangle. If so: in the same Accessibility list, remove WinKeys for Excel
with **-** and repeat the steps above.

## How Alt mode behaves

- Tap Option alone (either one, quickly) to start. Holding Option with another key is
  normal Mac behaviour and does not start it.
- It only starts when the worksheet itself has focus: not in a dialog, a text box,
  the formula bar or Spotlight.
- Letters typed in Alt mode are not typed into the sheet, with or without Shift.
- It cancels on Esc, a mouse click or scroll, switching app, pressing Option again,
  Cmd or Ctrl, a wrong letter, or about 2 seconds without a key.

## Quit or remove

- Quit: menu bar icon > **Quit WinKeys for Excel**. Keys go straight back to normal.
- Remove: quit, delete the `~/Projects/WinKeysForExcel` folder, and remove
  WinKeys for Excel from the Accessibility list in System Settings.

## See what it is doing (optional)

    /usr/bin/log stream --predicate 'subsystem == "local.WinKeysForExcel"'

Only Alt-mode letters are logged, never ordinary typing.
