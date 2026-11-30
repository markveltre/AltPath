# Self-test results

Last written by `AltPath --self-test --app word` on Nov 29, 2026 at 7:17 PM, Word 16.115.2. A run of only some sequences replaces just their rows; the workbook lists below are from the last run.
Every action was run through the same code the keyboard uses, on a scratch workbook the test created itself. This page is written from `Resources/selftest-results.json`, the file the app itself consults: a sequence is only switched on if that file holds a pass for the entry exactly as it is written in `sequences.json`.

- Open workbooks before: Document2, Document1
- Scratch workbook created by the test: Document4
- Open workbooks after: Document2, Document1
- The scratch workbook was closed without saving and the list of open workbooks is unchanged.
- Hint panel and KeyTip overlay: OK: panel shown=true, overlay shown=true with 36 badges, Excel still the front app=true, same Excel window focused=true, Excel's focused element before/after=AXSplitGroup/AXSplitGroup, a hint window became key or the app became active=false, flash hid itself=true
- Totals: 31 FAIL, 14 dialog verified, 57 located, 115 not run, 19 pass

What the results mean: **pass** = the effect was read back from the scratch workbook, was right, was not there before the action, and (for everything Excel can undo) Edit > Undo put the sheet back as it was. **dialog verified** = the expected dialog, menu or edit box opened and was closed again without changing anything. **unverified** = the action ran without an error and changed no cell, but Excel offers no way to read its effect back. **FAIL**, **unverified** and **not run** = the sequence stays switched off.

