# Self-test results

Last written by `WinKeysForExcel --self-test` on Nov 21, 2026 at 5:04 PM, Excel 16.115. A run of only some sequences replaces just their rows; the workbook lists below are from the last run.
Every action was run through the same code the keyboard uses, on a scratch workbook the test created itself. This page is written from `Resources/selftest-results.json`, the file the app itself consults: a sequence is only switched on if that file holds a pass for the entry exactly as it is written in `sequences.json`.

- Open workbooks before: Book1
- Scratch workbook created by the test: Book11
- Open workbooks after: Book1
- The scratch workbook was closed without saving and the list of open workbooks is unchanged.
- Hint panel and KeyTip overlay: OK: panel shown=true, overlay shown=true with 42 badges, Excel still the front app=true, same Excel window focused=true, Excel's focused element before/after=AXLayoutArea/AXLayoutArea, a hint window became key or the app became active=false, flash hid itself=true
- Totals: 7 FAIL, 93 dialog verified, 112 located, 75 not run, 132 pass, 12 unverified

What the results mean: **pass** = the effect was read back from the scratch workbook, was right, was not there before the action, and (for everything Excel can undo) Edit > Undo put the sheet back as it was. **dialog verified** = the expected dialog, menu or edit box opened and was closed again without changing anything. **unverified** = the action ran without an error and changed no cell, but Excel offers no way to read its effect back. **FAIL**, **unverified** and **not run** = the sequence stays switched off.

