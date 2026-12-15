# AltPath

A small menu bar app for this Mac. In Excel, tap and release the Option key, then type
letters one at a time, the way Alt sequences work in Excel on Windows.

**Where it stands (steps 1 to 4):** the app, the menu bar icon, Pause, Option-tap
detection, the Excel-only rule, the Alt sequences listed below, and the key hints (letter
badges on Excel's ribbon, plus a small floating panel) are built. Every sequence was tried out by an automatic self-test on a scratch
workbook; only the ones that passed are switched on (see "The sequences" and
`SELFTEST.md`). Ctrl shortcuts, F keys and sheet switching are Phase 2 and not built yet.


## Download

Get **AltPath.dmg** from the [latest release](https://github.com/markveltre/AltPath/releases/latest),
open it, and drag AltPath into Applications. The first time you open it, macOS may say it can't
check the app: go to System Settings > Privacy & Security, find "AltPath was blocked", and click
**Open Anyway**. Then follow the permission steps below.

To build it yourself instead, see **Build**.

## Build

In Terminal:

    cd ~/Projects/AltPath
    ./build.sh

This creates `dist/AltPath.app`. To run the automatic checks: `swift test`.

The build signs the app with this Mac's code-signing identity ("Apple Development: ...")
when there is exactly one, so macOS sees every rebuild as the same app and keeps its
permissions. With no identity it falls back to an unsigned-style ("ad-hoc") build, which
macOS treats as a new app after each rebuild.

## Run

    open ~/Projects/AltPath/dist/AltPath.app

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
3. Switch on **AltPath** in the list. (If it is not listed, press **+** and
   choose `dist/AltPath.app`.)
4. The app re-checks every 2 seconds, so the icon should change to the solid keyboard
   shortly after. If it does not, quit the app and open it again.

**One-time step after this update.** Earlier builds were ad-hoc signed; this one is signed
with the real identity, so macOS no longer recognises the old permission. Once: open
System Settings > Privacy & Security > Accessibility, select the old AltPath
entry, remove it with **-**, then add `dist/AltPath.app` again with **+** (or use
the menu bar item above) and switch it on. Later rebuilds should keep the permission.

## Allow it to control Excel (once)

A few sequences (freeze panes, gridlines, zoom, show formulas) talk to Excel directly.
The first time you use one, macOS asks: "AltPath wants to control Microsoft
Excel". Choose **Allow**. That first use will say "Did not work" if you take more than a
few seconds to answer; just type the sequence again. If you chose Don't Allow by mistake:
System Settings > Privacy & Security > Automation > AltPath > switch on
Microsoft Excel. All other sequences press Excel's own menus and ribbon buttons and need
only the keyboard permission above.

## How Alt mode is meant to behave

**Starting it**

- Tap Option alone (either one, quickly). Holding Option with another key is normal Mac
  behaviour and does not start it. Neither does an Option tap with anything else going on
  at the same time: another key, a click, a scroll, a volume/brightness key, Shift/Cmd/Ctrl/Fn.
- It is meant to start only when the worksheet itself has focus. When you tap Option the
  app asks macOS where the keyboard focus is and refuses to start if Excel's front window
  is not an ordinary workbook window (so: dialogs and sheets) or if the focused item is a
  text box. Confirmed in real Excel: it starts on a selected cell and does not start while
  you are typing in a cell. **Not yet confirmed** for the cases listed further down.
- A sheet-style dialog can hold the keyboard while the workbook window still counts as the
  front window. So, unless the focus is on the worksheet (or the Word/PowerPoint document)
  itself or in a text box, the app also asks which window the focused item belongs to.
  Exactly these count as a dialog up, and refuse: a **sheet**, or a window macOS calls a
  **dialog** or **system dialog**. Anything else (a floating panel or palette, an unknown
  kind of window) is treated as the workbook, exactly as before; so is no answer in time.
  This holds in Word and PowerPoint too, which have no dialog letters: a sheet refuses, a
  floating panel does not.
- The one exception to "no dialogs": a dialog that has letters of its own in the sequence
  file (for now only Excel's **Paste Special**), at least one of which is switched on and
  has passed the self-test. There a lone Option tap starts Alt mode with that dialog's
  letters instead (see "Letters inside a dialog" below), but only if the dialog is Excel's
  front window itself or a sheet on it (where the letters press their controls), and only
  once the same quick check has found its marker option ("Transpose") in it; if that
  cannot be confirmed in the time allowed, the tap does nothing. Every other dialog is
  still refused, and so is a text box inside any dialog.

**While it is on**

- Every key you press is kept away from the sheet, with or without Shift.
- Shift, Caps Lock and Fn do not end it.

**What ends it, and what happens to the next key you press**

| What you do | Alt mode | The next key |
|-------------|----------|--------------|
| Finish a sequence | ends, the action runs (or, for a sequence that is off, nothing happens) | typed normally |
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

## While a command is running

From the moment the last key of a sequence is typed until Excel has finished the command
(or refused it), every key you press is swallowed: not typed, and not kept for later. So
Down pressed straight after Alt H D R cannot move the selection before the row is
deleted. That includes the repeats of a key you were already holding down before you
tapped Option. Modifier keys are never swallowed, Esc ends the hold at once, and it ends
by itself after 2 seconds whatever happens. For a sequence that opens a dialog the hold
ends as soon as the dialog is up; a fast typist can lose the first character typed into
it. Sequences that are switched off hold nothing.

A command has 1.7 seconds, counted from that last key, to send its last press to Excel.
If Excel is not ready by then, or you pressed Esc first, the command is given up before
it presses anything and the panel says "Did not run: ...". It never presses something
late, after your typing has started to flow again.

If a sequence has to give up half-way through a dialog (Alt H V V when Paste Special
turns out to be the other kind, with no "Values" in it), it cancels that dialog before
reporting "Did not work", so nothing is left open for Return to act on. If Excel has
stopped answering at that point, the app cannot tell whether the dialog is open, or
about to open. It then keeps your keys held back for up to 6 seconds in all while it
keeps trying to find and cancel the dialog, and if it still cannot be sure it says
"Check Excel: a dialog or menu may be open". Look at Excel before typing when you see
that. A command is likewise not started at all when Excel does not answer the question
"is a dialog open?".

## The key hints (KeyTips)

While Alt mode is on, small letter badges appear on Excel's own ribbon, the way KeyTips
do on Windows:

- After the Option tap, a letter sits under each ribbon tab that has sequences (H under
  Home, N under Insert, P under Page Layout, M under Formulas, A under Data, W under View).
- Typing a tab's letter always switches Excel to that tab, as on Windows, and the badges move
  to the controls for the next keys (after H: V on Paste, B on Borders, O on Format, K on
  Comma Style, and so on). A greyed badge is a sequence that is switched off.
- The letters are the Windows ones, placed on the matching Mac control, even where the
  Mac ribbon is laid out differently.

Any next key that has no control to sit on is listed in a small floating panel near the
bottom of the Excel window instead, so every key you can type is always shown somewhere:

- keys that pick an item inside a drop-down (after H O: I, A, W, H ...; after H B: A, S, T ...);
- steps that cover several controls (H F, H A, A S);
- all the Excel 2003 menu keys (Alt E, I, O, D, V, T) and Alt F, which have no ribbon tab on the Mac;
- any control Excel is not showing: ribbon collapsed, window too narrow, ribbon scrolled;
- everything, if the ribbon cannot be read within 0.7 seconds.

The panel appears at once; the badges follow a moment later, when Excel has reported where
its controls are. When a sequence finishes the panel shows its name briefly ("Not
available: ..." for one that is off, "Did not work: ..." if Excel refused it, "Not a
sequence: cancelled" after a wrong key). Badges and panel never take the keyboard away
from Excel, and clicks go straight through them. They disappear whenever Alt mode ends.

To give a new sequence a badge, add `"tips"` to its line in `sequences.json`: one entry
per key, the ribbon tab's title first, then the title of a control on that tab
(`"tips": ["Home", "Borders"]`); use `""` for a key that should stay in the panel.

## Letters inside a dialog (Paste Special)

On Windows, a dialog's options have underlined letters: in Paste Special, Alt+V picks
Values. AltPath does the same for Excel's Paste Special dialog:

1. Copy something and open Paste Special (Alt H V S, one of the Alt E S letters, or Edit > Paste Special...).
2. Tap Option. The letters appear on the dialog's own options (and in the floating panel,
   if "Show Key List Panel" is on).
3. Type a letter, for example **V** for Values. That option is switched on and the dialog
   stays open, so you can tap Option again and pick more (say **E** for Transpose too).
4. Press **Return** to paste (Return is Excel's own OK button), or Esc to cancel as usual.

| Letter | Option | Letter | Option |
|--------|--------|--------|--------|
| A | All | O | Operation: None |
| F | Formulas | D | Operation: Add |
| V | Values | S | Operation: Subtract |
| T | Formats | M | Operation: Multiply |
| C | Comments and notes | I | Operation: Divide |
| N | Validation | B | Skip blanks (on/off) |
| H | All using Source theme | E | Transpose (on/off) |
| X | All except borders | L | Paste Link (pastes at once and closes the dialog) |
| W | Column widths | R | Formulas and number formats |
| U | Values and number formats | G | All merging conditional formats |

- Esc after the Option tap only ends Alt mode; it is not passed on, so the dialog stays open.
- Any key that is not a letter, except Esc (Return, Tab, Space, an arrow, a digit), ends the
  letters and goes straight to the dialog: Return after the Option tap pastes, as it would without it. Keys
  are held back only while a letter's press is landing (a fraction of a second), so a Return
  typed right after a letter reaches OK, and you can tap Option again at once.
- **L (Paste Link) pastes immediately** and closes the dialog, whatever else you picked: it
  is a button in the Mac dialog, not an option (as on Windows). Pick other letters first only
  if they matter to the link; Return is not needed after L.
- Each letter presses exactly one control with that title in the Paste Special dialog that
  has the focus, and only if that dialog also has a "Transpose" option (the Paste Special
  for cells; other dialogs called Paste Special get no letters). If that dialog has gone, or
  the title matches nothing or more than one thing, nothing is pressed and the panel says
  "Did not work".
- Like everything else, a letter only works once the self-test has passed it; one that has
  not shows greyed out and does nothing. Until at least one letter has passed, an Option tap
  in Paste Special does nothing at all, as in any other dialog. The Mac titles of some
  options are a best guess until the self-test has confirmed them: it lists, in
  `SELFTEST.md` ("Letters in the Paste Special dialog"), which titles it found exactly once
  and every title the dialog really has.
- Other dialogs are not affected: an Option tap in them still does nothing.

## The sequences

Tap Option, then type the keys. The complete list is `Resources/sequences.json`: each entry's
`enabled` and `reason` say whether it is switched on and, if not, why (and the self-test
must have passed it too; see below). In Alt mode, the floating panel shows the same, live.
The tables below cover a selection of them and how each is carried out; they are not the
whole list, so no count is given here that could go out of date.

"Can undo": "Yes" means the self-test chose Edit > Undo after the command and found the sheet
back as it was. "Dialog" means the sequence opens Excel's own dialog or menu and you carry on
from there, as on Windows.

**Home tab (Alt H ...)**

| Keys | What it does | Done through | Can undo | Switched on |
|------|--------------|--------------|----------|-------------|
| H V V | Paste values | Excel menu | Yes | Yes |
| H V F | Paste formulas | Excel menu | Yes | Yes |
| H V R | Paste formatting | Excel menu | Yes | Yes |
| H V T | Paste transposed | Excel menu | Yes | Yes |
| H V S | Paste Special dialog | Excel menu | Dialog | Yes |
| H O I | AutoFit column width | Excel menu | Yes | Yes |
| H O A | AutoFit row height | Excel menu | Yes | Yes |
| H O W | Column width dialog | Excel menu | Dialog | Yes |
| H O H | Row height dialog | Excel menu | Dialog | Yes |
| H O R | Rename sheet | Excel menu | Dialog | Yes |
| H O E | Format Cells dialog | Excel menu | Dialog | Yes |
| H O U R | Hide rows | Excel menu | Yes | Yes |
| H O U C | Hide columns | Excel menu | Yes | Yes |
| H O U O | Unhide rows | Excel menu | Yes | Yes |
| H O U L | Unhide columns | Excel menu | Yes | Yes |
| H I R | Insert sheet rows | Excel menu | Yes | Yes |
| H I C | Insert sheet columns | Excel menu | Yes | Yes |
| H I I | Insert cells dialog | Excel menu | Dialog | Yes |
| H I S | Insert sheet | Excel menu | Yes | Yes |
| H D R | Delete sheet rows | Ribbon | Yes | Yes |
| H D C | Delete sheet columns | Ribbon | Yes | Yes |
| H D D | Delete cells dialog | Excel menu | Dialog | Yes |
| H D S | Delete sheet (Excel asks first if it has data) | Excel menu | No (nor on Windows) | Yes |
| H B A | All borders | Ribbon | Yes | Yes |
| H B S | Outside borders | Ribbon | Yes | Yes |
| H B T | Thick outside borders | Ribbon | Yes | Yes |
| H B P | Top border | Ribbon | Yes | Yes |
| H B O | Bottom border | Ribbon | Yes | Yes |
| H B L | Left border | Ribbon | Yes | Yes |
| H B R | Right border | Ribbon | Yes | Yes |
| H B N | No border | Ribbon | Yes | Yes |
| H H | Fill colour menu | Ribbon | Dialog | Yes |
| H F C | Font colour menu | Ribbon | Dialog | Yes |
| H F P | Format painter | Ribbon | Dialog | Yes |
| H F D F | Find dialog | Excel menu | Dialog | Yes |
| H F D R | Replace dialog | Excel menu | Dialog | Yes |
| H F D G | Go To dialog | Excel menu | Dialog | Yes |
| H F D S | Go To Special dialog | Excel menu | Dialog | Yes |
| H 1 | Bold on/off | Ribbon | Yes | Yes |
| H 2 | Italic on/off | Ribbon | Yes | Yes |
| H 3 U | Underline on/off | Ribbon | Yes | Yes |
| H K | Comma style | Ribbon | Yes | Yes |
| H P | Percent style | Ribbon | Yes | Yes |
| H A N | Accounting format menu | Ribbon | Dialog | Yes |
| H 0 | Increase decimal | Ribbon | Yes | Yes |
| H 9 | Decrease decimal | Ribbon | Yes | Yes |
| H A L | Align left | Ribbon | Yes | Yes |
| H A C | Align centre | Ribbon | Yes | Yes |
| H A R | Align right | Ribbon | Yes | Yes |
| H A T | Align top | Ribbon | Yes | Yes |
| H A M | Align middle | Ribbon | Yes | Yes |
| H A B | Align bottom | Ribbon | Yes | Yes |
| H M C | Merge and centre on/off | Ribbon | Yes | Yes |
| H M U | Unmerge cells | Ribbon | Yes | Yes |
| H W | Wrap text on/off | Ribbon | Yes | Yes |
| H E A | Clear all | Excel menu | Yes | Yes |
| H E F | Clear formats | Excel menu | Yes | Yes |
| H E C | Clear contents | Excel menu | Yes | Yes |
| H S S | Sort A to Z | Ribbon | Yes | Yes |
| H S O | Sort Z to A | Ribbon | Yes | Yes |
| H S U | Custom sort dialog | Excel menu | Dialog | Yes |
| H S F | Filter on/off | Excel menu | Yes | Yes |
| H S C | Clear filter | Excel menu | Yes | Yes |

**Data tab (Alt A ...)**

| Keys | What it does | Done through | Can undo | Switched on |
|------|--------------|--------------|----------|-------------|
| A S A | Sort A to Z | Ribbon | Yes | Yes |
| A S D | Sort Z to A | Ribbon | Yes | Yes |
| A S S | Sort dialog | Excel menu | Dialog | Yes |
| A T | Filter on/off | Excel menu | Yes | Yes |
| A C | Clear filter | Excel menu | Yes | Yes |
| A G G | Group dialog | Excel menu | Dialog | Yes |
| A U U | Ungroup dialog | Excel menu | Dialog | Yes |
| A J | Show detail | Excel menu | Yes | Yes |
| A H | Hide detail | Excel menu | Yes | Yes |
| A V V | Data validation dialog | Excel menu | Dialog | Yes |
| A E | Text to Columns dialog | Excel menu | Dialog | Yes |
| A M | Remove Duplicates dialog | Excel menu | Dialog | Yes |

**Formulas tab (Alt M ...)**

| Keys | What it does | Done through | Can undo | Switched on |
|------|--------------|--------------|----------|-------------|
| M P | Trace precedents | Built-in view command | - | No: Runs without an error and changes no cell |
| M D | Trace dependents | Built-in view command | - | No: Runs without an error and changes no cell |
| M A A | Remove all arrows | Built-in view command | - | No: Runs without an error and changes no cell |
| M H | Show formulas on/off | Built-in view command | No (view setting) | Yes |
| M N | Name Manager | Excel menu | Dialog | Yes |
| M M D | Define name dialog | Excel menu | Dialog | Yes |

**Insert tab (Alt N ...)**

| Keys | What it does | Done through | Can undo | Switched on |
|------|--------------|--------------|----------|-------------|
| N V T | PivotTable dialog | Excel menu | Dialog | Yes |
| N C 1 | Insert column chart (the first kind) | Excel menu | Yes | Yes |
| N N 1 | Insert line chart (the first kind) | Excel menu | Yes | Yes |
| N Q | Insert pie chart (the first kind) | Excel menu | Yes | Yes |

**View tab (Alt W ...)**

| Keys | What it does | Done through | Can undo | Switched on |
|------|--------------|--------------|----------|-------------|
| W F F | Freeze panes on/off | Built-in view command | No (view setting) | Yes |
| W F R | Freeze top row | Built-in view command | No (view setting) | Yes |
| W F C | Freeze first column | Built-in view command | No (view setting) | Yes |
| W V G | Gridlines on/off | Built-in view command | No (view setting) | Yes |
| W Q | Zoom dialog | Excel menu | Dialog | Yes |
| W J | Zoom to 100% | Built-in view command | No (view setting) | Yes |
| W G | Zoom to selection | Built-in view command | No (view setting) | Yes |

**Page Layout and File (Alt P ..., Alt F ...)**

| Keys | What it does | Done through | Can undo | Switched on |
|------|--------------|--------------|----------|-------------|
| P S P | Page Setup dialog | Excel menu | Dialog | Yes |
| F P | Print (with preview) | Excel menu | Dialog | Yes |

**Excel 2003 menu keys: Edit (Alt E ...)**

| Keys | What it does | Done through | Can undo | Switched on |
|------|--------------|--------------|----------|-------------|
| E S V | Paste Special: Values (press Return to paste) | Excel menu | Yes | Yes |
| E S F | Paste Special: Formulas (press Return to paste) | Excel menu | Yes | Yes |
| E S T | Paste Special: Formats (press Return to paste) | Excel menu | Yes | Yes |
| E S W | Paste Special: Column widths (press Return to paste) | Excel menu | Yes | Yes |
| E S E | Paste Special: Transpose (press Return to paste) | Excel menu | Yes | Yes |
| E S A | Paste Special: All (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S C | Paste Special: Comments and notes (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S N | Paste Special: Validation (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S H | Paste Special: All using Source theme (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S X | Paste Special: All except borders (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S R | Paste Special: Formulas and number formats (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S U | Paste Special: Values and number formats (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S G | Paste Special: All merging conditional formats (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S O | Paste Special: None (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S D | Paste Special: Add (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S S | Paste Special: Subtract (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S M | Paste Special: Multiply (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S I | Paste Special: Divide (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S B | Paste Special: Skip blanks (press Return to paste) | Excel menu | - | No: waiting for its first self-test run |
| E S L | Paste Special: Paste link | Excel menu | - | No: waiting for its first self-test run |
| E D | Delete cells dialog | Excel menu | Dialog | Yes |
| E A A | Clear all | Excel menu | Yes | Yes |
| E A F | Clear formats | Excel menu | Yes | Yes |
| E A C | Clear contents | Excel menu | Yes | Yes |
| E L | Delete sheet (Excel asks first if it has data) | Excel menu | No (nor on Windows) | Yes |
| E M | Move or copy sheet dialog | Excel menu | Dialog | Yes |
| E I D | Fill down | Excel menu | Yes | Yes |
| E I R | Fill right | Excel menu | Yes | Yes |
| E F | Find dialog | Excel menu | Dialog | Yes |
| E E | Replace dialog | Excel menu | Dialog | Yes |
| E G | Go To dialog | Excel menu | Dialog | Yes |

**Excel 2003 menu keys: Insert (Alt I ...)**

| Keys | What it does | Done through | Can undo | Switched on |
|------|--------------|--------------|----------|-------------|
| I R | Insert rows | Excel menu | Yes | Yes |
| I C | Insert columns | Excel menu | Yes | Yes |
| I W | Insert sheet | Excel menu | Yes | Yes |
| I E | Insert cells dialog | Excel menu | Dialog | Yes |
| I N D | Define name dialog | Excel menu | Dialog | Yes |

**Excel 2003 menu keys: Format (Alt O ...)**

| Keys | What it does | Done through | Can undo | Switched on |
|------|--------------|--------------|----------|-------------|
| O E | Format Cells dialog | Excel menu | Dialog | Yes |
| O C A | AutoFit column width | Excel menu | Yes | Yes |
| O C W | Column width dialog | Excel menu | Dialog | Yes |
| O C H | Hide columns | Excel menu | Yes | Yes |
| O C U | Unhide columns | Excel menu | Yes | Yes |
| O R A | AutoFit row height | Excel menu | Yes | Yes |
| O R E | Row height dialog | Excel menu | Dialog | Yes |
| O R H | Hide rows | Excel menu | Yes | Yes |
| O R U | Unhide rows | Excel menu | Yes | Yes |
| O H R | Rename sheet | Excel menu | Dialog | Yes |

**Excel 2003 menu keys: Data (Alt D ...)**

| Keys | What it does | Done through | Can undo | Switched on |
|------|--------------|--------------|----------|-------------|
| D S | Sort dialog | Excel menu | Dialog | Yes |
| D F F | Filter on/off | Excel menu | Yes | Yes |
| D L | Data validation dialog | Excel menu | Dialog | Yes |
| D E | Text to Columns dialog | Excel menu | Dialog | Yes |
| D G G | Group dialog | Excel menu | Dialog | Yes |
| D G U | Ungroup dialog | Excel menu | Dialog | Yes |
| D P | PivotTable dialog | Excel menu | Dialog | Yes |

**Excel 2003 menu keys: View and Tools (Alt V ..., Alt T ...)**

| Keys | What it does | Done through | Can undo | Switched on |
|------|--------------|--------------|----------|-------------|
| V Z | Zoom dialog | Excel menu | Dialog | Yes |
| T U T | Trace precedents | Built-in view command | - | No: Runs without an error and changes no cell |
| T U D | Trace dependents | Built-in view command | - | No: Runs without an error and changes no cell |
| T U A | Remove all arrows | Built-in view command | - | No: Runs without an error and changes no cell |

Sequences that are off still swallow their letters (nothing is typed into the cell)
and the hint panel shows them greyed out. The reason each one is off is in
`Resources/sequences.json` and in `SELFTEST.md`.

## Add or change a sequence

Everything is in `Resources/sequences.json`, one line per sequence:

    { "keys": "H O I", "name": "AutoFit column width",
      "action": { "type": "menu", "menu": ["Format", "Column", "AutoFit Selection"] },
      "enabled": true }

- `keys`: the letters or digits typed after tapping Option. One sequence may not be the
  beginning of another ("H O" and "H O I" cannot both exist); the app refuses the whole
  file if two clash, and the menu bar shows "Off: the sequence file has a problem".
- `name`: what the hint panel shows.
- `action`, one of four kinds. A menu item, ribbon control, dialog option or drop-down
  item is only pressed if exactly one thing in Excel matches the name given; with no
  match, or more than one, nothing is pressed and the panel says "Did not work".
  - `"type": "menu"` with `"menu"`: the names of an Excel menu bar item, exactly as Excel
    shows them (three full stops, not "…"). Optional `"then": ["Values", "OK"]`: buttons
    or options to press, in order, in the dialog that opens.
  - `"type": "ribbon"` with `"tab"` and `"control"`: a button on a ribbon tab, by the
    names VoiceOver would read. Add `"item": "All Borders"` to choose from its drop-down,
    or `"opensMenu": true` to just open the drop-down. If two controls on the tab have
    the same name, add `"role"` to say which (Home has two called "Format": the format
    painter is `"role": "AXCheckBox"`).
  - `"type": "builtin"` with `"builtin"`: the name of one of ten view commands that are
    part of the app itself (`toggleFreezePanes`, `freezeTopRow`, `freezeFirstColumn`,
    `toggleGridlines`, `zoomTo100`, `zoomToSelection`, `toggleShowFormulas`,
    `tracePrecedents`, `traceDependents`, `removeArrows`). These are the only things done
    by script, and the file can only pick one by name: no script text in the file is
    ever run. What they change **cannot be undone with Cmd+Z** (the same is true of
    these view settings on Windows).
  - `"type": "none"`: Mac Excel cannot do it. The keys are still recognised and do nothing.
- `enabled`: `false` keeps the sequence recognised (its letters never reach a cell) but
  never runs it. `reason` says why.
- `groups` at the top of the file names the in-between steps for the hint panel
  (`"H O": "Format"`).
- `dialogs` at the end of the file lists the letters typed inside an open dialog, by the
  dialog's exact title:

      "dialogs": { "Paste Special": { "marker": "Transpose", "letters": [
        { "keys": "V", "name": "Paste values", "action": { "type": "dialog", "press": "Values" },
          "tips": ["Values"], "enabled": true } ] } }

  `marker` (optional) is the title of a control that must be in the dialog: several dialogs
  can share one title (Paste Special for a picture is not the one for cells), and without
  the marker (or if it cannot be found within the Option tap's quick check) the letters do
  not start; it is checked again by the badge reading (missing or unreadable: the letters
  end) and immediately before each press, with the title. `press` is the title of the one radio button, checkbox or button the letter presses in
  that dialog; `tips` is the control its badge sits on (`"AXRadioButton:Values"` if a role
  is needed). Only dialogs listed here get Alt mode. The same rules apply as above: one
  letter may not be the start of another within one dialog, a dialog's letters are
  independent of the main list, and each letter needs its own self-test pass.

**An edited or new sequence does nothing until it has passed the self-test.** The app
does not go by `enabled` alone: at launch it also looks in
`Resources/selftest-results.json` (written by the self-test, copied into the app by
`./build.sh`) for a pass earned by that entry exactly as it is written now, keys and
every part of `action`. Change one word of an action and its old pass no longer counts:
the sequence is treated as switched off ("Not available: ...") until the self-test has
passed it again. So after editing:

1. Quit the app and run `./build.sh`.
2. Run the self-test for the changed sequences (next section).
3. Run `./build.sh` again, so the app gets the new results, and start it.

A new sequence has no check of its own until one is added to
`Sources/WinKeysForExcel/SelfTestChecks.swift`; without one the self-test reports "not
run" and the sequence stays off. `swift test` fails if a sequence is marked on without
such a pass.

A pass also stops counting when what earned it changes:

- **The check.** Each pass records the check that tried the sequence out: its setup,
  what it reads back, the value it expects. Edit any of that in `SelfTestChecks.swift`
  and the sequences that check covers are off until the self-test has passed them
  again. If you change *how* checks are carried out (the code in `SelfTest.swift`),
  raise `Check.procedureVersion` in `SelfTestChecks.swift`: that voids every pass.
- **The code that runs actions.** If you change `ActionRunner.swift` or `ExcelAX.swift`
  in a way that affects how a command is pressed, raise `ActionRunner.version`. That
  voids every pass on purpose: run the whole self-test again, then `./build.sh`.

## The self-test

    cd ~/Projects/AltPath
    dist/AltPath.app/Contents/MacOS/AltPath --self-test

Excel must be open, and **the Mac must be left alone while it runs**: the test brings
Excel to the front again and again, so anything you type meanwhile would land in its
scratch workbook. It waits to start until the keyboard and mouse have been untouched for
30 seconds, waits again whenever you touch them, and repeats the row that was under way.
If the Mac stays in use for 15 minutes it stops; the rows it did not reach keep the
results they had.

The test creates a new blank workbook of its own and, for every sequence:

- adds a fresh sheet to that workbook, puts known values in it and reads it;
- checks that its own workbook is the window in front (otherwise the action is not run
  and the row fails);
- runs the sequence's action through the same code the keyboard uses;
- reads the sheet again. To pass, the reading must be exactly the expected one and must
  differ from the reading before the action. The checks are written so that the nearest
  wrong command gives a different reading (paste formulas is told from a plain paste by
  the formatting that must not come along, "delete row" from "delete cells" by the
  neighbouring cells, borders by line weight on each edge, charts by their type);
- for every command Excel can undo, chooses Edit > Undo and reads a third time: the
  sheet must be back as it was. A command that cannot be undone fails, with two kinds of
  exception that are listed as such: view settings (freeze panes, zoom, gridlines, show
  formulas), and deleting a sheet, which Excel cannot undo on Windows either;
- for a sequence that opens a dialog, checks the dialog's exact title (and for Find and
  Replace, which share a window, the selected tab), then cancels it.

At the end it closes its workbook without saving, puts the app that was in front back in
front, and writes two files in the project folder: `Resources/selftest-results.json`,
which the app consults, and `SELFTEST.md`, the same results made readable. Run
`./build.sh` afterwards so the app gets them. A full run takes about ten minutes. It
replaces whatever is on the clipboard. Your own open workbooks are never written to,
saved or closed.

The test only runs from inside the project folder, tests `Resources/sequences.json`
itself, and refuses to start if the app was built from a different version of that file
(run `./build.sh` first).

To try only some sequences, or only the ones without a passing result (the other rows
keep their results, as long as their entries have not been edited since):

    dist/AltPath.app/Contents/MacOS/AltPath --self-test "H O I" "E S"
    dist/AltPath.app/Contents/MacOS/AltPath --self-test --failed
    dist/AltPath.app/Contents/MacOS/AltPath --self-test --keytips

Dialog letters are named after their dialog: `--self-test "Paste Special"` runs all of
Paste Special's letters, `--self-test "Paste Special: V"` one of them. For each, the test
copies a cell, opens Edit > Paste Special... in the scratch workbook, runs the letter
through the same code the keyboard uses, reads back that the option is now switched on,
then cancels the dialog and checks nothing was pasted ("dialog verified"). Paste Link
(L), which pastes at once, is read back and undone like any other paste. Each dialog row
also says how the dialog was tied to the scratch workbook (a sheet by the window it sits
on; a dialog window by having opened after the test's own press), and the first one lists which letters' titles
and the "Transpose" marker were found. The Alt E S operation checks (O, D, S, M, I) paste 3
onto 10, so each leaves its own number (3, 13, 7, 30, 3.33).

The last one runs no sequence at all: it re-reads where the ribbon badges go and checks
that every menu path and ribbon control in the file matches exactly one thing in Excel
(a few seconds).

## Narrow windows and a collapsed ribbon

The letters are the same at every window size, as on Windows. When the window is so narrow
that Office folds a ribbon group into one button (Alignment, Number, Font...), typing the
letters of a control inside it opens that group, presses the control and closes the group
again (a drop-down or box asked for stays open). A typed command opens only one group: the
one the control is known to sit in, else the first group button shown; if the control is not
in it, that group is closed and nothing else is tried (within the action's own time limit).
The key hints, when showing a drop-down's items, may try up to six groups, best guess first,
within about 1 s. Only buttons named after
one of the tab's groups are ever opened, and nothing named like a command in the sequence
file (so a group sharing a command's name, such as Page Setup, is not reached yet). Every group opened and not used is closed with
its own cancel action, never with a key press. With the ribbon collapsed to its tab names,
a tab letter presses the tab even when it is already selected, so its commands show (at most
once in 4 s per window, and only with the app in front); AltPath does not fold the ribbon
back afterwards: close it yourself as usual.

Collapsed groups get KeyTips of their own, as on Windows: after a tab's letter each
collapsed group button on it shows a badge of "Z" plus a letter, and typing it opens that
group and shows its controls' badges with their normal letters. On Excel's Home tab:
Alignment ZA, Cells ZC, Font ZF, Number ZN, Styles ZS, Editing ZE, Clipboard ZL, Analysis
ZY, and on its View tab Show ZS (collapsed even in a wide window); on Word's Home: Clipboard ZC, Font ZF, Paragraph ZP, Styles ZS, Editing ZE, Voice ZV;
on PowerPoint's Home: Clipboard ZC, Slides ZS, Font ZF, Paragraph ZP, Drawing ZD, Editing
ZE, Voice ZV. These letters are AltPath's own (Windows' could not be confirmed). The rule:
each group takes Z plus the first letter of its name that no group before it on that tab
took, then the next letter of its name, then A-Z; the letters never depend on the window's
width. Should a tab ever use Z itself, its groups move to the next letter back that the tab
does not use (Y, X...), so they never clash with a command. After opening, the letters
typed are back at the tab's level: Alt, H, Z, A, then A C centres the text, exactly like
Alt, H, A, C, which keeps working without the Z step. Esc closes the open group and stays on
the tab (where the group badges show again); the next Esc leaves the tab as before.

A group's button is read a moment after the tab's letter (and again each time you come back
to the tab). Z typed after a tab's letter waits for a group letter even before that reading
is done: the letter after it opens its group once the reading lands, or beeps if there is no
such group, and it never runs one of the tab's own commands (Esc steps back from Z). Keys
typed after that letter before the reading lands beep and are dropped, never run: typing
very fast (within about a second of the tab's letter), you may need to retype the
control's letters once the group has opened. Once the reading has found no collapsed groups (a wide window), Z
just beeps and you stay on the tab, as before; a reading that failed or ran out of time
counts as not known, so Z still waits. While a group is open the other groups' badges are hidden: Z still waits for
a group letter, but whatever follows it beeps and nothing changes (Esc steps back from Z,
and the next Esc closes the open group). If the group cannot be opened (the window was
widened, or the ribbon could not be read in time), you hear a beep and stay on the tab. A
click ends Alt mode and closes any group or drop-down the letters opened, as Esc does; click
the group's button again to open it yourself. If an open group closes (Office closed it, or
a control typed next was not in it), Alt mode stops counting it open and does not open it
again.
Icon-only buttons that a narrow ribbon leaves without a title get their badge on the ribbon
too (matched by their help text, only when no control carries the name itself).

None of this has been seen working in a narrow window yet. To check, with the Mac left
alone (it waits for 30 idle seconds, like the self-test, and refuses a full-screen window):

    dist/AltPath.app/Contents/MacOS/AltPath --probe-narrow [--app excel|word|powerpoint]

It makes a scratch file the way the self-test does, sets its window to 1400, 1100, 900, 750
and 600 points wide, and at each width writes what Accessibility shows on every main tab
(and inside each collapsed group on Home) to `dist/narrow-probe/<app>/width-<w>.txt`, with
the badges the app would draw at that width: each tab's control badges and group KeyTips
with their positions, and on Home, with each group opened the way its KeyTip opens it, the
badges inside and whether they fall inside the group's frame. Then it runs the self-test's
checks for some Home entries in groups that collapse first and writes pass/fail per width to `dist/narrow-probe/<app>/results.md`. It puts the window back, closes
the scratch file unsaved, and quits the app only if it started it and nothing else is open.

## Still to check with real Excel

Each Option tap writes a line to the log (see below) saying whether it was accepted and
what focus the app saw, which is how to check these.

- The formula bar, the Name box and the ribbon search box: does an Option tap stay out of
  Alt mode?
- Spotlight (or a similar pop-up) open on top of Excel: same question.
- An Excel dialog (for example Format Cells) open: same question.
- The Find & Replace window is an ordinary window to macOS. With the cursor in its
  "Find what" box an Option tap should be ignored; with one of its buttons focused Alt
  mode can start, and a sequence then acts on the worksheet selection.
- In every case where Alt mode does start by mistake, the expected result is that the next
  letter is swallowed, not typed, and nothing else happens. That also needs confirming.
- Tap Option, then press Caps Lock, Shift or Fn/Globe, then a letter: Alt mode should still
  be on and the letter should not be typed.
- How the badges look: the self-test confirmed that every badge's control was found and
  where (the "KeyTip positions" table in `SELFTEST.md`), and that showing them leaves the
  keyboard with Excel, but nobody has looked at them. To check by eye: are they readable
  in light and dark mode, do they sit on the right controls, do they follow when a tab
  letter is typed, and do they behave in full screen, on a second display, with the
  ribbon collapsed and with a narrow window. The same goes for the floating panel.
- The drop-downs opened by Alt H H (fill colour) and Alt H F C (font colour): the test
  confirmed they open; choosing a colour with the arrow keys and Return was not tried.
- Typing sequences by hand: the self-test ran every action, but not through real key
  presses, and not with the app's own "control Excel" permission (see above).

## Quit or remove

- Quit: menu bar icon > **Quit AltPath**. When the app is not running it
  cannot affect the keyboard.
- Remove: quit, delete the `~/Projects/AltPath` folder, and remove
  AltPath from the Accessibility list in System Settings.

## See what it is doing (optional)

    /usr/bin/log stream --predicate 'subsystem == "app.altitudekeys.Altitude"'

Only Alt-mode letters are logged, never ordinary typing.

## What has been checked

- The app builds without warnings and `swift test` passes. The tests cover the
  key-handling rules with simulated key events, the sequence file (it loads, nothing
  clashes, every entry has a name, every switched-off entry has a reason, every
  switched-on entry has a self-test pass for exactly the action it has now), the rule
  that keys are held back while an action is running, the hint panel's contents for every
  step, which keys get a ribbon badge and where, and how each kind of action is chosen.
- In real Excel 16.115 on macOS 26, by hand (step 2): Option taps are detected, "Alt H O I"
  was recognised, Alt mode starts on a selected cell and does not start while typing in
  a cell.
- By the self-test, in real Excel: every sequence's action, on a scratch workbook, with
  the result read back and, where Excel can undo, undone again. `SELFTEST.md` has one
  row per sequence. The test also showed the
  real hint panel and the real ribbon badges over Excel and confirmed Excel stayed the
  front app with the same window and the worksheet still holding the keyboard, and it
  lists where on the ribbon each badge's control was found.
- Not checked: the list under "Still to check with real Excel".

## Giving it to someone else

Public releases come from `~/Projects/_shared/release-app.sh VERSION` (see `_shared/README.md`):
a universal app signed with the "Mark Veltre Apps" certificate, `AltPath.dmg` for new people
and a signed update for everyone else. Add the version's notes to `Resources/WhatsNew.json` first.
New people open the .dmg, drag AltPath to Applications and follow `How to Install.txt` inside it
(Open Anyway in Privacy & Security, then switch on Accessibility).

From 1.1 on, copies update themselves: the new version downloads quietly and installs when the
Mac has been idle for a minute (never mid key sequence) or when AltPath quits, then shows
"What's New". Menu: **Install Updates Automatically** (off = ask first) and **What's New…**.
The release certificate stays the same, so the Accessibility permission survives updates.
`./build.sh` builds never update themselves.

Icon: `swift Support/make-icon.swift icon.png` draws it; an iconset made from that with
`sips`, run through `iconutil -c icns`, gives `Support/AppIcon.icns`.

## Updating this Mac after a change

    ./build.sh --install

Builds, quits the running AltPath, replaces `/Applications/AltPath.app` and starts it
again. The keyboard permission stays on (same signing certificate and bundle id). Other
people's copies update from public releases (see above).

## Word and PowerPoint

`Resources/sequences-word.json` and `Resources/sequences-powerpoint.json` hold the Windows
KeyTips for every ribbon tab of Word and PowerPoint, matched to the Mac ribbon. This first
round covers ribbon buttons, drop-downs (opened) and boxes (cursor put in); drop-down items
and menu-bar commands are not mapped yet. Excel's checks cannot run there, so the gate is
the "badge = button" rule: a sequence is on only if its control was found exactly once on
the real ribbon:

    dist/AltPath.app/Contents/MacOS/AltPath --self-test --app word
    dist/AltPath.app/Contents/MacOS/AltPath --self-test --app powerpoint

Each opens a blank scratch document, looks every control up without pressing it, closes
the scratch document without saving, and writes `Resources/selftest-results-<app>.json` and
`SELFTEST-<app>.md`. Run `./build.sh` afterwards. Many control letters come from a single
web source; those entries say "Control letter unverified".