| Keys | What it does | Route | Result | Detail |
|------|--------------|-------|--------|--------|
| G D | Set as Default | Ribbon button | located | "Set as Default" found exactly once on the Design tab; not pressed |
| G P B | Page Borders | Ribbon button | located | "Page Borders" found exactly once on the Design tab; not pressed |
| G P C M | Page color: more colors | Ribbon drop-down item | dialog verified | "Colors" opened |
| G P S | Paragraph Spacing menu | Ribbon drop-down | located | "Paragraph Spacing" found exactly once on the Design tab; not pressed |
| G P W | Watermark | Ribbon button | located | "Watermark" found exactly once on the Design tab; not pressed |
| G S | Style Sets gallery | Ribbon drop-down | located | "show more items" found exactly once on the Design tab; not pressed |
| G T C | Theme Colors menu | Ribbon drop-down | located | "Colors" found exactly once on the Design tab; not pressed |
| G T E | Theme Effects | None | not run | No such control on the Mac ribbon |
| G T F | Theme Fonts menu | Ribbon drop-down | located | "Fonts" found exactly once on the Design tab; not pressed |
| G T H A | Save current theme | Ribbon drop-down item | dialog verified | "Save Current Theme" opened |
| G T H B | Browse for themes | Ribbon drop-down item | dialog verified | "Choose Theme or Themed Document" opened |
| G T H R | Reset to theme from template | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H 1 | Bold on/off | Ribbon button | pass | read back "true" (before: "false"); "Undo Bold" put the sheet back |
| H 2 | Italic on/off | Ribbon button | located | "Italic" found exactly once on the Home tab; not pressed |
| H 3 | Underline menu | Ribbon drop-down | located | "Underline" found exactly once on the Home tab; not pressed |
| H 4 | Strikethrough on/off | Ribbon button | located | "Strikethrough" found exactly once on the Home tab; not pressed |
| H 5 | Subscript on/off | Ribbon button | located | "Subscript" found exactly once on the Home tab; not pressed |
| H 6 | Superscript on/off | Ribbon button | located | "Superscript" found exactly once on the Home tab; not pressed |
| H 7 C | Capitalize Each Word | Ribbon drop-down item | FAIL | First try: Read back "", expected "Altitude Test Line One" (before the action: ""). Second try: Read back "", expected "Altitude Test Line One" (before the action: "") |
| H 7 L | lowercase | Ribbon drop-down item | FAIL | First try: Read back "", expected "altitude test line one" (before the action: ""). Second try: Read back "", expected "altitude test line one" (before the action: "") |
| H 7 S | Sentence case | Ribbon drop-down item | FAIL | First try: Read back "", expected "Altitude test line one" (before the action: ""). Second try: Read back "", expected "Altitude test line one" (before the action: "") |
| H 7 T | tOGGLE cASE | Ribbon drop-down item | FAIL | First try: Read back "", expected "ALTITUDE test LINE ONE" (before the action: ""). Second try: Read back "", expected "ALTITUDE test LINE ONE" (before the action: "") |
| H 7 U | UPPERCASE | Ribbon drop-down item | FAIL | First try: Read back "", expected "ALTITUDE TEST LINE ONE" (before the action: ""). Second try: Read back "", expected "ALTITUDE TEST LINE ONE" (before the action: "") |
| H 8 | Show/hide marks | Ribbon button | located | "Show formatting marks" found exactly once on the Home tab; not pressed |
| H A C | Center | Ribbon button | pass | read back "align paragraph center" (before: "align paragraph left"); "Undo Paragraph Alignment" put the sheet back |
| H A I | Increase indent | Ribbon button | located | "Increase Indent" found exactly once on the Home tab; not pressed |
| H A J | Justify | Ribbon button | located | "Justify" found exactly once on the Home tab; not pressed |
| H A L | Align left | Ribbon button | located | "Align Left" found exactly once on the Home tab; not pressed |
| H A O | Decrease indent | Ribbon button | located | "Decrease Indent" found exactly once on the Home tab; not pressed |
| H A R | Align right | Ribbon button | located | "Align Right" found exactly once on the Home tab; not pressed |
| H B A | All borders | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 691:701: execution error: Can’t make «class WlnS» of «class w160» id -5 of paragraph 1 of document "Document4" of application "Microsoft Word" into type Unicode text. (-1700). Second try: Setting up the test sheet failed: 691:701: execution error: Can’t make «class WlnS» of «class w160» id -5 of paragraph 1 of document "Document4" of application "Microsoft Word" into type Unicode text. (-1700) |
| H B B | Bottom border | Ribbon drop-down item | pass | read back "line style single" (before: "line style none"); "Undo Border Bottom" put the sheet back |
| H B D | Draw table | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H B G | View gridlines | Ribbon drop-down item | pass | read back "false" (before: "true"); no undo: a view setting: Word does not put it on the undo list (nor does it on Windows) (the Edit menu shows "VBA-Range.Text") |
| H B H | Horizontal line | Ribbon drop-down item | FAIL | First try: Read back "0", expected "1" (before the action: "0"). Second try: Read back "0", expected "1" (before the action: "0") |
| H B I | Inside borders | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 357:367: execution error: Can’t make «class WlnS» of «class w160» id -5 of paragraph 1 of document "Document4" of application "Microsoft Word" into type Unicode text. (-1700). Second try: Setting up the test sheet failed: 357:367: execution error: Can’t make «class WlnS» of «class w160» id -5 of paragraph 1 of document "Document4" of application "Microsoft Word" into type Unicode text. (-1700) |
| H B L | Left border | Ribbon drop-down item | pass | read back "line style single" (before: "line style none"); "Undo Border Left" put the sheet back |
| H B N | No border | Ribbon drop-down item | pass | read back "line style none/line style none" (before: "line style single/line style single"); "Undo Border None" put the sheet back |
| H B O | Borders and shading | Ribbon drop-down item | dialog verified | "Borders and Shading" opened |
| H B P | Top border | Ribbon drop-down item | pass | read back "line style single" (before: "line style none"); "Undo Border Top" put the sheet back |
| H B R | Right border | Ribbon drop-down item | pass | read back "line style single" (before: "line style none"); "Undo Border Right" put the sheet back |
| H B S | Outside borders | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 691:701: execution error: Can’t make «class WlnS» of «class w160» id -5 of paragraph 1 of document "Document4" of application "Microsoft Word" into type Unicode text. (-1700). Second try: Setting up the test sheet failed: 691:701: execution error: Can’t make «class WlnS» of «class w160» id -5 of paragraph 1 of document "Document4" of application "Microsoft Word" into type Unicode text. (-1700) |
| H B U | Diagonal up border | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 303:367: execution error: Microsoft Word got an error: text object of document "Document4" doesn’t understand the “convert to table” message. (-1708). Second try: Setting up the test sheet failed: 303:367: execution error: Microsoft Word got an error: text object of document "Document4" doesn’t understand the “convert to table” message. (-1708) |
| H B V | Inside vertical border | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 303:367: execution error: Microsoft Word got an error: text object of document "Document4" doesn’t understand the “convert to table” message. (-1708). Second try: Setting up the test sheet failed: 303:367: execution error: Microsoft Word got an error: text object of document "Document4" doesn’t understand the “convert to table” message. (-1708) |
| H B W | Diagonal down border | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 303:367: execution error: Microsoft Word got an error: text object of document "Document4" doesn’t understand the “convert to table” message. (-1708). Second try: Setting up the test sheet failed: 303:367: execution error: Microsoft Word got an error: text object of document "Document4" doesn’t understand the “convert to table” message. (-1708) |
| H B Z | Inside horizontal border | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 357:367: execution error: Can’t make «class WlnS» of «class w160» id -5 of paragraph 1 of document "Document4" of application "Microsoft Word" into type Unicode text. (-1700). Second try: Setting up the test sheet failed: 357:367: execution error: Can’t make «class WlnS» of «class w160» id -5 of paragraph 1 of document "Document4" of application "Microsoft Word" into type Unicode text. (-1700) |
| H C | Copy | Ribbon button | located | "Copy" found exactly once on the Home tab; not pressed |
| H D | Dictate | Ribbon button | located | "Dictate" found exactly once on the Home tab; not pressed |
| H E | Clear formatting | Ribbon button | located | "Clear Formatting" found exactly once on the Home tab; not pressed |
| H F C G M | Font color: more gradients | Ribbon drop-down item | FAIL | First try: Nothing opened (expected dialog "Format Text Effects"). Open now: nothing. Second try: Nothing opened (expected dialog "Format Text Effects"). Open now: nothing |
| H F C M | Font color: more colors | Ribbon drop-down item | dialog verified | "Colors" opened |
| H F D | Find | Menu bar | not run | No check has been written for this sequence |
| H F F | Font name box | Ribbon box | located | "Font:" found exactly once on the Home tab; not pressed |
| H F G | Grow font | Ribbon button | located | "Grow Font" found exactly once on the Home tab; not pressed |
| H F K | Shrink font | Ribbon button | located | "Shrink Font" found exactly once on the Home tab; not pressed |
| H F N | Font dialog | Menu bar | dialog verified | "Font" opened |
| H F O | Clipboard pane | None | not run | No such control on the Mac ribbon |
| H F P | Format Painter | Ribbon button | located | "Format" found exactly once on the Home tab; not pressed |
| H F S | Font size box | Ribbon box | located | "Font Size:" found exactly once on the Home tab; not pressed |
| H F Y | Styles pane | Ribbon button | located | "Styles Pane" found exactly once on the Home tab; not pressed |
| H H M | Shading: more colors | Ribbon drop-down item | dialog verified | "Colors" opened |
| H I | Highlight color menu | Ribbon drop-down | located | "Text Highlight Color" found exactly once on the Home tab; not pressed |
| H K 1 | Line spacing 1.0 | Ribbon drop-down item | pass | read back "line space single/12" (before: "line space exactly/20"); "Undo Line Spacing" put the sheet back |
| H K 2 | Line spacing 1.15 | Ribbon drop-down item | pass | read back "line space multiple/14" (before: "line space exactly/20"); "Undo Line Spacing" put the sheet back |
| H K 3 | Line spacing 1.5 | Ribbon drop-down item | pass | read back "line space1 pt5/18" (before: "line space exactly/20"); "Undo Line Spacing" put the sheet back |
| H K 4 | Line spacing 2.0 | Ribbon drop-down item | pass | read back "line space double/24" (before: "line space exactly/20"); "Undo Line Spacing" put the sheet back |
| H K 5 | Line spacing 2.5 | Ribbon drop-down item | pass | read back "line space multiple/30" (before: "line space exactly/20"); "Undo Line Spacing" put the sheet back |
| H K 6 | Line spacing 3.0 | Ribbon drop-down item | pass | read back "line space multiple/36" (before: "line space exactly/20"); "Undo Line Spacing" put the sheet back |
| H K A | Remove space after paragraph | Ribbon drop-down item | pass | read back "0" (before: "10"); "Undo Open or Close Para Below" put the sheet back |
| H K B | Add space before paragraph | Ribbon drop-down item | pass | read back "12" (before: "0"); "Undo Open or Close Para Above" put the sheet back |
| H K L | Line spacing options | Ribbon drop-down item | dialog verified | "Paragraph" opened |
| H L C | Clear formatting (Styles) | Ribbon drop-down item | pass | read back "false" (before: "true"); "Undo Clear All Formatting" put the sheet back |
| H M D | Define new multilevel list | Ribbon drop-down item | dialog verified | "Customize Outline Numbered list" opened |
| H M L | Define new list style | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| H N D | Define new number format | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| H P G | Paragraph dialog | Menu bar | dialog verified | "Paragraph" opened |
| H R | Replace | Menu bar | not run | No check has been written for this sequence |
| H S L A | Select All | Menu bar | pass | read back "0/true" (before: "5/false"); no undo: selecting text is not an edit, so Word puts nothing on the undo list (nor does it on Windows) (the Edit menu shows "VBA-Range.Text") |
| H S O | Sort | Ribbon button | located | "Sort" found exactly once on the Home tab; not pressed |
| H T E G G | Text glow options | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| H T E O M | Text outline: more colors | Ribbon drop-down item | dialog verified | "Colors" opened |
| H T E R R | Text reflection options | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| H T E S S | Text shadow options | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| H U D | Define new bullet | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| H V | Paste menu | Ribbon drop-down | located | "Paste" found exactly once on the Home tab; not pressed |
| H X | Cut | Ribbon button | located | "Cut" found exactly once on the Home tab; not pressed |
| J I A | Add Pen menu | Ribbon drop-down | located | "Add" found exactly once on the Draw tab; not pressed |
| J I D | Draw mode on/off | Ribbon button | located | "Draw" found exactly once on the Draw tab; not pressed |
| J I E L | Small Eraser | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| J I E M | Medium Eraser | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| J I E S | Stroke Eraser | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| J I L | Lasso Select | None | not run | No such control on the Mac ribbon |
| J I T | Draw with Touch (Mac: Trackpad) | Ribbon button | located | "Draw with Trackpad" found exactly once on the Draw tab; not pressed |
| M A | Address Block | None | not run | No such control on the Mac ribbon |
| M B | Update Labels | Ribbon button | located | "Update Labels" found exactly once on the Mailings tab; not pressed |
| M D | Edit Recipient List | Ribbon button | located | "Edit Recipient List" found exactly once on the Mailings tab; not pressed |
| M E | Envelopes | Ribbon button | located | "Envelopes" found exactly once on the Mailings tab; not pressed |
| M F | Finish & Merge menu | Ribbon drop-down | located | "Finish & Merge" found exactly once on the Mailings tab; not pressed |
| M G | Greeting Line | None | not run | No such control on the Mac ribbon |
| M H | Highlight Merge Fields | None | not run | No such control on the Mac ribbon |
| M I | Insert Merge Field menu | Ribbon drop-down | located | "Insert Merge Field" found exactly once on the Mailings tab; not pressed |
| M K | Check for Errors | None | not run | No such control on the Mac ribbon |
| M L | Labels | Ribbon button | located | "Labels" found exactly once on the Mailings tab; not pressed |
| M N | Find Recipient | Ribbon button | located | "Find Recipient" found exactly once on the Mailings tab; not pressed |
| M P | Preview Results on/off | Ribbon button | located | "Preview Results" found exactly once on the Mailings tab; not pressed |
| M R | Select Recipients menu | Ribbon drop-down | located | "Select Recipients" found exactly once on the Mailings tab; not pressed |
| M S | Start Mail Merge menu | Ribbon drop-down | located | "Start Mail Merge" found exactly once on the Mailings tab; not pressed |
| M T | Match Fields | None | not run | No such control on the Mac ribbon |
| M U | Rules menu | Ribbon drop-down | located | "Rules" found exactly once on the Mailings tab; not pressed |
| N B | Page Break | Menu bar | pass | read back "true" (before: "false"); "Undo Page Break" put the sheet back |
| N C | Chart menu | Ribbon drop-down | located | "Chart" found exactly once on the Insert tab; not pressed |
| N D | Date & Time | Ribbon button | located | "Date & Time" found exactly once on the Insert tab; not pressed |
| N E | Equation menu | Ribbon drop-down | located | "Equation" found exactly once on the Insert tab; not pressed |
| N P D | Picture from file | Menu bar | dialog verified | "Choose a Picture" opened |
| N P O | Online Pictures | Menu bar | FAIL | First try: Nothing opened (expected dialog "Online Pictures"). Open now: an edit box has the keyboard. Second try: Nothing opened (expected dialog "Online Pictures"). Open now: an edit box has the keyboard |
| N G | Signature Line | None | not run | No such control on the Mac ribbon |
| N H | Header menu | Ribbon drop-down | located | "Header" found exactly once on the Insert tab; not pressed |
| N I | Link | Menu bar | dialog verified | "Insert Hyperlink" opened |
| N J | Object menu | Ribbon drop-down | located | "Object" found exactly once on the Insert tab; not pressed |
| N K | Bookmark | Menu bar | dialog verified | "Bookmark" opened |
| N L | New Comment | Ribbon button | located | "Comment" found exactly once on the Insert tab; not pressed |
| N M | SmartArt menu | Ribbon drop-down | located | "SmartArt" found exactly once on the Insert tab; not pressed |
| N N P | Blank Page | None | not run | No such control on the Mac ribbon |
| N N S | Icons | Ribbon button | located | "Icons" found exactly once on the Insert tab; not pressed |
| N N U | Page Number menu | Ribbon drop-down | located | "Page Number" found exactly once on the Insert tab; not pressed |
| N N V | Online Video (Media menu) | Ribbon drop-down | located | "Media" found exactly once on the Insert tab; not pressed |
| N O | Footer menu | Ribbon drop-down | located | "Footer" found exactly once on the Insert tab; not pressed |
| N Q | Quick Parts | None | not run | No such control on the Mac ribbon |
| N R C | Drop Cap menu | Ribbon drop-down | located | "Drop Cap" found exactly once on the Insert tab; not pressed |
| N R F | Cross-reference | Menu bar | FAIL | First try: Nothing opened (expected dialog "Cross-reference"). Open now: nothing. Second try: The scratch workbook was not the window in front, so the action was not run |
| N S 3 | 3D Models menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N S C | Screenshot menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N S H | Shapes gallery | Ribbon drop-down | not run | The scratch workbook was not in front |
| N T | Table menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N U | Symbol | Ribbon button | not run | The scratch workbook was not in front |
| N V | Cover Page (Pages menu) | Ribbon drop-down | not run | The scratch workbook was not in front |
| N W | WordArt gallery | Ribbon drop-down | not run | The scratch workbook was not in front |
| N X | Text Box menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N Z L | Links menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| P A A | Align menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| P A E | Send backward menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| P A F F | Bring forward | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| P A F H | Bring in front of text | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| P A F R | Bring to front | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| P A G G | Group objects | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| P A G U | Ungroup objects | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| P A P | Selection pane on/off | Ribbon button | not run | The scratch workbook was not in front |
| P A Y H | Flip horizontal | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| P A Y L | Rotate left 90 | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| P A Y M | More rotation options | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| P A Y R | Rotate right 90 | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| P A Y V | Flip vertical | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| P B | Breaks menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| P H | Hyphenation menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| P I L | Indent left box | Ribbon box | not run | The scratch workbook was not in front |
| P I R | Indent right box | Ribbon box | not run | The scratch workbook was not in front |
| P J C | More columns | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| P L N C | Line numbers: continuous | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| P L N L | Line numbering options | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| P L N N | Line numbers: none | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| P L N P | Suppress line numbers for paragraph | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| P L N R | Line numbers: restart each page | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| P L N S | Line numbers: restart each section | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| P M A | Custom margins | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| P O | Orientation menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| P P O | Position menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| P S A | Spacing after box | Ribbon box | not run | The scratch workbook was not in front |
| P S B | Spacing before box | Ribbon box | not run | The scratch workbook was not in front |
| P S Z | Page size menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| P T W | Wrap text menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| R A 1 | Check Accessibility | Ribbon button | not run | The scratch workbook was not in front |
| R A 2 | Accept menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| R C | New Comment | Ribbon button | not run | The scratch workbook was not in front |
| R D | Delete comment menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| R E | Thesaurus | Ribbon button | not run | The scratch workbook was not in front |
| R F | Previous change | Ribbon button | not run | The scratch workbook was not in front |
| R G | Track Changes menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| R H 1 | Next change | Ribbon button | not run | The scratch workbook was not in front |
| R J | Reject menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| R L | Translate menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| R M | Compare menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| R N | Next comment | Ribbon button | not run | The scratch workbook was not in front |
| R O N | Linked Notes | None | not run | No such control on the Mac ribbon |
| R P 1 | Show Comments menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| R P B | Block Authors | Menu bar | not run | No check has been written for this sequence |
| R P E | Protect menu (Restrict Editing) | Ribbon drop-down | not run | The scratch workbook was not in front |
| R R A | Read Aloud | Ribbon button | not run | The scratch workbook was not in front |
| R S | Spelling & Grammar menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| R T D | Display for Review | None | not run | No such control on the Mac ribbon |
| R T M | Show Markup | None | not run | No such control on the Mac ribbon |
| R T P | Reviewing Pane on/off | Ribbon button | not run | The scratch workbook was not in front |
| R U | Language | Ribbon button | not run | The scratch workbook was not in front |
| R V | Previous comment | Ribbon button | not run | The scratch workbook was not in front |
| R W | Word Count | Ribbon button | not run | The scratch workbook was not in front |
| S A | Add text menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| S B | Bibliography menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| S C | Insert citation | Ribbon button | not run | The scratch workbook was not in front |
| S D | Update index | Ribbon button | not run | The scratch workbook was not in front |
| S E | Insert endnote | Ribbon button | not run | The scratch workbook was not in front |
| S F | Insert footnote | Ribbon button | not run | The scratch workbook was not in front |
| S G | Insert table of figures | Ribbon button | not run | The scratch workbook was not in front |
| S H | Show notes | Ribbon button | not run | The scratch workbook was not in front |
| S I | Mark citation | Ribbon button | not run | The scratch workbook was not in front |
| S L | Citation style menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| S M | Manage sources (Citations pane) | Ribbon button | not run | The scratch workbook was not in front |
| S N | Mark index entry | Ribbon button | not run | The scratch workbook was not in front |
| S O | Next footnote menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| S P | Insert caption | Ribbon button | not run | The scratch workbook was not in front |
| S R F | Cross-reference | Ribbon button | not run | The scratch workbook was not in front |
| S S | Insert table of authorities | Ribbon button | not run | The scratch workbook was not in front |
| S T C | Custom table of contents | Ribbon drop-down item | FAIL | First try: The scratch workbook was not the window in front, so the action was not run. Second try: The scratch workbook was not the window in front, so the action was not run |
| S T R | Remove table of contents | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| S U | Update table of contents | Ribbon button | not run | The scratch workbook was not in front |
| S V | Update table of figures | Ribbon button | not run | The scratch workbook was not in front |
| S X | Insert index | Ribbon button | not run | The scratch workbook was not in front |
| W 1 | One Page | Ribbon button | not run | The scratch workbook was not in front |
| W 2 | Multiple Pages | Ribbon button | not run | The scratch workbook was not in front |
| W A | Arrange All | Ribbon button | not run | The scratch workbook was not in front |
| W B | View Side by Side | None | not run | No such control on the Mac ribbon |
| W E | Draft view | Ribbon button | not run | The scratch workbook was not in front |
| W F | Read Mode | None | not run | No such control on the Mac ribbon |
| W G | Gridlines on/off | Ribbon button | not run | The scratch workbook was not in front |
| W I | Page Width | Ribbon button | not run | The scratch workbook was not in front |
| W J | Zoom to 100% | Ribbon button | not run | The scratch workbook was not in front |
| W K | Navigation Pane on/off | Ribbon button | not run | The scratch workbook was not in front |
| W L | Web Layout | Ribbon button | not run | The scratch workbook was not in front |
| W M | Macros menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| W N | New Window | Ribbon button | not run | The scratch workbook was not in front |
| W P | Print Layout | Ribbon button | not run | The scratch workbook was not in front |
| W Q | Zoom | Ribbon button | not run | The scratch workbook was not in front |
| W R | Ruler on/off | Ribbon button | not run | The scratch workbook was not in front |
| W S | Split window | Ribbon button | not run | The scratch workbook was not in front |
| W T | Reset Window Position | None | not run | No such control on the Mac ribbon |
| W U | Outline view | Ribbon button | not run | The scratch workbook was not in front |
| W W | Switch Windows menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| W Y S | Synchronous Scrolling | None | not run | No such control on the Mac ribbon |

