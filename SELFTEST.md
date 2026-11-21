# Self-test results

Last written by `WinKeysForExcel --self-test` on Nov 21, 2026 at 3:48 PM, Excel 16.115. A run of only some sequences replaces just their rows; the workbook lists below are from the last run.
Every action was run through the same code the keyboard uses, on a scratch workbook the test created itself. This page is written from `Resources/selftest-results.json`, the file the app itself consults: a sequence is only switched on if that file holds a pass for the entry exactly as it is written in `sequences.json`.

- Open workbooks before: Book4
- Scratch workbook created by the test: Book29
- Open workbooks after: Book4
- The scratch workbook was closed without saving and the list of open workbooks is unchanged.
- Hint panel and KeyTip overlay: OK: panel shown=true, overlay shown=true with 17 badges, Excel still the front app=true, same Excel window focused=true, Excel's focused element before/after=AXLayoutArea/AXLayoutArea, a hint window became key or the app became active=false, flash hid itself=true
- Totals: 46 dialog verified, 84 pass, 6 unverified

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
| N C 1 | Insert column chart (the first kind) | Menu bar | pass | read back "1 chart: column clustered" (before: "no chart"); "Undo Insert Chart" put the sheet back |
| N N 1 | Insert line chart (the first kind) | Menu bar | pass | read back "1 chart: line chart" (before: "no chart"); "Undo Insert Chart" put the sheet back |
| N Q | Insert pie chart (the first kind) | Menu bar | pass | read back "1 chart: pie chart" (before: "no chart"); "Undo Insert Chart" put the sheet back |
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

## Locators

Every menu path and ribbon control named in `sequences.json`, looked up in Excel without pressing anything. An action is only ever sent to something that matches exactly once; with no match or several, nothing is pressed. (Options inside dialogs and items inside drop-downs are held to the same rule when the action runs.)

Locators: 123 of 123 menu paths and ribbon controls match exactly one thing in Excel.

## KeyTip positions

Where the letter badges go on Excel's ribbon, read from the real ribbon through Accessibility with the scratch workbook in front. Frames are x,y of the top-left corner and width x height, in screen points. "Not found" keys are listed in the floating panel instead. Keys that have no ribbon home at all (drop-down items such as Alt H O I, and the Excel 2003 menu keys) are always in the panel and are not listed here.

| Keys so far | Badge goes on | Result |
|-------------|---------------|--------|
| H | the Home tab | found at 7,75 62x26 |
| H V | Paste (Home tab) | found at 17,110 50x66 |
| H O | Format (Home tab) | found at 1184,110 50x66 |
| H I | Insert (Home tab) | found at 1084,110 50x66 |
| H D | Delete (Home tab) | found at 1134,110 50x66 |
| H B | Borders (Home tab) | found at 260,145 38x26 |
| H H | Shading (Home tab) | found at 313,145 38x26 |
| H F C | Font Color (Home tab) | found at 351,145 38x26 |
| H F P | Format (Home tab) | found at 67,153 69x22 |
| H F D | Find & Select (Home tab) | found at 1390,110 50x66 |
| H 1 | Bold (Home tab) | found at 155,145 26x26 |
| H 2 | Italic (Home tab) | found at 181,145 26x26 |
| H 3 | Underline (Home tab) | found at 207,145 38x26 |
| H K | Comma Style (Home tab) | found at 789,145 26x26 |
| H P | Percent Style (Home tab) | found at 763,145 26x26 |
| H A N | Accounting Number Format (Home tab) | found at 725,145 38x26 |
| H 0 | Increase Decimal (Home tab) | found at 830,145 26x26 |
| H 9 | Decrease Decimal (Home tab) | found at 856,145 26x26 |
| H A L | Align Left (Home tab) | found at 425,145 26x26 |
| H A C | Center (Home tab) | found at 451,145 26x26 |
| H A R | Align Right (Home tab) | found at 477,145 26x26 |
| H A T | Top Align (Home tab) | found at 425,113 26x26 |
| H A M | Middle Align (Home tab) | found at 451,113 26x26 |
| H A B | Bottom Align (Home tab) | found at 477,113 26x26 |
| H M | Merge & Center (Home tab) | found at 585,145 121x26 |
| H E | Clear (Home tab) | found at 1253,153 68x22 |
| H S | Sort & Filter (Home tab) | found at 1340,110 50x66 |
| A | the Data tab | found at 362,75 54x26 |
| A S S | Sort (Data tab) | found at 733,110 38x66 |
| A G | Group (Data tab) | found at 1344,109 73x22 |
| A U | Ungroup (Data tab) | found at 1344,131 85x22 |
| A J | Show Detail (Data tab) | found at 1430,113 26x26 |
| A H | Hide Detail (Data tab) | found at 1430,145 26x26 |
| A V | Data Validation (Data tab) | found at 1137,113 118x26 |
| A E | Text to Columns (Data tab) | found at 911,110 50x66 |
| A M | Remove Duplicates (Data tab) | found at 1007,141 130x26 |
| M | the Formulas tab | found at 281,75 83x26 |
| M H | Show Formulas (Formulas tab) | found at 903,110 52x66 |
| M N | Name Manager (Formulas tab) | found at 566,110 50x66 |
| M M | Define Name (Formulas tab) | found at 616,109 107x22 |
| N | the Insert tab | found at 67,75 61x26 |
| N V | PivotTable (Insert tab) | found at 18,110 58x66 |
| N C | Column (Insert tab) | found at 765,109 36x22 |
| W | the View tab | found at 481,75 55x26 |
| W F | Freeze Panes (View tab) | found at 1077,110 50x66 |
| W V G | Gridlines (View tab) | found at 548,131 75x22 |
| W Q | Zoom (View tab) | found at 811,113 101x26 |
| W J | Zoom to 100% (View tab) | found at 768,145 107x26 |
| W G | Zoom to Selection (View tab) | found at 912,110 53x66 |
| P | the Page Layout tab | found at 181,75 102x26 |
| P S P | Page Setup (Page Layout tab) | found at 530,110 38x66 |

KeyTips: 51 of 51 badge positions found on the ribbon; the other 0 fall back to the floating panel.

Each tab was shown and read the way the live hints do it, within their 0.7 s allowance. Measured: Home 0.02 s, Data 0.17 s, Formulas 0.15 s, Insert 0.15 s, View 0.17 s, Page Layout 0.16 s.
