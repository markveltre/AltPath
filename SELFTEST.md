# Self-test results

Last written by `WinKeysForExcel --self-test` on Nov 21, 2026 at 1:44 PM, Excel 16.115. A run of only some sequences replaces just their rows; the workbook lists below are from the last run.
Every action was run through the same code the keyboard uses, on a scratch workbook the test created itself.

- Open workbooks before: Book4
- Scratch workbook created by the test: Book19
- Open workbooks after: Book4
- The scratch workbook was closed without saving and the list of open workbooks is unchanged.
- Hint panel: OK: shown=true, Excel still the front app=true, same Excel window focused=true, Excel's focused element before/after=AXLayoutArea/AXLayoutArea, panel became key or app became active=false, flash hid itself=true
- Totals: 45 dialog verified, 85 pass, 6 unverified

What the results mean: **pass** = the effect was read back from the scratch workbook and was right. **dialog verified** = the expected dialog, menu or edit box opened and was closed again without changing anything. **unverified** = the action ran without an error and changed no cell, but Excel offers no way to read its effect back. **FAIL**, **unverified** and **not run** = the sequence must stay switched off.

| Keys | What it does | Route | Result | Detail |
|------|--------------|-------|--------|--------|
| H V V | Paste values | Menu bar, then dialog options | pass | Edit menu then offers "Undo Paste Special"; read back "3/false" |
| H V F | Paste formulas | Menu bar, then dialog options | pass | Edit menu then offers "Undo Paste Special"; read back "=C1+D1" |
| H V R | Paste formatting | Menu bar, then dialog options | pass | Edit menu then offers "Undo Paste Special"; read back "0.00/true" |
| H V T | Paste transposed | Menu bar, then dialog options | pass | Edit menu then offers "Undo Paste Special"; read back "true/" |
| H V S | Paste Special dialog | Menu bar | dialog verified | "Paste Special" opened; read back "" |
| H O I | AutoFit column width | Menu bar | pass | Edit menu then offers "Undo Column Width"; read back "true" |
| H O A | AutoFit row height | Menu bar | pass | Edit menu then offers "Undo Row Height"; read back "true" |
| H O W | Column width dialog | Menu bar | dialog verified | "Column Width" opened |
| H O H | Row height dialog | Menu bar | dialog verified | "Row Height" opened |
| H O R | Rename sheet | Menu bar | dialog verified | an edit box took the keyboard; read back "T10" |
| H O E | Format Cells dialog | Menu bar | dialog verified | "Format Cells" opened |
| H O U R | Hide rows | Menu bar | pass | Edit menu then offers "Undo Row Height"; read back "truetruefalse" |
| H O U C | Hide columns | Menu bar | pass | Edit menu then offers "Undo Row Height"; read back "truefalse" |
| H O U O | Unhide rows | Menu bar | pass | Edit menu then offers "Undo Row Height"; read back "false" |
| H O U L | Unhide columns | Menu bar | pass | Edit menu then offers "Undo Row Height"; read back "false" |
| H I R | Insert sheet rows | Menu bar | pass | Edit menu then offers "Undo Insert Rows"; read back "x/" |
| H I C | Insert sheet columns | Menu bar | pass | Edit menu then offers "Undo Insert Rows"; read back "x/" |
| H I I | Insert cells dialog | Menu bar | dialog verified | "Insert" opened |
| H I S | Insert sheet | Menu bar | pass | Edit menu then offers "Undo Insert Worksheet"; read back "1" |
| H D R | Delete sheet rows | Ribbon drop-down item | pass | Edit menu then offers "Undo Delete"; read back "y/" |
| H D C | Delete sheet columns | Ribbon drop-down item | pass | Edit menu then offers "Undo Delete"; read back "y/" |
| H D D | Delete cells dialog | Menu bar | dialog verified | "Delete" opened |
| H D S | Delete sheet (Excel asks first if it has data) | Menu bar | pass | Edit menu then offers "Can't Undo"; read back "deleted, true" |
| H B A | All borders | Ribbon drop-down item | pass | Edit menu then offers "Undo Borders"; read back "continuous/continuous/border weight thin" |
| H B S | Outside borders | Ribbon drop-down item | pass | Edit menu then offers "Undo Borders"; read back "continuous/continuous/line style none" |
| H B T | Thick outside borders | Ribbon drop-down item | pass | Edit menu then offers "Undo Borders"; read back "border weight medium/line style none" |
| H B P | Top border | Ribbon drop-down item | pass | Edit menu then offers "Undo Borders"; read back "continuous/continuous/line style none/line style none" |
| H B O | Bottom border | Ribbon drop-down item | pass | Edit menu then offers "Undo Borders"; read back "continuous/continuous/line style none" |
| H B L | Left border | Ribbon drop-down item | pass | Edit menu then offers "Undo Borders"; read back "continuous/continuous/line style none" |
| H B R | Right border | Ribbon drop-down item | pass | Edit menu then offers "Undo Borders"; read back "continuous/continuous/line style none" |
| H B N | No border | Ribbon drop-down item | pass | Edit menu then offers "Undo Borders"; read back "line style none/line style none" |
| H H | Fill colour menu | Ribbon drop-down | dialog verified | drop-down with "No Fill" opened |
| H F C | Font colour menu | Ribbon drop-down | dialog verified | drop-down with "Automatic" opened |
| H F P | Format painter | Ribbon button | dialog verified | ribbon button "Format" switched on |
| H F D F | Find dialog | Menu bar | dialog verified | "Find & Replace" opened |
| H F D R | Replace dialog | Menu bar | dialog verified | "Find & Replace" opened |
| H F D G | Go To dialog | Menu bar | dialog verified | "Go To" opened |
| H F D S | Go To Special dialog | Menu bar, then dialog options | dialog verified | "Go To Special" opened |
| H 1 | Bold on/off | Ribbon button | pass | on: Edit menu then offers "Undo Bold"; read back "true"; off: Edit menu then offers "Undo Bold"; read back "false" |
| H 2 | Italic on/off | Ribbon button | pass | Edit menu then offers "Undo Italic"; read back "true" |
| H 3 | Underline on/off | Ribbon drop-down item | pass | on: Edit menu then offers "Undo Underline"; read back "underline style single"; off: Edit menu then offers "Undo Underline"; read back "underline style none" |
| H K | Comma style | Ribbon button | pass | Edit menu then offers "Undo Style"; read back "true" |
| H P | Percent style | Ribbon button | pass | Edit menu then offers "Undo Style"; read back "0%" |
| H A N | Accounting number format | Ribbon button | pass | Edit menu then offers "Undo Style"; read back "true/true" |
| H 0 | Increase decimal | Ribbon button | pass | Edit menu then offers "Undo Format Cells"; read back "0.00" |
| H 9 | Decrease decimal | Ribbon button | pass | Edit menu then offers "Undo Format Cells"; read back "0" |
| H A L | Align left | Ribbon button | pass | Edit menu then offers "Undo Left Alignment"; read back "horizontal align left" |
| H A C | Align centre | Ribbon button | pass | Edit menu then offers "Undo Center Alignment"; read back "horizontal align center" |
| H A R | Align right | Ribbon button | pass | Edit menu then offers "Undo Right Alignment"; read back "horizontal align right" |
| H A T | Align top | Ribbon button | pass | Edit menu then offers "Undo Top Alignment"; read back "vertical alignment top" |
| H A M | Align middle | Ribbon button | pass | Edit menu then offers "Undo Center Vertically Alignment"; read back "vertical alignment center" |
| H A B | Align bottom | Ribbon button | pass | Edit menu then offers "Undo Bottom Alignment"; read back "vertical alignment bottom" |
| H M C | Merge and centre on/off | Ribbon button | pass | on: Edit menu then offers "Undo Merge Cells"; read back "true/horizontal align center/t"; off: Edit menu then offers "Undo Merge Cells"; read back "false" |
| H M U | Unmerge cells | Ribbon drop-down item | pass | Edit menu then offers "Undo Merge Cells"; read back "false" |
| H W | Wrap text on/off | Ribbon drop-down item | pass | on: Edit menu then offers "Undo Wrap Text"; read back "true"; off: Edit menu then offers "Undo Wrap Text"; read back "false" |
| H E A | Clear all | Menu bar | pass | Edit menu then offers "Undo Wrap Text"; read back "/General" |
| H E F | Clear formats | Menu bar | pass | Edit menu then offers "Undo Clear"; read back "true/General" |
| H E C | Clear contents | Menu bar | pass | Edit menu then offers "Undo Clear"; read back "/0.00" |
| H S S | Sort A to Z | Ribbon drop-down item | pass | Edit menu then offers "Undo Sort"; read back "nameabctrue" |
| H S O | Sort Z to A | Ribbon drop-down item | pass | Edit menu then offers "Undo Sort"; read back "namecbatrue" |
| H S U | Custom sort dialog | Menu bar | dialog verified | "Sort" opened |
| H S F | Filter on/off | Menu bar | pass | on: Edit menu then offers "Undo AutoFilter On"; read back "true"; off: Edit menu then offers "Undo AutoFilter On"; read back "false" |
| H S C | Clear filter | Menu bar | pass | Edit menu then offers "Undo Show All"; read back "falsetrue" |
| A S A | Sort A to Z | Ribbon drop-down item | pass | Edit menu then offers "Undo Sort"; read back "nameabctrue" |
| A S D | Sort Z to A | Ribbon drop-down item | pass | Edit menu then offers "Undo Sort"; read back "namecbatrue" |
| A S S | Sort dialog | Menu bar | dialog verified | "Sort" opened |
| A T | Filter on/off | Menu bar | pass | on: Edit menu then offers "Undo AutoFilter On"; read back "true"; off: Edit menu then offers "Undo AutoFilter On"; read back "false" |
| A C | Clear filter | Menu bar | pass | Edit menu then offers "Undo Show All"; read back "falsetrue" |
| A G G | Group dialog | Menu bar | dialog verified | "Group" opened |
| A U U | Ungroup dialog | Menu bar | dialog verified | "Ungroup" opened |
| A J | Show detail | Menu bar | pass | Edit menu then offers "Undo Show/Hide Detail"; read back "falsefalse" |
| A H | Hide detail | Menu bar | pass | Edit menu then offers "Undo Show/Hide Detail"; read back "truetruefalse" |
| A V V | Data validation dialog | Menu bar | dialog verified | "Data Validation" opened |
| A E | Text to Columns dialog | Menu bar | dialog verified | "Convert Text to Columns Wizard - Step 1 of 3" opened |
| A M | Remove Duplicates dialog | Menu bar | dialog verified | "Remove Duplicates" opened |
| M P | Trace precedents | AppleScript | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); Edit menu then offers "Can't Undo"; read back "=A1+B11" |
| M D | Trace dependents | AppleScript | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); Edit menu then offers "Can't Undo"; read back "=A1+B11" |
| M A A | Remove all arrows | AppleScript | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); Edit menu then offers "Can't Undo"; read back "=A1+B11" |
| M H | Show formulas on/off | AppleScript | pass | on: Edit menu then offers "Can't Undo"; read back "true"; off: Edit menu then offers "Can't Undo"; read back "false" |
| M N | Name Manager | Menu bar | dialog verified | "Name Manager" opened |
| M M D | Define name dialog | Menu bar | dialog verified | "New Name" opened |
| N V | PivotTable dialog | Menu bar | dialog verified | "Create PivotTable" opened |
| N C | Insert column chart | Menu bar | pass | Edit menu then offers "Undo Insert Chart"; read back "1" |
| N N | Insert line chart | Menu bar | pass | Edit menu then offers "Undo Insert Chart"; read back "1" |
| N Q | Insert pie chart | Menu bar | pass | Edit menu then offers "Undo Insert Chart"; read back "1" |
| W F F | Freeze panes on/off | AppleScript | pass | on: Edit menu then offers "Can't Undo"; read back "true21"; off: Edit menu then offers "Can't Undo"; read back "false" |
| W F R | Freeze top row | AppleScript | pass | Edit menu then offers "Can't Undo"; read back "true10" |
| W F C | Freeze first column | AppleScript | pass | Edit menu then offers "Can't Undo"; read back "true01" |
| W V G | Gridlines on/off | AppleScript | pass | on: Edit menu then offers "Can't Undo"; read back "false"; off: Edit menu then offers "Can't Undo"; read back "true" |
| W Q | Zoom dialog | Menu bar | dialog verified | "Zoom" opened |
| W J | Zoom to 100% | AppleScript | pass | Edit menu then offers "Can't Undo"; read back "true" |
| W G | Zoom to selection | AppleScript | pass | Edit menu then offers "Can't Undo"; read back "true" |
| P S P | Page Setup dialog | Menu bar | dialog verified | "Page Setup" opened |
| F P | Print (with preview) | Menu bar | dialog verified | "Print" opened |
| E S V | Paste Special: Values (press Return to paste) | Menu bar, then dialog options | pass | "Paste Special" opened with "Values" selected; read back "3/false" |
| E S F | Paste Special: Formulas (press Return to paste) | Menu bar, then dialog options | pass | "Paste Special" opened with "Formulas" selected; read back "=C1+D1" |
| E S T | Paste Special: Formats (press Return to paste) | Menu bar, then dialog options | pass | "Paste Special" opened with "Formats" selected; read back "0.00/true" |
| E S W | Paste Special: Column widths (press Return to paste) | Menu bar, then dialog options | pass | "Paste Special" opened with "Column widths" selected; read back "true/" |
| E S E | Paste Special: Transpose (press Return to paste) | Menu bar, then dialog options | pass | "Paste Special" opened with "Transpose" selected; read back "true/" |
| E D | Delete cells dialog | Menu bar | dialog verified | "Delete" opened |
| E A A | Clear all | Menu bar | pass | Edit menu then offers "Undo Clear"; read back "/General" |
| E A F | Clear formats | Menu bar | pass | Edit menu then offers "Undo Clear"; read back "true/General" |
| E A C | Clear contents | Menu bar | pass | Edit menu then offers "Undo Clear"; read back "/0.00" |
| E L | Delete sheet (Excel asks first if it has data) | Menu bar | pass | Edit menu then offers "Undo Clear"; read back "deleted, true" |
| E M | Move or copy sheet dialog | Menu bar | dialog verified | "Move or Copy" opened |
| E I D | Fill down | Menu bar | pass | Edit menu then offers "Undo Fill"; read back "true/" |
| E I R | Fill right | Menu bar | pass | Edit menu then offers "Undo Fill"; read back "true/" |
| E F | Find dialog | Menu bar | dialog verified | "Find & Replace" opened |
| E E | Replace dialog | Menu bar | dialog verified | "Find & Replace" opened |
| E G | Go To dialog | Menu bar | dialog verified | "Go To" opened |
| I R | Insert rows | Menu bar | pass | Edit menu then offers "Undo Insert Rows"; read back "x/" |
| I C | Insert columns | Menu bar | pass | Edit menu then offers "Undo Insert Rows"; read back "x/" |
| I W | Insert sheet | Menu bar | pass | Edit menu then offers "Undo Insert Worksheet"; read back "1" |
| I E | Insert cells dialog | Menu bar | dialog verified | "Insert" opened |
| I N D | Define name dialog | Menu bar | dialog verified | "New Name" opened |
| O E | Format Cells dialog | Menu bar | dialog verified | "Format Cells" opened |
| O C A | AutoFit column width | Menu bar | pass | Edit menu then offers "Undo Column Width"; read back "true" |
| O C W | Column width dialog | Menu bar | dialog verified | "Column Width" opened |
| O C H | Hide columns | Menu bar | pass | Edit menu then offers "Undo Column Width"; read back "truefalse" |
| O C U | Unhide columns | Menu bar | pass | Edit menu then offers "Undo Column Width"; read back "false" |
| O R A | AutoFit row height | Menu bar | pass | Edit menu then offers "Undo Format Cells"; read back "true" |
| O R E | Row height dialog | Menu bar | dialog verified | "Row Height" opened |
| O R H | Hide rows | Menu bar | pass | Edit menu then offers "Undo Row Height"; read back "truetruefalse" |
| O R U | Unhide rows | Menu bar | pass | Edit menu then offers "Undo Row Height"; read back "false" |
| O H R | Rename sheet | Menu bar | dialog verified | an edit box took the keyboard; read back "T4" |
| D S | Sort dialog | Menu bar | dialog verified | "Sort" opened |
| D F F | Filter on/off | Menu bar | pass | on: Edit menu then offers "Undo AutoFilter On"; read back "true"; off: Edit menu then offers "Undo AutoFilter On"; read back "false" |
| D L | Data validation dialog | Menu bar | dialog verified | "Data Validation" opened |
| D E | Text to Columns dialog | Menu bar | dialog verified | "Convert Text to Columns Wizard - Step 1 of 3" opened |
| D G G | Group dialog | Menu bar | dialog verified | "Group" opened |
| D G U | Ungroup dialog | Menu bar | dialog verified | "Ungroup" opened |
| D P | PivotTable dialog | Menu bar | dialog verified | "Create PivotTable" opened |
| V Z | Zoom dialog | Menu bar | dialog verified | "Zoom" opened |
| T U T | Trace precedents | AppleScript | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); Edit menu then offers "Can't Undo"; read back "=A1+B11" |
| T U D | Trace dependents | AppleScript | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); Edit menu then offers "Can't Undo"; read back "=A1+B11" |
| T U A | Remove all arrows | AppleScript | unverified | ran without an error; tracer arrows cannot be read back from Excel (its "navigate arrow" command returns a parameter error on the Mac); Edit menu then offers "Can't Undo"; read back "=A1+B11" |