## Locators

Every menu path and ribbon control named in `sequences.json`, looked up in Excel without pressing anything. An action is only ever sent to something that matches exactly once; with no match or several, nothing is pressed. (Options inside dialogs and items inside drop-downs are held to the same rule when the action runs.)

Locators: 218 of 218 menu paths and ribbon controls match exactly one thing in Excel.

## KeyTip positions

Where the letter badges go on Excel's ribbon, read from the real ribbon through Accessibility with the scratch workbook in front. Frames are x,y of the top-left corner and width x height, in screen points. "Not found" keys are listed in the floating panel instead. Keys that have no ribbon home at all (drop-down items such as Alt H O I, and the Excel 2003 menu keys) are always in the panel and are not listed here.

| Keys so far | Badge goes on | Result |
|-------------|---------------|--------|
| G | the Design tab | found at 282,73 68x26 |
| G D | Set as Default (Design tab) | found at 880,143 105x26 |
| G P B | Page Borders (Design tab) | found at 1148,108 45x66 |
| G P C | Page Color (Design tab) | found at 1098,108 50x66 |
| G P C M | More Colors... (Design tab) | NOT FOUND (or not exactly one match) on the ribbon |
| G P S | Paragraph Spacing (Design tab) | found at 880,111 138x26 |
| G P W | Watermark (Design tab) | found at 1037,108 61x66 |
| G S | show more items (Design tab) | found at 761,112 18x58 |
| G T C | Colors (Design tab) | found at 780,108 50x66 |
| G T F | Fonts (Design tab) | found at 830,108 50x66 |
| G T H | Themes (Design tab) | found at 118,108 50x66 |
| G T H A | Save Current Theme... (Design tab) | NOT FOUND (or not exactly one match) on the ribbon |
| G T H B | Browse for Themes... (Design tab) | NOT FOUND (or not exactly one match) on the ribbon |
| G T H R | Reset to Theme from Template (Design tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H | the Home tab | found at 108,73 62x26 |
| H 1 | Bold (Home tab) | found at 212,143 26x26 |
| H 2 | Italic (Home tab) | found at 238,143 26x26 |
| H 3 | Underline (Home tab) | found at 264,143 38x26 |
| H 4 | Strikethrough (Home tab) | found at 302,143 26x26 |
| H 5 | Subscript (Home tab) | found at 328,143 26x26 |
| H 6 | Superscript (Home tab) | found at 354,143 26x26 |
| H 7 | Change Case (Home tab) | found at 436,111 38x26 |
| H 7 C | Capitalize Each Word (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 7 L | lowercase (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 7 S | Sentence case. (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 7 T | tOGGLE cASE (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 7 U | UPPERCASE (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 8 | Show formatting marks (Home tab) | found at 771,111 26x26 |
| H A C | Center (Home tab) | found at 560,143 26x26 |
| H A I | Increase Indent (Home tab) | found at 689,111 26x26 |
| H A J | Justify (Home tab) | found at 612,143 26x26 |
| H A L | Align Left (Home tab) | found at 534,143 26x26 |
| H A O | Decrease Indent (Home tab) | found at 663,111 26x26 |
| H A R | Align Right (Home tab) | found at 586,143 26x26 |
| H B | Borders (Home tab) | found at 744,143 38x26 |
| H B A | All Borders (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B B | Bottom Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B D | Draw Table (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B G | View Gridlines (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B H | Horizontal Line (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B I | Inside Borders (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B L | Left Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B N | No Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B O | Borders and Shading... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B P | Top Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B R | Right Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B S | Outside Borders (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B U | Diagonal Up Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B V | Inside Vertical Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B W | Diagonal Down Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H B Z | Inside Horizontal Border (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H C | Copy (Home tab) | found at 169,129 24x22 |
| H D | Dictate (Home tab) | found at 923,108 42x66 |
| H E | Clear Formatting (Home tab) | found at 489,111 26x26 |
| H F C | Font Color (Home tab) | found at 471,143 38x26 |
| H F C G | Gradient (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F C G M | More Gradients... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F C M | More Colors... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F F | Font: (Home tab) | found at 212,111 101x26 |
| H F G | Grow Font (Home tab) | found at 369,111 26x26 |
| H F K | Shrink Font (Home tab) | found at 395,111 26x26 |
| H F P | Format (Home tab) | found at 169,151 24x22 |
| H F S | Font Size: (Home tab) | found at 313,111 56x26 |
| H F Y | Styles Pane (Home tab) | found at 866,108 38x66 |
| H H | Shading (Home tab) | found at 706,143 38x26 |
| H H M | More Colors... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H I | Text Highlight Color (Home tab) | found at 433,143 38x26 |
| H K | Line and Paragraph Spacing (Home tab) | found at 653,143 38x26 |
| H K 1 | 1.0 (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K 2 | 1.15 (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K 3 | 1.5 (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K 4 | 2.0 (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K 5 | 2.5 (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K 6 | 3.0 (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K A | Remove Space After Paragraph (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K B | Add Space Before Paragraph (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K L | Line Spacing Options… (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L | Styles (Home tab) | found at 816,108 50x66 |
| H L C | Clear Formatting (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H M | Multilevel List (Home tab) | found at 610,111 38x26 |
| H M D | Define New Multilevel List... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H M L | Define New List Style... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H N | Numbering (Home tab) | found at 572,111 38x26 |
| H N D | Define New Number Format... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S O | Sort (Home tab) | found at 730,111 26x26 |
| H T E | Text Effects (Home tab) | found at 395,143 38x26 |
| H T E G | Glow (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T E G G | Glow Options... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T E O | Outline (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T E O M | More Outline Colors... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T E R | Reflection (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T E R R | Reflection Options... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T E S | Shadow (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T E S S | Shadow Options... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H U | Bullets (Home tab) | found at 534,111 38x26 |
| H U D | Define New Bullet... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H V | Paste (Home tab) | found at 119,108 50x66 |
| H X | Cut (Home tab) | found at 169,107 24x22 |
| J I | the Draw tab | found at 227,73 57x26 |
| J I A | Add (Draw tab) | found at 472,108 50x66 |
| J I D | Draw (Draw tab) | found at 117,108 38x66 |
| J I E | Eraser (Draw tab) | found at 155,108 50x66 |
| J I E L | Small Eraser (Draw tab) | NOT FOUND (or not exactly one match) on the ribbon |
| J I E M | Medium Eraser (Draw tab) | NOT FOUND (or not exactly one match) on the ribbon |
| J I E S | Stroke Eraser (Draw tab) | NOT FOUND (or not exactly one match) on the ribbon |
| J I T | Draw with
Trackpad (Draw tab) | found at 541,108 62x67 |
| M | the Mailings tab | found at 507,73 77x26 |
| M B | Update Labels (Mailings tab) | found at 613,108 43x66 |
| M D | Edit Recipient List (Mailings tab) | found at 345,108 74x66 |
| M E | Envelopes (Mailings tab) | found at 117,108 57x66 |
| M F | Finish & Merge (Mailings tab) | found at 1137,108 50x66 |
| M I | Insert Merge Field (Mailings tab) | found at 497,108 65x66 |
| M L | Labels (Mailings tab) | found at 174,108 39x66 |
| M N | Find Recipient (Mailings tab) | found at 720,143 106x26 |
| M P | Preview Results (Mailings tab) | found at 675,108 45x66 |
| M R | Select Recipients (Mailings tab) | found at 287,108 58x66 |
| M S | Start Mail Merge (Mailings tab) | found at 232,108 54x66 |
| M U | Rules (Mailings tab) | found at 563,108 50x66 |
| N | the Insert tab | found at 168,73 61x26 |
| N C | Chart (Insert tab) | found at 446,129 70x22 |
| N D | Date & Time (Insert tab) | found at 1095,129 24x22 |
| N E | Equation (Insert tab) | found at 1150,108 50x66 |
| N P | Pictures (Insert tab) | found at 258,108 50x66 |
| N H | Header (Insert tab) | found at 776,108 50x66 |
| N J | Object (Insert tab) | found at 1095,151 36x22 |
| N L | Comment (Insert tab) | found at 702,108 55x66 |
| N M | SmartArt (Insert tab) | found at 446,107 87x22 |
| N N S | Icons (Insert tab) | found at 358,108 38x66 |
| N N U | Page Number (Insert tab) | found at 876,108 50x66 |
| N N V | Media (Insert tab) | found at 564,108 50x66 |
| N O | Footer (Insert tab) | found at 826,108 50x66 |
| N R C | Drop Cap (Insert tab) | found at 1045,108 50x66 |
| N S 3 | 3D Models (Insert tab) | found at 396,108 50x66 |
| N S C | Screenshot (Insert tab) | found at 446,151 99x22 |
| N S H | Shapes (Insert tab) | found at 308,108 50x66 |
| N T | Table (Insert tab) | found at 189,108 50x66 |
| N U | Advanced Symbol (Insert tab) | found at 1201,108 56x66 |
| N V | Pages (Insert tab) | found at 120,108 50x66 |
| N W | WordArt (Insert tab) | found at 995,108 50x66 |
| N X | Text Box (Insert tab) | found at 945,108 50x66 |
| N Z L | Links (Insert tab) | found at 633,108 50x66 |
| P | the Layout tab | found at 348,73 67x26 |
| P A A | Align (Layout tab) | found at 1086,108 50x66 |
| P A E | Send Backward (Layout tab) | found at 977,108 55x66 |
| P A F | Bring Forward (Layout tab) | found at 927,108 50x66 |
| P A F F | Bring Forward (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P A F H | Bring in Front of Text (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P A F R | Bring to Front (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P A G | Group (Layout tab) | found at 1136,108 50x66 |
| P A G G | Group (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P A G U | Ungroup (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P A P | Selection Pane (Layout tab) | found at 1033,108 53x66 |
| P A Y | Rotate (Layout tab) | found at 1186,108 50x66 |
| P A Y H | Flip Horizontal (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P A Y L | Rotate Left 90° (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P A Y M | More Rotation Options... (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P A Y R | Rotate Right 90° (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P A Y V | Flip Vertical (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P B | Breaks (Layout tab) | found at 329,108 50x66 |
| P H | Hyphenation (Layout tab) | found at 379,143 107x26 |
| P I L | Left: (Layout tab) | found at 578,130 78x20 |
| P I R | Right: (Layout tab) | found at 578,152 78x20 |
| P J | Columns (Layout tab) | found at 279,108 50x66 |
| P J C | More Columns... (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P L N | Line Numbers (Layout tab) | found at 379,111 113x26 |
| P L N C | Continuous (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P L N L | Line Numbering Options... (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P L N N | None (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P L N P | Suppress for Current Paragraph (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P L N R | Restart Each Page (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P L N S | Restart Each Section (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P M | Margins (Layout tab) | found at 117,108 50x66 |
| P M A | Custom Margins... (Layout tab) | NOT FOUND (or not exactly one match) on the ribbon |
| P O | Orientation (Layout tab) | found at 167,108 62x66 |
| P P O | Position (Layout tab) | found at 827,108 50x66 |
| P S A | After: (Layout tab) | found at 730,152 78x20 |
| P S B | Before: (Layout tab) | found at 730,130 78x20 |
| P S Z | Size (Layout tab) | found at 229,108 50x66 |
| P T W | Wrap Text (Layout tab) | found at 877,108 50x66 |
| R | the Review tab | found at 582,73 69x26 |
| R A 1 | Check Accessibility (Review tab) | found at 266,108 69x66 |
| R A 2 | Accept (Review tab) | found at 903,108 50x66 |
| R C | New Comment (Review tab) | found at 481,108 55x66 |
| R D | Delete (Review tab) | found at 536,107 75x22 |
| R E | Thesaurus (Review tab) | found at 154,129 24x22 |
| R F | Previous Change (Review tab) | found at 1003,111 26x26 |
| R G | Tracking (Review tab) | found at 758,108 50x66 |
| R H 1 | Next Change (Review tab) | found at 1003,143 26x26 |
| R J | Reject (Review tab) | found at 953,108 50x66 |
| R L | Translate (Review tab) | found at 354,108 52x66 |
| R M | Compare (Review tab) | found at 1048,108 52x66 |
| R N | Next (Review tab) | found at 613,111 57x26 |
| R P 1 | Show Comments (Review tab) | found at 613,143 126x26 |
| R P E | Protect (Review tab) | found at 1119,108 50x66 |
| R R A | Read Aloud (Review tab) | found at 209,108 38x66 |
| R S | Spelling and Grammar (Review tab) | found at 154,107 36x22 |
| R T P | Reviewing (Review tab) | found at 827,108 57x66 |
| R U | Language (Review tab) | found at 407,108 55x66 |
| R V | Previous (Review tab) | found at 536,151 76x22 |
| R W | Word Count (Review tab) | found at 154,151 24x22 |
| S | the References tab | found at 413,73 96x26 |
| S A | Add Text (References tab) | found at 170,111 87x26 |
| S B | Bibliography (References tab) | found at 618,143 106x26 |
| S C | Insert Citation (References tab) | found at 522,108 45x66 |
| S D | Update Index (References tab) | found at 1045,143 26x26 |
| S E | Insert Endnote (References tab) | found at 341,108 48x66 |
| S F | Insert Footnote (References tab) | found at 290,108 51x66 |
| S G | Insert Table of Figures (References tab) | found at 807,108 65x66 |
| S H | Show Notes (References tab) | found at 389,143 94x26 |
| S I | Mark Citation (References tab) | found at 1090,108 45x66 |
| S L | Style: (References tab) | found at 640,111 102x26 |
| S M | Citations (References tab) | found at 567,108 51x66 |
| S N | Mark Entry (References tab) | found at 1007,108 38x66 |
| S O | Next Footnote (References tab) | found at 389,111 113x26 |
| S P | Insert Caption (References tab) | found at 761,108 45x66 |
| S R F | Cross-reference (References tab) | found at 872,143 116x26 |
| S S | Insert Table of Authorities (References tab) | found at 1136,111 26x26 |
| S T | Table of Contents (References tab) | found at 118,108 52x66 |
| S T C | Custom Table of Contents... (References tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S T R | Remove Table of Contents (References tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S U | Update Table@Update Table (References tab) | found at 170,143 101x26 |
| S V | Update Table@Update Table of Figures (References tab) | found at 872,111 101x26 |
| S X | Insert Index (References tab) | found at 1045,111 26x26 |
| W | the View tab | found at 649,73 55x26 |
| W 1 | One Page (View tab) | found at 674,107 82x22 |
| W 2 | Multiple Pages (View tab) | found at 674,129 107x22 |
| W A | Arrange All (View tab) | found at 847,108 46x66 |
| W E | Draft (View tab) | found at 197,143 59x26 |
| W G | Gridlines (View tab) | found at 460,129 75x22 |
| W I | Page Width (View tab) | found at 674,151 91x22 |
| W J | Zoom to 100% (View tab) | found at 627,108 47x66 |
| W K | Navigation Pane (View tab) | found at 460,151 110x22 |
| W L | Web Layout (View tab) | found at 157,108 40x66 |
| W M | Macros (View tab) | found at 1021,108 50x66 |
| W N | New Window (View tab) | found at 800,108 46x66 |
| W P | Print Layout (View tab) | found at 117,108 40x66 |
| W Q | Zoom (View tab) | found at 589,108 38x66 |
| W R | Ruler (View tab) | found at 460,107 58x22 |
| W S | Split (View tab) | found at 893,108 38x66 |
| W U | Outline (View tab) | found at 197,111 70x26 |
| W W | Switch Windows (View tab) | found at 950,108 51x66 |

KeyTips: 167 of 241 badge positions found on the ribbon; the other 74 fall back to the floating panel.

Each tab was shown and read the way the live hints do it, within their 0.7 s allowance. Measured: Design 0.38 s, Home 0.17 s, Draw 0.15 s, Mailings 0.15 s, Insert 0.15 s, Layout 0.15 s, Review 0.15 s, References 0.16 s, View 0.15 s.