| Keys | What it does | Route | Result | Detail |
|------|--------------|-------|--------|--------|
| H V V | Paste values | Menu bar, then dialog options | pass | read back "3/General/false" (before: "/General/false"); "Undo Paste Special" put the sheet back |
| H V F | Paste formulas | Menu bar, then dialog options | pass | read back "=C1+D1/General/false" (before: "/General/false"); "Undo Paste Special" put the sheet back |
| H V R | Paste formatting | Menu bar, then dialog options | pass | read back "0.00/true" (before: "General/true"); "Undo Paste Special" put the sheet back |
| H V T | Paste transposed | Menu bar, then dialog options | pass | read back "true/" (before: "false/"); "Undo Paste Special" put the sheet back |
| H V S | Paste Special dialog | Menu bar | dialog verified | "Paste Special" opened; read back "" (before: "") |
| H O I | AutoFit column width | Menu bar | pass | read back "true/true" (before: "false/true"); "Undo Column Width" put the sheet back |
| H O A | AutoFit row height | Menu bar | pass | read back "true/true" (before: "false/true"); "Undo Row Height" put the sheet back |
| H O W | Column width dialog | Menu bar | dialog verified | "Column Width" opened |
| H O H | Row height dialog | Menu bar | dialog verified | "Row Height" opened |
| H O R | Rename sheet | Menu bar | dialog verified | an edit box took the keyboard; read back "T13" (before: "T13") |
| H O E | Format Cells dialog | Menu bar | dialog verified | "Format Cells" opened |
| H O U R | Hide rows | Menu bar | pass | read back "truetruefalsefalse" (before: "falsefalsefalsefalse"); "Undo Row Height" put the sheet back |
| H O U C | Hide columns | Menu bar | pass | read back "truefalsefalse" (before: "falsefalsefalse"); "Undo Column Width" put the sheet back |
| H O U O | Unhide rows | Menu bar | pass | read back "falsetrue" (before: "truetrue"); "Undo Row Height" put the sheet back |
| H O U L | Unhide columns | Menu bar | pass | read back "truefalse" (before: "truetrue"); "Undo Column Width" put the sheet back |
| H I R | Insert sheet rows | Menu bar | pass | read back "/a2b2c2" (before: "a2b2c2/a3b3c3"); "Undo Insert Rows" put the sheet back |
| H I C | Insert sheet columns | Menu bar | pass | read back "/b1b2b3" (before: "b1b2b3/c1c2c3"); "Undo Insert Columns" put the sheet back |
| H I I | Insert cells dialog | Menu bar | dialog verified | "Insert" opened |
| H I S | Insert sheet | Menu bar | pass | read back "1 more sheet, 1 more worksheet" (before: "0 more sheet, 0 more worksheet"); "Undo Insert Worksheet" put the sheet back |
| H D R | Delete sheet rows | Ribbon drop-down item | pass | read back "a3b3c3/" (before: "a2b2c2/a3b3c3"); "Undo Delete" put the sheet back |
| H D C | Delete sheet columns | Ribbon drop-down item | pass | read back "c1c2c3/" (before: "b1b2b3/c1c2c3"); "Undo Delete" put the sheet back |
| H D D | Delete cells dialog | Menu bar | dialog verified | "Delete" opened |
| H D S | Delete sheet (Excel asks first if it has data) | Menu bar | pass | read back "deleted, true" (before: "still there"); no undo: Excel cannot undo deleting a sheet (nor can it on Windows) (the Edit menu shows "Can't Undo") |
| H B A | All borders | Ribbon drop-down item | pass | read back "continuous/continuous/border weight thin/border weight thin" (before: "line style none/line style none/border weight thin/border weight thin"); "Undo Borders" put the sheet back |
| H B S | Outside borders | Ribbon drop-down item | pass | read back "continuous/border weight thin/continuous/border weight thin/line style none" (before: "line style none/border weight thin/line style none/border weight thin/line style none"); "Undo Borders" put the sheet back |
| H B T | Thick outside borders | Ribbon drop-down item | pass | read back "continuous/border weight medium/border weight medium/line style none" (before: "line style none/border weight thin/border weight thin/line style none"); "Undo Borders" put the sheet back |
| H B P | Top border | Ribbon drop-down item | pass | read back "continuous/continuous/border weight thin/line style none/line style none" (before: "line style none/line style none/border weight thin/line style none/line style none"); "Undo Borders" put the sheet back |
| H B O | Bottom border | Ribbon drop-down item | pass | read back "continuous/continuous/border weight thin/line style none/line style none" (before: "line style none/line style none/border weight thin/line style none/line style none"); "Undo Borders" put the sheet back |
| H B L | Left border | Ribbon drop-down item | pass | read back "continuous/continuous/border weight thin/line style none/line style none" (before: "line style none/line style none/border weight thin/line style none/line style none"); "Undo Borders" put the sheet back |
| H B R | Right border | Ribbon drop-down item | pass | read back "continuous/continuous/border weight thin/line style none/line style none" (before: "line style none/line style none/border weight thin/line style none/line style none"); "Undo Borders" put the sheet back |
| H B N | No border | Ribbon drop-down item | pass | read back "line style none/line style none/line style none/line style none" (before: "continuous/continuous/continuous/continuous"); "Undo Borders" put the sheet back |
| H H | Fill colour menu | Ribbon drop-down | dialog verified | drop-down with "No Fill" opened |
| H F C | Font colour menu | Ribbon drop-down | dialog verified | drop-down with "Automatic" opened |
| H F P | Format painter | Ribbon button | dialog verified | ribbon button "Format" switched on |
| H F D F | Find dialog | Menu bar | dialog verified | "Find & Replace" opened with "Find" selected |
| H F D R | Replace dialog | Menu bar | dialog verified | "Find & Replace" opened with "Replace" selected |
| H F D G | Go To dialog | Menu bar | dialog verified | "Go To" opened |
| H F D S | Go To Special dialog | Menu bar, then dialog options | dialog verified | "Go To Special" opened |
| H 1 | Bold on/off | Ribbon button | pass | on: read back "true/false/underline style none" (before: "false/false/underline style none"); "Undo Bold" put the sheet back; off: read back "false/false/underline style none" (before: "true/false/underline style none"); "Undo Bold" put the sheet back |
| H 2 | Italic on/off | Ribbon button | pass | read back "false/true/underline style none" (before: "false/false/underline style none"); "Undo Italic" put the sheet back |
| H 3 U | Underline on/off | Ribbon drop-down item | pass | on: read back "false/false/underline style single" (before: "false/false/underline style none"); "Undo Underline" put the sheet back; off: read back "false/false/underline style none" (before: "false/false/underline style single"); "Undo Underline" put the sheet back |
| H K | Comma style | Ribbon button | pass | read back "_(* #,##0.00_);_(* (#,##0.00);_(* "-"??_);_(@_)" (before: "General"); "Undo Style" put the sheet back |
| H P | Percent style | Ribbon button | pass | read back "0%" (before: "General"); "Undo Style" put the sheet back |
| H A N | Accounting format menu | Ribbon drop-down | dialog verified | drop-down with "More Accounting Formats..." opened |
| H 0 | Increase decimal | Ribbon button | pass | read back "0.00" (before: "0.0"); "Undo Format Cells" put the sheet back |
| H 9 | Decrease decimal | Ribbon button | pass | read back "0" (before: "0.0"); "Undo Format Cells" put the sheet back |
| H A L | Align left | Ribbon button | pass | read back "horizontal align left/false" (before: "horizontal align general/false"); "Undo Left Alignment" put the sheet back |
| H A C | Align centre | Ribbon button | pass | read back "horizontal align center/false" (before: "horizontal align general/false"); "Undo Center Alignment" put the sheet back |
| H A R | Align right | Ribbon button | pass | read back "horizontal align right/false" (before: "horizontal align general/false"); "Undo Right Alignment" put the sheet back |
| H A T | Align top | Ribbon button | pass | read back "vertical alignment top" (before: "vertical alignment bottom"); "Undo Top Alignment" put the sheet back |
| H A M | Align middle | Ribbon button | pass | read back "vertical alignment center" (before: "vertical alignment bottom"); "Undo Center Vertically Alignment" put the sheet back |
| H A B | Align bottom | Ribbon button | pass | read back "vertical alignment bottom" (before: "vertical alignment top"); "Undo Bottom Alignment" put the sheet back |
| H M C | Merge and centre on/off | Ribbon button | pass | on: read back "true/horizontal align center/t" (before: "false/horizontal align general/t"); "Undo Merge Cells" put the sheet back; off: read back "false" (before: "true"); "Undo Merge Cells" put the sheet back |
| H M U | Unmerge cells | Ribbon drop-down item | pass | read back "false" (before: "true"); "Undo Merge Cells" put the sheet back |
| H W | Wrap text on/off | Ribbon drop-down item | pass | on: read back "true/false" (before: "false/false"); "Undo Wrap Text" put the sheet back; off: read back "false" (before: "true"); "Undo Wrap Text" put the sheet back |
| H E A | Clear all | Menu bar | pass | read back "/General" (before: "5.0/0.00"); "Undo Clear" put the sheet back |
| H E F | Clear formats | Menu bar | pass | read back "true/General" (before: "true/0.00"); "Undo Clear" put the sheet back |
| H E C | Clear contents | Menu bar | pass | read back "/0.00" (before: "5.0/0.00"); "Undo Clear" put the sheet back |
| H S S | Sort A to Z | Ribbon drop-down item | pass | read back "nameabctrue" (before: "namecabfalse"); "Undo Sort" put the sheet back |
| H S O | Sort Z to A | Ribbon drop-down item | pass | read back "namecbatrue" (before: "nameacbfalse"); "Undo Sort" put the sheet back |
| H S U | Custom sort dialog | Menu bar | dialog verified | "Sort" opened |
| H S F | Filter on/off | Menu bar | pass | on: read back "true" (before: "false"); "Undo AutoFilter On" put the sheet back; off: read back "false" (before: "true"); "Undo AutoFilter Off" put the sheet back |
| H S C | Clear filter | Menu bar | pass | read back "falsetrue" (before: "truetrue"); "Undo Show All" put the sheet back |
| A S A | Sort A to Z | Ribbon drop-down item | pass | read back "nameabctrue" (before: "namecabfalse"); "Undo Sort" put the sheet back |
| A S D | Sort Z to A | Ribbon drop-down item | pass | read back "namecbatrue" (before: "nameacbfalse"); "Undo Sort" put the sheet back |
| A S S | Sort dialog | Menu bar | dialog verified | "Sort" opened |
| A T | Filter on/off | Menu bar | pass | on: read back "true" (before: "false"); "Undo AutoFilter On" put the sheet back; off: read back "false" (before: "true"); "Undo AutoFilter Off" put the sheet back |
| A C | Clear filter | Menu bar | pass | read back "falsetrue" (before: "truetrue"); "Undo Show All" put the sheet back |
| A G G | Group dialog | Menu bar | dialog verified | "Group" opened |
| A U U | Ungroup dialog | Menu bar | dialog verified | "Ungroup" opened |
| A J | Show detail | Menu bar | pass | read back "falsefalse" (before: "truetrue"); "Undo Show/Hide Detail" put the sheet back |
| A H | Hide detail | Menu bar | pass | read back "truetruefalse" (before: "falsefalsefalse"); "Undo Expand/Collapse" put the sheet back |
| A V V | Data validation dialog | Menu bar | dialog verified | "Data Validation" opened |
| A E | Text to Columns dialog | Menu bar | dialog verified | "Convert Text to Columns Wizard - Step 1 of 3" opened |
| A M | Remove Duplicates dialog | Menu bar | dialog verified | "Remove Duplicates" opened |
| M P | Trace precedents | Built-in view command | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); read back "=A1+B11" (before: "=A1+B11") |
| M D | Trace dependents | Built-in view command | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); read back "=A1+B11" (before: "=A1+B11") |
| M A A | Remove all arrows | Built-in view command | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); read back "=A1+B11" (before: "=A1+B11") |
| M H | Show formulas on/off | Built-in view command | pass | on: read back "true" (before: "false"); a view setting: not on Excel's undo list (nor is it on Windows); off: read back "false" (before: "true"); a view setting: not on Excel's undo list (nor is it on Windows) |
| M N | Name Manager | Menu bar | dialog verified | "Name Manager" opened |
| M M D | Define name dialog | Menu bar | dialog verified | "New Name" opened |
| N V T | PivotTable dialog | Menu bar | dialog verified | "Create PivotTable" opened |
| W F F | Freeze panes on/off | Built-in view command | pass | on: read back "true21" (before: "false00"); a view setting: not on Excel's undo list (nor is it on Windows); off: read back "false" (before: "true"); a view setting: not on Excel's undo list (nor is it on Windows) |
| W F R | Freeze top row | Built-in view command | pass | read back "true10" (before: "false00"); a view setting: not on Excel's undo list (nor is it on Windows) |
| W F C | Freeze first column | Built-in view command | pass | read back "true01" (before: "false00"); a view setting: not on Excel's undo list (nor is it on Windows) |
| W V G | Gridlines on/off | Built-in view command | pass | on: read back "falsetrue" (before: "truetrue"); a view setting: not on Excel's undo list (nor is it on Windows); off: read back "truetrue" (before: "falsetrue"); a view setting: not on Excel's undo list (nor is it on Windows) |
| W Q | Zoom dialog | Menu bar | dialog verified | "Zoom" opened |
| W J | Zoom to 100% | Built-in view command | pass | read back "true" (before: "false"); a view setting: not on Excel's undo list (nor is it on Windows) |
| W G | Zoom to selection | Built-in view command | pass | read back "true" (before: "false"); a view setting: not on Excel's undo list (nor is it on Windows) |
| P S P | Page Setup dialog | Menu bar | dialog verified | "Page Setup" opened |
| F P | Print (with preview) | Menu bar | dialog verified | "Print" opened |
| E S V | Paste Special: Values (press Return to paste) | Menu bar, then dialog options | pass | "Paste Special" opened with "Values" selected; read back "3/General/false" (before: "/General/false"); "Undo Paste Special" put the sheet back |
| E S F | Paste Special: Formulas (press Return to paste) | Menu bar, then dialog options | pass | "Paste Special" opened with "Formulas" selected; read back "=C1+D1/General/false" (before: "/General/false"); "Undo Paste Special" put the sheet back |
| E S T | Paste Special: Formats (press Return to paste) | Menu bar, then dialog options | pass | "Paste Special" opened with "Formats" selected; read back "0.00/true" (before: "General/true"); "Undo Paste Special" put the sheet back |
| E S W | Paste Special: Column widths (press Return to paste) | Menu bar, then dialog options | pass | "Paste Special" opened with "Column widths" selected; read back "true/" (before: "false/"); "Undo Paste Special" put the sheet back |
| E S E | Paste Special: Transpose (press Return to paste) | Menu bar, then dialog options | pass | "Paste Special" opened with "Transpose" selected; read back "true/" (before: "false/"); "Undo Paste Special" put the sheet back |
| E D | Delete cells dialog | Menu bar | dialog verified | "Delete" opened |
| E A A | Clear all | Menu bar | pass | read back "/General" (before: "5.0/0.00"); "Undo Clear" put the sheet back |
| E A F | Clear formats | Menu bar | pass | read back "true/General" (before: "true/0.00"); "Undo Clear" put the sheet back |
| E A C | Clear contents | Menu bar | pass | read back "/0.00" (before: "5.0/0.00"); "Undo Clear" put the sheet back |
| E L | Delete sheet (Excel asks first if it has data) | Menu bar | pass | read back "deleted, true" (before: "still there"); no undo: Excel cannot undo deleting a sheet (nor can it on Windows) (the Edit menu shows "Can't Undo") |
| E M | Move or copy sheet dialog | Menu bar | dialog verified | "Move or Copy" opened |
| E I D | Fill down | Menu bar | pass | read back "true//" (before: "false//"); "Undo Fill" put the sheet back |
| E I R | Fill right | Menu bar | pass | read back "true//" (before: "false//"); "Undo Fill" put the sheet back |
| E F | Find dialog | Menu bar | dialog verified | "Find & Replace" opened with "Find" selected |
| E E | Replace dialog | Menu bar | dialog verified | "Find & Replace" opened with "Replace" selected |
| E G | Go To dialog | Menu bar | dialog verified | "Go To" opened |
| I R | Insert rows | Menu bar | pass | read back "/a2b2c2" (before: "a2b2c2/a3b3c3"); "Undo Insert Rows" put the sheet back |
| I C | Insert columns | Menu bar | pass | read back "/b1b2b3" (before: "b1b2b3/c1c2c3"); "Undo Insert Columns" put the sheet back |
| I W | Insert sheet | Menu bar | pass | read back "1 more sheet, 1 more worksheet" (before: "0 more sheet, 0 more worksheet"); "Undo Insert Worksheet" put the sheet back |
| I E | Insert cells dialog | Menu bar | dialog verified | "Insert" opened |
| I N D | Define name dialog | Menu bar | dialog verified | "New Name" opened |
| O E | Format Cells dialog | Menu bar | dialog verified | "Format Cells" opened |
| O C A | AutoFit column width | Menu bar | pass | read back "true/true" (before: "false/true"); "Undo Column Width" put the sheet back |
| O C W | Column width dialog | Menu bar | dialog verified | "Column Width" opened |
| O C H | Hide columns | Menu bar | pass | read back "truefalsefalse" (before: "falsefalsefalse"); "Undo Column Width" put the sheet back |
| O C U | Unhide columns | Menu bar | pass | read back "truefalse" (before: "truetrue"); "Undo Column Width" put the sheet back |
| O R A | AutoFit row height | Menu bar | pass | read back "true/true" (before: "false/true"); "Undo Row Height" put the sheet back |
| O R E | Row height dialog | Menu bar | dialog verified | "Row Height" opened |
| O R H | Hide rows | Menu bar | pass | read back "truetruefalsefalse" (before: "falsefalsefalsefalse"); "Undo Row Height" put the sheet back |
| O R U | Unhide rows | Menu bar | pass | read back "falsetrue" (before: "truetrue"); "Undo Row Height" put the sheet back |
| O H R | Rename sheet | Menu bar | dialog verified | an edit box took the keyboard; read back "T154" (before: "T154") |
| D S | Sort dialog | Menu bar | dialog verified | "Sort" opened |
| D F F | Filter on/off | Menu bar | pass | on: read back "true" (before: "false"); "Undo AutoFilter On" put the sheet back; off: read back "false" (before: "true"); "Undo AutoFilter Off" put the sheet back |
| D L | Data validation dialog | Menu bar | dialog verified | "Data Validation" opened |
| D E | Text to Columns dialog | Menu bar | dialog verified | "Convert Text to Columns Wizard - Step 1 of 3" opened |
| D G G | Group dialog | Menu bar | dialog verified | "Group" opened |
| D G U | Ungroup dialog | Menu bar | dialog verified | "Ungroup" opened |
| D P | PivotTable dialog | Menu bar | dialog verified | "Create PivotTable" opened |
| V Z | Zoom dialog | Menu bar | dialog verified | "Zoom" opened |
| T U T | Trace precedents | Built-in view command | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); read back "=A1+B11" (before: "=A1+B11") |
| T U D | Trace dependents | Built-in view command | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); read back "=A1+B11" (before: "=A1+B11") |
| T U A | Remove all arrows | Built-in view command | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); read back "=A1+B11" (before: "=A1+B11") |
| M F | Insert Function | Ribbon button | located | "Insert Function" found exactly once on the Formulas tab; not pressed |
| M U S | AutoSum: Sum | Ribbon drop-down item | pass | read back "=SUM(B1:B3)" (before: ""); "Undo Typing 'Entry' in B1:B4" put the sheet back |
| M U A | AutoSum: Average | Ribbon drop-down item | pass | read back "=AVERAGE(B1:B3)" (before: ""); "Undo Typing 'Entry' in B1:B4" put the sheet back |
| M U C | AutoSum: Count Numbers | Ribbon drop-down item | pass | read back "=COUNT(B1:B3)" (before: ""); "Undo Typing 'Entry' in B1:B4" put the sheet back |
| M U M | AutoSum: Max | Ribbon drop-down item | pass | read back "=MAX(B1:B3)" (before: ""); "Undo Typing 'Entry' in B1:B4" put the sheet back |
| M U I | AutoSum: Min | Ribbon drop-down item | pass | read back "=MIN(B1:B3)" (before: ""); "Undo Typing 'Entry' in B1:B4" put the sheet back |
| M U F | AutoSum: More Functions | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| M R | Recently Used functions menu | Ribbon drop-down | located | "Recently Used" found exactly once on the Formulas tab; not pressed |
| M I | Financial functions menu | Ribbon drop-down | located | "Financial" found exactly once on the Formulas tab; not pressed |
| M L | Logical functions menu | Ribbon drop-down | located | "Logical" found exactly once on the Formulas tab; not pressed |
| M T | Text functions menu | Ribbon drop-down | located | "Text" found exactly once on the Formulas tab; not pressed |
| M E | Date & Time functions menu | Ribbon drop-down | located | "Date & Time" found exactly once on the Formulas tab; not pressed |
| M O | Lookup & Reference functions menu | Ribbon drop-down | located | "Lookup & Reference" found exactly once on the Formulas tab; not pressed |
| M G | Math & Trig functions menu | Ribbon drop-down | located | "Math & Trig" found exactly once on the Formulas tab; not pressed |
| M Q S | More Functions: Statistical | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| M Q E | More Functions: Engineering | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| M Q C | More Functions: Cube | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| M Q I | More Functions: Information | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| M Q W | More Functions: Web | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| M M A | Apply Names | Ribbon drop-down item | dialog verified | "Apply Names" opened |
| M S P | Use in Formula: Paste Names | Ribbon drop-down item | dialog verified | "Paste Name" opened |
| M C | Create names from selection | Ribbon button | located | "Create from Selection" found exactly once on the Formulas tab; not pressed |
| M A P | Remove precedent arrows | Ribbon drop-down item | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); read back "=A1+B11" (before: "=A1+B11") |
| M A D | Remove dependent arrows | Ribbon drop-down item | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); read back "=A1+B11" (before: "=A1+B11") |
| M K K | Error Checking dialog | Ribbon drop-down item | dialog verified | "Error Checking" opened |
| M K E | Trace Error | Ribbon drop-down item | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); read back "=1/A1" (before: "=1/A1") |
| M K C | Circular References | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| M V | Evaluate Formula | None | not run | Not in Mac Excel |
| M W | Watch Window on/off | Ribbon button | located | "Watch Window" found exactly once on the Formulas tab; not pressed |
| M X A | Calculation: Automatic | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| M X E | Calculation: Automatic except data tables (Partial) | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| M X M | Calculation: Manual | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| M B | Calculate Now | Ribbon button | located | "Calculate Now" found exactly once on the Formulas tab; not pressed |
| M J | Calculate Sheet | Ribbon button | located | "Calculate Sheet" found exactly once on the Formulas tab; not pressed |
| P T H B | Browse for themes | Ribbon drop-down item | dialog verified | "Choose Theme or Themed Document" opened |
| P T H A | Save current theme | Ribbon drop-down item | dialog verified | "Save Current Theme" opened |
| P T C | Colors menu | Ribbon drop-down | located | "Colors" found exactly once on the Page Layout tab; not pressed |
| P T F | Fonts menu | Ribbon drop-down | located | "Fonts" found exactly once on the Page Layout tab; not pressed |
| P T E | Theme effects | None | not run | Not in Mac Excel |
| P M A | Custom margins | Ribbon drop-down item | dialog verified | "Page Setup" opened with "Margins" selected |
| P O | Orientation menu | Ribbon drop-down | located | "Orientation" found exactly once on the Page Layout tab; not pressed |
| P S Z | Size menu | Ribbon drop-down | located | "Size" found exactly once on the Page Layout tab; not pressed |
| P R S | Set print area | Ribbon drop-down item | pass | read back "$B$2:$C$3" (before: "none"); "Undo Set Print Area" put the sheet back |
| P R C | Clear print area | Ribbon drop-down item | pass | read back "none" (before: "$B$2:$C$3"); "Undo Set Print Area" put the sheet back |
| P B I | Insert page break | Ribbon drop-down item | pass | read back "true/false" (before: "false/false"); "Undo Insert Page Break" put the sheet back |
| P B R | Remove page break | Ribbon drop-down item | pass | read back "false/false" (before: "true/false"); "Undo Remove Page Break" put the sheet back |
| P B A | Reset all page breaks | Ribbon drop-down item | pass | read back "false/false" (before: "true/true"); "Undo Reset All Page Breaks" put the sheet back |
| P G | Sheet background picture | Ribbon button | located | "Background" found exactly once on the Page Layout tab; not pressed |
| P I | Print titles | Ribbon button | located | "Print Titles" found exactly once on the Page Layout tab; not pressed |
| P S O | Page Setup dialog (Sheet Options launcher) | Ribbon button | located | "Page Setup" found exactly once on the Page Layout tab; not pressed |
| P W | Scale to fit: width | Ribbon box | located | "Width:" found exactly once on the Page Layout tab; not pressed |
| P H | Scale to fit: height | Ribbon box | located | "Height:" found exactly once on the Page Layout tab; not pressed |
| P X | Scale to fit: scale | None | not run | Not in Mac Excel |
| P V G | View gridlines on/off | Ribbon button | located | "View@View Gridlines" found exactly once on the Page Layout tab; not pressed |
| P P G | Print gridlines on/off | Ribbon button | located | "Print@Print Gridlines" found exactly once on the Page Layout tab; not pressed |
| P V H | View headings on/off | Ribbon button | located | "View@View Headings" found exactly once on the Page Layout tab; not pressed |
| P P H | Print headings on/off | Ribbon button | located | "Print@Print Headings" found exactly once on the Page Layout tab; not pressed |
| P A F | Bring forward | None | not run | Not in Mac Excel |
| P A E | Send backward | None | not run | Not in Mac Excel |
| P A P | Selection pane | None | not run | Not in Mac Excel |
| P A A | Align objects | None | not run | Not in Mac Excel |
| P A G | Group objects | None | not run | Not in Mac Excel |
| P A Y | Rotate objects | None | not run | Not in Mac Excel |
| A P N | Get Data menu | Ribbon drop-down | located | "Get Data (Power Query)" found exactly once on the Data tab; not pressed |
| A F T | From Text/CSV | None | not run | Not in Mac Excel |
| A F W | From Web | None | not run | Not in Mac Excel |
| A P T | From Table/Range | None | not run | Not in Mac Excel |
| A P R | Recent Sources | None | not run | Not in Mac Excel |
| A X | Existing Connections | None | not run | Not in Mac Excel |
| A R A | Refresh All | Ribbon drop-down item | unverified | ran without an error; the scratch workbook has no data connections, so Refresh All has nothing to refresh; adding one needs an outside file or network source; read back "true" (before: "true") |
| A R R | Refresh | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| A R S | Refresh Status | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| A R C | Cancel Refresh | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| A R O | Connection Properties | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| A O | Queries & Connections | Ribbon button | located | "Queries & Connections" found exactly once on the Data tab; not pressed |
| A K | Workbook Links | Ribbon button | located | "Workbook Links" found exactly once on the Data tab; not pressed |
| A Y 3 | Reapply filter | Ribbon button | located | "Reapply" found exactly once on the Data tab; not pressed |
| A Q | Advanced Filter | Ribbon button | located | "Advanced" found exactly once on the Data tab; not pressed |
| A F F | Flash Fill | Ribbon button | located | "Flash Fill" found exactly once on the Data tab; not pressed |
| A V I | Circle Invalid Data | Ribbon drop-down item | unverified | ran without an error; validation circles cannot be read back from Excel (no AppleScript property or shape shows them); read back "true" (before: "true") |
| A V R | Clear Validation Circles | Ribbon drop-down item | unverified | ran without an error; validation circles cannot be read back from Excel (no AppleScript property or shape shows them); read back "true" (before: "true") |
| A N | Consolidate | Ribbon button | located | "Consolidate" found exactly once on the Data tab; not pressed |
| A A | Relationships | None | not run | Not in Mac Excel |
| A W S | Scenario Manager | Ribbon drop-down item | dialog verified | "Scenario Manager" opened |
| A W G | Goal Seek | Ribbon drop-down item | dialog verified | "Goal Seek" opened |
| A W T | Data Table | Ribbon drop-down item | dialog verified | "Data Table" opened |
| A F C | Forecast Sheet | None | not run | Not in Mac Excel |
| A G A | Auto Outline | Menu bar | pass | read back "2/1" (before: "1/1"); no undo: Excel for Mac cannot undo outline changes (the Edit menu shows "Can't Undo") (the Edit menu shows "Can't Undo") |
| A U C | Clear Outline | Menu bar | pass | read back "1/1" (before: "2/2"); no undo: Excel for Mac cannot undo outline changes (the Edit menu shows "Can't Undo") (the Edit menu shows "Can't Undo") |
| A B | Subtotal | Ribbon button | located | "Subtotal" found exactly once on the Data tab; not pressed |
| A L | Outline settings | None | not run | Not in Mac Excel |
| A Y 2 | Data Analysis | Ribbon button | located | "Data Analysis" found exactly once on the Data tab; not pressed |
| R S | Spelling | Ribbon button | located | "Spelling" found exactly once on the Review tab; not pressed |
| R E | Thesaurus | Ribbon button | located | "Thesaurus" found exactly once on the Review tab; not pressed |
| R W | Workbook Statistics | Ribbon button | located | "Workbook Statistics" found exactly once on the Review tab; not pressed |
| R A | Check Accessibility menu | Ribbon drop-down | located | "Check Accessibility" found exactly once on the Review tab; not pressed |
| R L | Translate | Ribbon button | located | "Translate" found exactly once on the Review tab; not pressed |
| R G | Show Changes | Ribbon button | located | "Show Changes" found exactly once on the Review tab; not pressed |
| R C | New Comment | Ribbon button | located | "New Comment" found exactly once on the Review tab; not pressed |
| R D | Delete comment | Ribbon button | located | "Delete" found exactly once on the Review tab; not pressed |
| R V | Previous Comment | Ribbon button | located | "Previous Comment" found exactly once on the Review tab; not pressed |
| R N | Next Comment | Ribbon button | located | "Next Comment" found exactly once on the Review tab; not pressed |
| R H | Show Comments | Ribbon button | located | "Show Comments" found exactly once on the Review tab; not pressed |
| R T | Notes | Ribbon button | located | "Notes" found exactly once on the Review tab; not pressed |
| R P S | Protect Sheet | Ribbon button | located | "Protect Sheet" found exactly once on the Review tab; not pressed |
| R P W | Protect Workbook | Ribbon button | located | "Protect Workbook" found exactly once on the Review tab; not pressed |
| R U | Allow Edit Ranges | None | not run | Not in Mac Excel |
| R I | Hide Ink menu | Ribbon drop-down | located | "Hide Ink" found exactly once on the Review tab; not pressed |
| N S P | Recommended PivotTables | Ribbon button | located | "Recommended PivotTables" found exactly once on the Insert tab; not pressed |
| N T | Table | Ribbon button | located | "Table" found exactly once on the Insert tab; not pressed |
| N P | Pictures (open menu) | Ribbon drop-down | located | "Pictures" found exactly once on the Insert tab; not pressed |
| N S H | Shapes (open gallery) | Ribbon drop-down | located | "Shapes" found exactly once on the Insert tab; not pressed |
| N S 3 | 3D Models (open menu) | Ribbon drop-down | located | "3D Models" found exactly once on the Insert tab; not pressed |
| N M | SmartArt (open menu) | Ribbon drop-down | located | "SmartArt" found exactly once on the Insert tab; not pressed |
| N S C | Screenshot (open menu) | Ribbon drop-down | located | "Screenshot" found exactly once on the Insert tab; not pressed |
| N C B | Insert in-cell Checkbox | Ribbon button | located | "Checkbox" found exactly once on the Insert tab; not pressed |
| N R | Recommended Charts | Ribbon drop-down | located | "Recommended Charts" found exactly once on the Insert tab; not pressed |
| N H I | Hierarchy chart (open menu) | Ribbon drop-down | located | "Hierarchy" found exactly once on the Insert tab; not pressed |
| N S A | Statistical chart (open menu) | Ribbon drop-down | located | "Statistical" found exactly once on the Insert tab; not pressed |
| N D | X Y (Scatter) chart (open menu) | Ribbon drop-down | located | "X Y (Scatter)" found exactly once on the Insert tab; not pressed |
| N I 1 | Waterfall chart (open menu) | Ribbon drop-down | located | "Waterfall" found exactly once on the Insert tab; not pressed |
| N S D | Combo chart (open menu) | Ribbon drop-down | located | "Combo" found exactly once on the Insert tab; not pressed |
| N S Z | PivotChart | Ribbon button | located | "PivotChart" found exactly once on the Insert tab; not pressed |
| N S M | 3D Map | None | not run | Not in Mac Excel |
| N S L | Line sparkline | Ribbon drop-down item | dialog verified | "Create Sparklines" opened |
| N S O | Column sparkline | Ribbon drop-down item | dialog verified | "Create Sparklines" opened |
| N S W | Win/Loss sparkline | Ribbon drop-down item | dialog verified | "Create Sparklines" opened |
| N S F | Slicer | Ribbon button | located | "Slicer" found exactly once on the Insert tab; not pressed |
| N S T | Timeline | Ribbon button | located | "Timeline" found exactly once on the Insert tab; not pressed |
| N I 2 | Link (hyperlink) | Ribbon button | located | "Link" found exactly once on the Insert tab; not pressed |
| N X | Text Box | Ribbon button | located | "Text Box" found exactly once on the Insert tab; not pressed |
| N H 1 | Header & Footer | Ribbon button | located | "Header & Footer" found exactly once on the Insert tab; not pressed |
| N W | WordArt (open gallery) | Ribbon drop-down | located | "WordArt" found exactly once on the Insert tab; not pressed |
| N G | Signature Line | None | not run | Not in Mac Excel |
| N J | Object | Ribbon button | located | "Object" found exactly once on the Insert tab; not pressed |
| N E | Equation (open menu) | Ribbon drop-down | located | "Equation" found exactly once on the Insert tab; not pressed |
| N U | Symbol | Ribbon button | located | "Symbol" found exactly once on the Insert tab; not pressed |
| W L | Normal view | Ribbon button | located | "Normal" found exactly once on the View tab; not pressed |
| W I | Page Break Preview | Ribbon button | located | "Page Break Preview" found exactly once on the View tab; not pressed |
| W P | Page Layout view | Ribbon button | located | "Page Layout" found exactly once on the View tab; not pressed |
| W C | Custom Views | Ribbon button | located | "Custom Views" found exactly once on the View tab; not pressed |
| W K | Navigation pane | Ribbon button | located | "Navigation" found exactly once on the View tab; not pressed |
| W R | Ruler on/off | Ribbon button | located | "Ruler" found exactly once on the View tab; not pressed |
| W V F | Formula Bar on/off | Ribbon button | located | "Formula Bar" found exactly once on the View tab; not pressed |
| W V H | Headings on/off | Ribbon button | located | "Headings" found exactly once on the View tab; not pressed |
| W E F | Focus Cell on/off | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| W N | New Window | Ribbon button | located | "New Window" found exactly once on the View tab; not pressed |
| W A | Arrange All | Ribbon button | located | "Arrange All" found exactly once on the View tab; not pressed |
| W S | Split on/off | Ribbon button | located | "Split" found exactly once on the View tab; not pressed |
| W H | Hide window | Ribbon button | located | "Hide" found exactly once on the View tab; not pressed |
| W U | Unhide window | Ribbon button | located | "Unhide" found exactly once on the View tab; not pressed |
| W B | View Side by Side | Ribbon button | located | "View Side by Side" found exactly once on the View tab; not pressed |
| W Y | Synchronous Scrolling | Ribbon button | located | "Synchronous Scrolling" found exactly once on the View tab; not pressed |
| W T | Reset Window Position | Ribbon button | located | "Reset Window Position" found exactly once on the View tab; not pressed |
| W W | Switch Windows | Ribbon drop-down | located | "Switch Windows" found exactly once on the View tab; not pressed |
| W M V | View Macros | Ribbon button | located | "View Macros" found exactly once on the View tab; not pressed |
| W M R | Record Macro | Ribbon button | located | "Record Macro" found exactly once on the View tab; not pressed |
| W M U | Use Relative References | Ribbon button | located | "Use Relative References" found exactly once on the View tab; not pressed |
| H X | Cut | Ribbon button | located | "Cut" found exactly once on the Home tab; not pressed |
| H C C | Copy | Ribbon drop-down item | pass | read back "copy mode" (before: "«constant ****1  »"); no undo: copying is not an edit: Excel puts nothing on its undo list (nor does it on Windows) (the Edit menu shows "Can't Undo") |
| H C P | Copy as picture | Ribbon drop-down item | dialog verified | "Copy Picture" opened |
| H F O | Clipboard pane | None | not run | Not in Mac Excel |
| H V P | Paste | Menu bar | pass | read back "=C1+D1/0.00/true" (before: "/General/false"); "Undo Paste" put the sheet back |
| H V O | Paste formulas and number formatting | Menu bar, then dialog options | FAIL | First try: The action reported: Edit > Paste Special... is greyed out right now. Second try: The action reported: No dialog with "Formulas and number formats" appeared; the dialog it had opened was cancelled |
| H V K | Paste keeping source formatting | Menu bar, then dialog options | pass | read back "=C1+D1/0.00/true" (before: "/General/false"); "Undo Paste Special" put the sheet back |
| H V B | Paste with no borders | Menu bar, then dialog options | pass | read back "true/true/line style none" (before: "false/false/line style none"); "Undo Paste Special" put the sheet back |
| H V W | Paste keeping source column widths | Menu bar, then dialog options | pass | read back "true/" (before: "false/"); "Undo Paste Special" put the sheet back |
| H V A | Paste values and number formatting | Menu bar, then dialog options | pass | read back "3/0.00/false" (before: "/General/false"); "Undo Paste Special" put the sheet back |
| H V E | Paste values and source formatting | None | not run | Not in Mac Excel |
| H V N | Paste link | Menu bar, then dialog options | pass | read back "true/true/true" (before: "false/false/false"); "Undo Paste Link" put the sheet back |
| H V U | Paste as picture | None | not run | Not in Mac Excel |
| H V I | Paste as linked picture | None | not run | Not in Mac Excel |
| H F F | Font name box | Ribbon box | located | "Font:" found exactly once on the Home tab; not pressed |
| H F S | Font size box | Ribbon box | located | "Font Size:" found exactly once on the Home tab; not pressed |
| H F G | Increase font size | Ribbon button | located | "Increase Font Size" found exactly once on the Home tab; not pressed |
| H F K | Decrease font size | Ribbon button | located | "Decrease Font Size" found exactly once on the Home tab; not pressed |
| H 3 D | Double underline | Ribbon drop-down item | pass | read back "false/false/underline style double" (before: "false/false/underline style none"); "Undo Double Underline" put the sheet back |
| H F N | Format Cells dialog (Font tab on Windows) | Menu bar | dialog verified | "Format Cells" opened |
| H B B | Bottom double border | Ribbon drop-down item | pass | read back "double/double/line style none/line style none" (before: "line style none/line style none/line style none/line style none"); "Undo Borders" put the sheet back |
| H B H | Thick bottom border | Ribbon drop-down item | pass | read back "continuous/border weight medium/border weight medium/line style none" (before: "line style none/border weight thin/border weight thin/line style none"); "Undo Borders" put the sheet back |
| H B D | Top and bottom border | Ribbon drop-down item | pass | read back "continuous/border weight thin/continuous/border weight thin/line style none/line style none" (before: "line style none/border weight thin/line style none/border weight thin/line style none/line style none"); "Undo Borders" put the sheet back |
| H B C | Top and thick bottom border | Ribbon drop-down item | pass | read back "continuous/border weight thin/continuous/border weight medium/line style none" (before: "line style none/border weight thin/line style none/border weight thin/line style none"); "Undo Borders" put the sheet back |
| H B U | Top and double bottom border | Ribbon drop-down item | pass | read back "continuous/border weight thin/double/line style none" (before: "line style none/border weight thin/line style none/line style none"); "Undo Borders" put the sheet back |
| H B W | Draw border | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H B G | Draw border grid | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H B E | Erase border | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H B I | Border line colour | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H B Y | Border line style | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H B M | More borders (Format Cells, Border tab) | Ribbon drop-down item | dialog verified | "Format Cells" opened with "Border" selected |
| H F Q O | Angle counterclockwise | Ribbon drop-down item | FAIL | First try: Read back "missing value", expected "45" (before the action: "missing value"). Second try: Read back "missing value", expected "45" (before the action: "missing value") |
| H F Q L | Angle clockwise | Ribbon drop-down item | FAIL | First try: Read back "missing value", expected "-45" (before the action: "missing value"). Second try: Read back "missing value", expected "-45" (before the action: "missing value") |
| H F Q V | Vertical text | Ribbon drop-down item | FAIL | First try: Read back "missing value", expected "orientation vertical" (before the action: "missing value"). Second try: Read back "missing value", expected "orientation vertical" (before the action: "missing value") |
| H F Q U | Rotate text up | Ribbon drop-down item | FAIL | First try: Read back "missing value", expected "orientation upward" (before the action: "missing value"). Second try: Read back "missing value", expected "orientation upward" (before the action: "missing value") |
| H F Q D | Rotate text down | Ribbon drop-down item | FAIL | First try: Read back "missing value", expected "orientation downward" (before the action: "missing value"). Second try: Read back "missing value", expected "orientation downward" (before the action: "missing value") |
| H F Q M | Format cell alignment | Ribbon drop-down item | dialog verified | "Format Cells" opened with "Alignment" selected |
| H 5 | Decrease indent | Ribbon button | located | "Decrease Indent" found exactly once on the Home tab; not pressed |
| H 6 | Increase indent | Ribbon button | located | "Increase Indent" found exactly once on the Home tab; not pressed |
| H M A | Merge across | Ribbon drop-down item | pass | read back "$B$2:$C$2/$B$3:$C$3/horizontal align general" (before: "$B$2/$B$3/horizontal align general"); "Undo Merge Cells" put the sheet back |
| H M M | Merge cells | Ribbon drop-down item | pass | read back "$B$2:$C$3/$B$2:$C$3/horizontal align general" (before: "$B$2/$B$3/horizontal align general"); "Undo Merge Cells" put the sheet back |
| H F A | Format Cells dialog (Alignment tab on Windows) | Menu bar | dialog verified | "Format Cells" opened |
| H N | Number format box | Ribbon box | located | "Number Format" found exactly once on the Home tab; not pressed |
| H F M | Format Cells dialog (Number tab) | Menu bar | dialog verified | "Format Cells" opened |
| H O D | Default (standard) column width dialog | Menu bar | dialog verified | "Standard Width" opened |
| H O M | Move or copy sheet dialog | Menu bar | dialog verified | "Move or Copy" opened |
| H O T | Sheet tab colour | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H O P | Protect sheet dialog | Menu bar | FAIL | First try: A dialog opened but not the expected one ("Protect Sheet"): AXSheet "" showing: All cells are locked by default, but can be formatted as unlocked., Protect the sheet and contents of locked cells., Cancel, OK, Password (optional):, Verify:, Select unlocked cells, Format cells, Format columns, Format rows, Insert columns, Insert rows, Insert hyperlinks, Delete columns, Delete rows, Sort, Use AutoFilter, Use PivotTable and PivotChart, Edit objects, Edit scenarios, Select locked cells, Allow users of this sheet to:. Second try: A dialog opened but not the expected one ("Protect Sheet"): AXSheet "" showing: All cells are locked by default, but can be formatted as unlocked., Protect the sheet and contents of locked cells., Cancel, OK, Password (optional):, Verify:, Select unlocked cells, Format cells, Format columns, Format rows, Insert columns, Insert rows, Insert hyperlinks, Delete columns, Delete rows, Sort, Use AutoFilter, Use PivotTable and PivotChart, Edit objects, Edit scenarios, Select locked cells, Allow users of this sheet to: |
| H O L | Lock cell on/off | Ribbon drop-down item | pass | read back "false" (before: "true"); "Undo Format Cells" put the sheet back |
| H O U S | Hide sheet | Menu bar | pass | read back "false" (before: "true"); "Undo Hide" put the sheet back |
| H O U H | Unhide sheet dialog | Menu bar | dialog verified | "Unhide" opened |
| H U S | AutoSum: Sum | Ribbon drop-down item | pass | read back "=SUM(B2:B4)" (before: ""); "Undo Typing 'Entry' in B2:B5" put the sheet back |
| H U A | AutoSum: Average | Ribbon drop-down item | pass | read back "=AVERAGE(B2:B4)" (before: ""); "Undo Typing 'Entry' in B2:B5" put the sheet back |
| H U C | AutoSum: Count numbers | Ribbon drop-down item | pass | read back "=COUNT(B2:B4)" (before: ""); "Undo Typing 'Entry' in B2:B5" put the sheet back |
| H U M | AutoSum: Max | Ribbon drop-down item | pass | read back "=MAX(B2:B4)" (before: ""); "Undo Typing 'Entry' in B2:B5" put the sheet back |
| H U I | AutoSum: Min | Ribbon drop-down item | pass | read back "=MIN(B2:B4)" (before: ""); "Undo Typing 'Entry' in B2:B5" put the sheet back |
| H U F | AutoSum: More functions | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H F I D | Fill down | Menu bar | pass | read back "true//" (before: "false//"); "Undo Fill" put the sheet back |
| H F I R | Fill right | Menu bar | pass | read back "true//" (before: "false//"); "Undo Fill" put the sheet back |
| H F I U | Fill up | Menu bar | pass | read back "true//" (before: "false//"); "Undo Fill Up" put the sheet back |
| H F I L | Fill left | Menu bar | pass | read back "true//" (before: "false//"); "Undo Fill Left" put the sheet back |
| H F I A | Fill across worksheets dialog | Menu bar | not run | No check has been written for this sequence |
| H F I S | Fill series dialog | Menu bar | dialog verified | "Series" opened |
| H F I J | Fill justify | Menu bar | pass | read back "aa bb/" (before: "aa/bb"); "Undo Justify" put the sheet back |
| H F I F | Flash fill | Menu bar | pass | read back "Mary/Ann" (before: "/"); "Undo Flash Fill" put the sheet back |
| H E M | Clear comments and notes | Menu bar | pass | read back "0/keep" (before: "1/keep"); "Undo Delete Comment" put the sheet back |
| H E L | Clear hyperlinks | Menu bar | pass | read back "0/link" (before: "1/link"); "Undo Clear Hyperlinks" put the sheet back |
| H E R | Remove hyperlinks | Ribbon drop-down item | pass | read back "0/link" (before: "1/link"); "Undo Remove Hyperlinks" put the sheet back |
| H S Y | Reapply filter | Ribbon drop-down item | pass | read back "falsetruetrue" (before: "truefalsetrue"); "Undo Reapply" put the sheet back |
| H F D U | Select formulas | Ribbon drop-down item | pass | read back "$D$1" (before: "$A$1"); no undo: selecting cells is not an edit: Excel puts nothing on its undo list (nor does it on Windows) (the Edit menu shows "Can't Undo") |
| H F D M | Select notes | Ribbon drop-down item | pass | read back "$C$3" (before: "$A$1"); no undo: selecting cells is not an edit: Excel puts nothing on its undo list (nor does it on Windows) (the Edit menu shows "Undo New Note") |
| H F D C | Select conditional formatting | Ribbon drop-down item | pass | read back "$C$3" (before: "$A$1"); no undo: selecting cells is not an edit: Excel puts nothing on its undo list (nor does it on Windows) (the Edit menu shows "Can't Undo") |
| H F D N | Select constants | Ribbon drop-down item | pass | read back "$A$1:$B$1" (before: "$A$1"); no undo: selecting cells is not an edit: Excel puts nothing on its undo list (nor does it on Windows) (the Edit menu shows "Can't Undo") |
| H F D V | Select data validation | Ribbon drop-down item | pass | read back "$C$3" (before: "$A$1"); no undo: selecting cells is not an edit: Excel puts nothing on its undo list (nor does it on Windows) (the Edit menu shows "Undo Validation") |
| H F D O | Select objects | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H F D P | Selection pane | Menu bar | not run | No check has been written for this sequence |
| M Q P | More Functions: Compatibility | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| J I L | Lasso Select | Ribbon button | located | "Lasso Select" found exactly once on the Draw tab; not pressed |
| J I E | Eraser | Ribbon drop-down | located | "Eraser" found exactly once on the Draw tab; not pressed |
| J I D | Draw (drawing mode) | Ribbon button | located | "Draw" found exactly once on the Draw tab; not pressed |
| J I A | Add Pen | Ribbon drop-down | located | "Add" found exactly once on the Draw tab; not pressed |
| J I T | Draw with Touch (Mac: Draw with Trackpad) | Ribbon button | located | "Draw with Trackpad" found exactly once on the Draw tab; not pressed |
| H L H G | Highlight Cells Rules: Greater Than | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L H L | Highlight Cells Rules: Less Than | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L H B | Highlight Cells Rules: Between | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L H E | Highlight Cells Rules: Equal To | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L H T | Highlight Cells Rules: Text that Contains | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L H A | Highlight Cells Rules: A Date Occurring | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L H D | Highlight Cells Rules: Duplicate Values | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L H M | Highlight Cells Rules: More Rules | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L T T | Top/Bottom Rules: Top 10 Items | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L T P | Top/Bottom Rules: Top 10 % | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L T B | Top/Bottom Rules: Bottom 10 Items | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L T O | Top/Bottom Rules: Bottom 10 % | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L T A | Top/Bottom Rules: Above Average | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L T V | Top/Bottom Rules: Below Average | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L T M | Top/Bottom Rules: More Rules | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L D M | Data Bars: More Rules | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L S M | Color Scales: More Rules | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L I M | Icon Sets: More Rules | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L C S | Clear Rules: Clear Rules from Selected Cells | Ribbon drop-down item | pass | read back "0" (before: "1"); "Undo Conditional Formatting" put the sheet back |
| H L C E | Clear Rules: Clear Rules from Entire Sheet | Ribbon drop-down item | pass | read back "0" (before: "1"); "Undo Conditional Formatting" put the sheet back |
| H L C T | Clear Rules: Clear Rules from This Table | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H L C P | Clear Rules: Clear Rules from This PivotTable | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H L N | New conditional formatting rule | Ribbon drop-down item | dialog verified | "New Formatting Rule" opened |
| H L R | Manage conditional formatting rules | Ribbon drop-down item | dialog verified | "Manage Rules" opened |
| H T N | New table style | Ribbon drop-down item | dialog verified | "New Table Style" opened |
| H T P | New PivotTable style | Ribbon drop-down item | dialog verified | "New PivotTable Quick Style" opened |
| H J N | New cell style | Ribbon drop-down item | dialog verified | "New Cell Style" opened |
| H J M | Merge styles | Ribbon drop-down item | dialog verified | "Import Cell Styles" opened |
| H D L | Delete table rows | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H D M | Delete table columns | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H I A | Insert table rows above | None | not run | Not in Mac Excel |
| H I L | Insert table columns to the left | None | not run | Not in Mac Excel |
| N N S | Icons | Ribbon button | located | "Icons" found exactly once on the Insert tab; not pressed |
| N F R | Forms (open menu) | Ribbon drop-down | located | "Forms" found exactly once on the Insert tab; not pressed |
| P S C | Page Setup dialog (Scale to Fit launcher) | Ribbon button | located | "Page Setup" found exactly once on the Page Layout tab; not pressed |
| N C 1 | Column or Bar chart (open gallery) | Ribbon drop-down | located | "Column" found exactly once on the Insert tab; not pressed |
| N N 1 | Line or Area chart (open gallery) | Ribbon drop-down | located | "Line" found exactly once on the Insert tab; not pressed |
| N Q | Pie or Doughnut chart (open gallery) | Ribbon drop-down | located | "Pie" found exactly once on the Insert tab; not pressed |
| F H | Home (start page) | Menu bar | not run | No check has been written for this sequence |
| F N | New | Menu bar | not run | No check has been written for this sequence |
| F O | Open | Menu bar | dialog verified | "Microsoft Excel" opened |
| F I | Info (properties) | Menu bar | not run | No check has been written for this sequence |
| F S | Save | Menu bar | not run | No check has been written for this sequence |
| F A | Save As / Save a Copy | Menu bar | not run | No check has been written for this sequence |
| F Z | Share | Menu bar | not run | No check has been written for this sequence |
| F E | Export (change file type / PDF) | Menu bar | not run | No check has been written for this sequence |
| F U | Publish (Power BI) | None | not run | Not in Mac Excel |
| F C | Close | Menu bar | not run | No check has been written for this sequence |
| F D | Account | None | not run | Not in Mac Excel |
| F K | Feedback | None | not run | Not in Mac Excel |
| F T | Options | Menu bar | not run | No check has been written for this sequence |
| Q | Search (Tell Me) | None | not run | Not in Mac Excel |
| 1 | AutoSave (Quick Access Toolbar) | None | not run | Not in Mac Excel |
| 2 | Save (Quick Access Toolbar) | Menu bar | not run | No check has been written for this sequence |
| 3 | Undo (Quick Access Toolbar) | None | not run | Not in Mac Excel |
| 4 | Redo (Quick Access Toolbar) | None | not run | Not in Mac Excel |
| L | Developer tab | None | not run | Not in Mac Excel |
| Y 2 | Help tab | None | not run | Not in Mac Excel |

## Locators

Every menu path and ribbon control named in `sequences.json`, looked up in Excel without pressing anything. An action is only ever sent to something that matches exactly once; with no match or several, nothing is pressed. (Options inside dialogs and items inside drop-downs are held to the same rule when the action runs.)

Locators: 382 of 383 menu paths and ribbon controls match exactly one thing in Excel.

| Keys | Looks for | Problem |
|------|-----------|---------|
| F T | Excel > Settings... | Excel shows no menu item "Settings..." under Excel > Settings... |

## KeyTip positions

Where the letter badges go on Excel's ribbon, read from the real ribbon through Accessibility with the scratch workbook in front. Frames are x,y of the top-left corner and width x height, in screen points. "Not found" keys are listed in the floating panel instead. Keys that have no ribbon home at all (drop-down items such as Alt H O I, and the Excel 2003 menu keys) are always in the panel and are not listed here.

| Keys so far | Badge goes on | Result |
|-------------|---------------|--------|
| H | the Home tab | found at 7,73 62x26 |
| H V | Paste (Home tab) | found at 17,108 50x66 |
| H V S | Paste Special... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H O | Format (Home tab) | found at 1184,108 50x66 |
| H O I | AutoFit Column Width (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H O A | AutoFit Row Height (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H O W | Column Width... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H O H | Row Height... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H O R | Rename Sheet (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H O E | Format Cells... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H O U | Hide & Unhide (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H I | Insert (Home tab) | found at 1084,108 50x66 |
| H I R | Insert Sheet Rows (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H I C | Insert Sheet Columns (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H I I | Insert Cells... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H I S | Insert Sheet (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H D | Delete (Home tab) | found at 1134,108 50x66 |
| H D R | Delete Sheet Rows (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H D C | Delete Sheet Columns (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H D D | Delete Cells... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H D S | Delete Sheet (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B | Borders (Home tab) | found at 260,143 38x26 |
| H B A | All Borders (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B S | Outside Borders (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B T | Thick Box Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B P | Top Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B O | Bottom Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B L | Left Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B R | Right Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B N | No Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H H | Shading (Home tab) | found at 313,143 38x26 |
| H F C | Font Color (Home tab) | found at 351,143 38x26 |
| H F P | Format (Home tab) | found at 67,151 69x22 |
| H F D | Find & Select (Home tab) | found at 1390,108 50x66 |
| H F D F | Find... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F D R | Replace... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F D G | Go To... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F D S | Go To Special... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 1 | Bold (Home tab) | found at 155,143 26x26 |
| H 2 | Italic (Home tab) | found at 181,143 26x26 |
| H 3 | Underline (Home tab) | found at 207,143 38x26 |
| H 3 U | Underline (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K | Comma Style (Home tab) | found at 789,143 26x26 |
| H P | Percent Style (Home tab) | found at 763,143 26x26 |
| H A N | Accounting Number Format (Home tab) | found at 725,143 38x26 |
| H 0 | Increase Decimal (Home tab) | found at 830,143 26x26 |
| H 9 | Decrease Decimal (Home tab) | found at 856,143 26x26 |
| H A L | Align Left (Home tab) | found at 425,143 26x26 |
| H A C | Center (Home tab) | found at 451,143 26x26 |
| H A R | Align Right (Home tab) | found at 477,143 26x26 |
| H A T | Top Align (Home tab) | found at 425,111 26x26 |
| H A M | Middle Align (Home tab) | found at 451,111 26x26 |
| H A B | Bottom Align (Home tab) | found at 477,111 26x26 |
| H M | Merge & Center (Home tab) | found at 585,143 121x26 |
| H M C | Merge & Center (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H M U | Unmerge Cells (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H W | Wrap Text (Home tab) | found at 585,111 93x26 |
| H E | Clear (Home tab) | found at 1253,151 68x22 |
| H E A | Clear All (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H E F | Clear Formats (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H E C | Clear Contents (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S | Sort & Filter (Home tab) | found at 1340,108 50x66 |
| H S S | Sort A to Z (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S O | Sort Z to A (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S U | Custom Sort... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S F | Filter (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S C | Clear (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| A | the Data tab | found at 362,73 54x26 |
| A S A | Sort A to Z (Data tab) | found at 707,111 26x26 |
| A S D | Sort Z to A (Data tab) | found at 707,143 26x26 |
| A S S | Sort (Data tab) | found at 733,108 38x66 |
| A T | Filter (Data tab) | found at 771,108 38x66 |
| A C | Clear (Data tab) | found at 809,107 59x22 |
| A G | Group (Data tab) | found at 1343,107 73x22 |
| A U | Ungroup (Data tab) | found at 1343,129 85x22 |
| A J | Show Detail (Data tab) | found at 1429,111 26x26 |
| A H | Hide Detail (Data tab) | found at 1429,143 26x26 |
| A V | Data Validation (Data tab) | found at 1137,111 118x26 |
| A V V | Data Validation... (Data tab) | NOT FOUND (or not exactly one match) on the ribbon |
| A E | Text to Columns (Data tab) | found at 911,108 50x66 |
| A M | Remove Duplicates (Data tab) | found at 1007,139 130x26 |
| M | the Formulas tab | found at 281,73 83x26 |
| M H | Show Formulas (Formulas tab) | found at 903,108 52x66 |
| M N | Name Manager (Formulas tab) | found at 566,108 50x66 |
| M M | Define Name (Formulas tab) | found at 616,107 107x22 |
| M M D | Define Name... (Formulas tab) | NOT FOUND (or not exactly one match) on the ribbon |
| N | the Insert tab | found at 67,73 61x26 |
| N V | PivotTable (Insert tab) | found at 18,108 58x66 |
| W | the View tab | found at 481,73 55x26 |
| W F | Freeze Panes (View tab) | found at 1076,108 50x66 |
| W F F | Freeze Panes (View tab) | NOT FOUND (or not exactly one match) on the ribbon |
| W F R | Freeze Top Row (View tab) | NOT FOUND (or not exactly one match) on the ribbon |
| W F C | Freeze First Column (View tab) | NOT FOUND (or not exactly one match) on the ribbon |
| W V G | Gridlines (View tab) | found at 547,129 75x22 |
| W Q | Zoom (View tab) | found at 810,111 101x26 |
| W J | Zoom to 100% (View tab) | found at 767,143 107x26 |
| W G | Zoom to Selection (View tab) | found at 911,108 53x66 |
| P | the Page Layout tab | found at 181,73 102x26 |
| P S P | Page Setup (Page Layout tab) | found at 530,108 38x66 |
| M F | Insert Function (Formulas tab) | found at 18,108 50x66 |
| M U | AutoSum (Formulas tab) | found at 83,108 51x66 |
| M U S | Sum (Formulas tab) | NOT FOUND (or not exactly one match) on the ribbon |
| M U A | Average (Formulas tab) | NOT FOUND (or not exactly one match) on the ribbon |
| M U C | Count Numbers (Formulas tab) | NOT FOUND (or not exactly one match) on the ribbon |
| M U M | Max (Formulas tab) | NOT FOUND (or not exactly one match) on the ribbon |
| M U I | Min (Formulas tab) | NOT FOUND (or not exactly one match) on the ribbon |
| M R | Recently Used (Formulas tab) | found at 134,108 50x66 |
| M I | Financial (Formulas tab) | found at 184,108 50x66 |
| M L | Logical (Formulas tab) | found at 235,108 50x66 |
| M T | Text (Formulas tab) | found at 285,108 50x66 |
| M E | Date & Time (Formulas tab) | found at 335,108 50x66 |
| M O | Lookup & Reference (Formulas tab) | found at 385,108 57x66 |
| M G | Math & Trig (Formulas tab) | found at 442,108 50x66 |
| M M A | Apply Names... (Formulas tab) | NOT FOUND (or not exactly one match) on the ribbon |
| M S | Use in Formula (Formulas tab) | found at 616,129 117x22 |
| M S P | Paste Names... (Formulas tab) | NOT FOUND (or not exactly one match) on the ribbon |
| M C | Create from Selection (Formulas tab) | found at 616,151 143x22 |
| M K | Error Checking (Formulas tab) | found at 956,108 53x66 |
| M K K | Error Checking... (Formulas tab) | NOT FOUND (or not exactly one match) on the ribbon |
| M W | Watch Window (Formulas tab) | found at 1009,108 46x66 |
| M B | Calculate Now (Formulas tab) | found at 1137,111 106x26 |
| M J | Calculate Sheet (Formulas tab) | found at 1137,143 113x26 |
| P T H | Themes (Page Layout tab) | found at 18,108 50x66 |
| P T H B | Browse for Themes... (Page Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P T H A | Save Current Theme... (Page Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P T C | Colors (Page Layout tab) | found at 68,111 76x26 |
| P T F | Fonts (Page Layout tab) | found at 68,143 71x26 |
| P M | Margins (Page Layout tab) | found at 163,108 50x66 |
| P M A | Custom Margins... (Page Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P O | Orientation (Page Layout tab) | found at 213,108 62x66 |
| P S Z | Size (Page Layout tab) | found at 275,108 50x66 |
| P R | Print Area (Page Layout tab) | found at 325,108 50x66 |
| P R S | Set Print Area (Page Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P R C | Clear Print Area (Page Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P B | Breaks (Page Layout tab) | found at 375,108 50x66 |
| P B I | Insert Page Break (Page Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P B R | Remove Page Break (Page Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P B A | Reset All Page Breaks (Page Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P G | Background (Page Layout tab) | found at 425,108 66x66 |
| P I | Print Titles (Page Layout tab) | found at 492,108 38x66 |
| P S O | Page Setup (Page Layout tab) | found at 530,108 38x66 |
| P W | Width: (Page Layout tab) | found at 670,111 91x26 |
| P H | Height: (Page Layout tab) | found at 670,143 91x26 |
| P V G | View@View Gridlines (Page Layout tab) | found at 780,129 56x22 |
| P P G | Print@Print Gridlines (Page Layout tab) | found at 780,151 55x22 |
| P V H | View@View Headings (Page Layout tab) | found at 839,129 56x22 |
| P P H | Print@Print Headings (Page Layout tab) | found at 839,151 55x22 |
| A P N | Get Data (Power Query) (Data tab) | found at 14,108 88x66 |
| A O | Queries & Connections (Data tab) | found at 278,107 149x22 |
| A K | Workbook Links (Data tab) | found at 278,151 113x22 |
| A Y 3 | Reapply (Data tab) | found at 809,129 73x22 |
| A Q | Advanced (Data tab) | found at 809,151 83x22 |
| A F F | Flash Fill (Data tab) | found at 1007,111 78x26 |
| A N | Consolidate (Data tab) | found at 1137,139 94x26 |
| A W | What-If Analysis (Data tab) | found at 1274,108 50x66 |
| A W S | Scenario Manager... (Data tab) | NOT FOUND (or not exactly one match) on the ribbon |
| A W G | Goal Seek... (Data tab) | NOT FOUND (or not exactly one match) on the ribbon |
| A W T | Data Table... (Data tab) | NOT FOUND (or not exactly one match) on the ribbon |
| A B | Subtotal (Data tab) | found at 1343,151 75x22 |
| A Y 2 | Data Analysis (Data tab) | found at 1474,143 102x26 |
| R | the Review tab | found at 414,73 69x26 |
| R S | Spelling (Review tab) | found at 16,108 46x66 |
| R E | Thesaurus (Review tab) | found at 62,108 59x66 |
| R W | Workbook Statistics (Review tab) | found at 121,108 57x66 |
| R A | Check Accessibility (Review tab) | found at 197,108 69x66 |
| R L | Translate (Review tab) | found at 286,108 52x66 |
| R G | Show Changes (Review tab) | found at 357,108 50x66 |
| R C | New Comment (Review tab) | found at 427,108 55x66 |
| R D | Delete (Review tab) | found at 482,108 39x66 |
| R V | Previous Comment (Review tab) | found at 521,108 55x66 |
| R N | Next Comment (Review tab) | found at 576,108 55x66 |
| R H | Show Comments (Review tab) | found at 631,108 60x66 |
| R T | Notes (Review tab) | found at 710,108 50x66 |
| R P S | Protect Sheet (Review tab) | found at 779,108 43x66 |
| R P W | Protect Workbook (Review tab) | found at 822,108 57x66 |
| R I | Hide Ink (Review tab) | found at 1050,108 50x66 |
| N S P | Recommended PivotTables (Insert tab) | found at 76,108 81x66 |
| N T | Table (Insert tab) | found at 157,108 38x66 |
| N P | Pictures (Insert tab) | found at 352,108 50x66 |
| N S H | Shapes (Insert tab) | found at 402,108 50x66 |
| N S 3 | 3D Models (Insert tab) | found at 490,107 96x22 |
| N M | SmartArt (Insert tab) | found at 490,129 87x22 |
| N S C | Screenshot (Insert tab) | found at 490,151 99x22 |
| N C B | Checkbox (Insert tab) | found at 609,108 56x66 |
| N R | Recommended Charts (Insert tab) | found at 684,108 81x66 |
| N H I | Hierarchy (Insert tab) | found at 801,107 36x22 |
| N S A | Statistical (Insert tab) | found at 801,126 36x22 |
| N D | X Y (Scatter) (Insert tab) | found at 801,145 36x22 |
| N I 1 | Waterfall (Insert tab) | found at 837,111 38x26 |
| N S D | Combo (Insert tab) | found at 837,139 38x26 |
| N S Z | PivotChart (Insert tab) | found at 925,108 59x66 |
| N S L | Sparklines (Insert tab) | found at 1004,108 58x66 |
| N S O | Sparklines (Insert tab) | found at 1004,108 58x66 |
| N S W | Sparklines (Insert tab) | found at 1004,108 58x66 |
| N S F | Slicer (Insert tab) | found at 1081,108 38x66 |
| N S T | Timeline (Insert tab) | found at 1119,108 48x66 |
| N I 2 | Link (Insert tab) | found at 1187,108 38x66 |
| N X | Text Box (Insert tab) | found at 1318,108 38x66 |
| N H 1 | Header & Footer (Insert tab) | found at 1356,108 53x66 |
| N W | WordArt (Insert tab) | found at 1409,108 50x66 |
| N J | Object (Insert tab) | found at 1459,108 39x66 |
| N E | Equation (Insert tab) | found at 1518,108 50x66 |
| N U | Symbol (Insert tab) | found at 1568,108 43x66 |
| W L | Normal (View tab) | found at 277,108 42x66 |
| W I | Page Break Preview (View tab) | found at 320,108 63x66 |
| W P | Page Layout (View tab) | found at 383,108 40x66 |
| W C | Custom Views (View tab) | found at 423,108 45x66 |
| W K | Navigation (View tab) | found at 487,108 60x66 |
| W R | Ruler (View tab) | found at 547,107 58x22 |
| W V F | Formula Bar (View tab) | found at 547,151 91x22 |
| W V H | Headings (View tab) | found at 638,107 78x22 |
| W N | New Window (View tab) | found at 983,108 46x66 |
| W A | Arrange All (View tab) | found at 1029,108 46x66 |
| W S | Split (View tab) | found at 1126,107 56x22 |
| W H | Hide (View tab) | found at 1126,129 56x22 |
| W U | Unhide (View tab) | found at 1126,151 69x22 |
| W B | View Side by Side (View tab) | found at 1210,107 123x22 |
| W Y | Synchronous Scrolling (View tab) | found at 1210,129 146x22 |
| W T | Reset Window Position (View tab) | found at 1210,151 148x22 |
| W W | Switch Windows (View tab) | found at 1373,108 51x66 |
| W M V | View Macros (View tab) | found at 1443,108 43x66 |
| W M R | Record Macro (View tab) | found at 1486,108 42x66 |
| W M U | Use Relative References (View tab) | found at 1528,108 68x66 |
| H X | Cut (Home tab) | found at 67,107 51x22 |
| H C | Copy (Home tab) | found at 67,129 68x22 |
| H C C | Copy (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H C P | Copy as Picture... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H V K | Keep Source Formatting (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F F | Font: (Home tab) | found at 155,111 143x26 |
| H F S | Font Size: (Home tab) | found at 298,111 56x26 |
| H F G | Increase Font Size (Home tab) | found at 354,111 26x26 |
| H F K | Decrease Font Size (Home tab) | found at 380,111 26x26 |
| H 3 D | Double Underline (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B B | Bottom Double Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B H | Thick Bottom Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B D | Top and Bottom Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B C | Top and Thick Bottom Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B U | Top and Double Bottom Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B M | More Borders... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F Q | Orientation (Home tab) | found at 518,111 38x26 |
| H F Q M | Format Cell Alignment (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 5 | Decrease Indent (Home tab) | found at 518,143 26x26 |
| H 6 | Increase Indent (Home tab) | found at 544,143 26x26 |
| H M A | Merge Across (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H M M | Merge Cells (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H N | Number Format (Home tab) | found at 725,111 157x26 |
| H O D | Default Width... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H O M | Move or Copy Sheet... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H O L | Lock Cell (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H U | AutoSum (Home tab) | found at 1253,107 87x22 |
| H U S | Sum (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H U A | Average (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H U C | Count Numbers (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H U M | Max (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H U I | Min (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F I | Fill (Home tab) | found at 1253,129 56x22 |
| H F I D | Down (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F I R | Right (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F I U | Up (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F I L | Left (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F I S | Series... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F I J | Justify (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F I F | Flash Fill (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H E M | Clear Comments and Notes (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H E L | Clear Hyperlinks (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H E R | Remove Hyperlinks (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S Y | Reapply (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F D U | Formulas (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F D M | Notes (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F D C | Conditional Formatting (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F D N | Constants (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F D V | Data Validation (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| J I | the Draw tab | found at 126,73 57x26 |
| J I L | Lasso Select (Draw tab) | found at 106,108 38x66 |
| J I E | Eraser (Draw tab) | found at 56,108 50x66 |
| J I D | Draw (Draw tab) | found at 18,108 38x66 |
| J I A | Add (Draw tab) | found at 411,108 50x66 |
| J I T | Draw with
Trackpad (Draw tab) | found at 480,108 62x67 |
| H L | Conditional Formatting (Home tab) | found at 901,108 63x66 |
| H L H | Highlight Cells Rules (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L H G | Greater Than... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L H L | Less Than... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L H B | Between... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L H E | Equal To... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L H T | Text that Contains... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L H A | A Date Occurring... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L H D | Duplicate Values... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L H M | More Rules... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L T | Top/Bottom Rules (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L T T | Top 10 Items... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L T P | Top 10 %... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L T B | Bottom 10 Items... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L T O | Bottom 10 %... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L T A | Above Average... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L T V | Below Average... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L T M | More Rules... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L D | Data Bars (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L D M | More Rules... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L S | Color Scales (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L S M | More Rules... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L I | Icon Sets (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L I M | More Rules... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L C | Clear Rules (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L C S | Clear Rules from Selected Cells (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L C E | Clear Rules from Entire Sheet (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L C T | Clear Rules from This Table (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L C P | Clear Rules from This PivotTable (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L N | New Rule... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L R | Manage Rules... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T | Format as Table (Home tab) | found at 965,108 50x66 |
| H T N | New Table Style... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T P | New PivotTable Style... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H J | Cell Styles (Home tab) | found at 1015,108 50x66 |
| H J N | New Cell Style... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H J M | Merge Styles... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| N N S | Icons (Insert tab) | found at 452,108 38x66 |
| N F R | Forms (Insert tab) | found at 214,108 50x66 |
| P S C | Page Setup (Page Layout tab) | found at 530,108 38x66 |
| N C 1 | Column (Insert tab) | found at 765,107 36x22 |
| N N 1 | Line (Insert tab) | found at 765,126 36x22 |
| N Q | Pie (Insert tab) | found at 765,145 36x22 |

KeyTips: 187 of 321 badge positions found on the ribbon; the other 134 fall back to the floating panel.

Each tab was shown and read the way the live hints do it, within their 0.7 s allowance. Measured: Home 0.02 s, Data 0.15 s, Formulas 0.15 s, Insert 0.15 s, View 0.15 s, Page Layout 0.15 s, Review 0.15 s, Draw 0.15 s.
