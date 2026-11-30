# Self-test results

Last written by `AltPath --self-test --app powerpoint` on Nov 29, 2026 at 7:21 PM, PowerPoint 16.115.2. A run of only some sequences replaces just their rows; the workbook lists below are from the last run.
Every action was run through the same code the keyboard uses, on a scratch workbook the test created itself. This page is written from `Resources/selftest-results.json`, the file the app itself consults: a sequence is only switched on if that file holds a pass for the entry exactly as it is written in `sequences.json`.

- Open workbooks before: missing value
- Scratch workbook created by the test: Presentation3
- Open workbooks after: missing value
- The scratch workbook was closed without saving and the list of open workbooks is unchanged.
- Hint panel and KeyTip overlay: OK: panel shown=true, overlay shown=true with 37 badges, Excel still the front app=true, same Excel window focused=true, Excel's focused element before/after=AXLayoutArea/AXLayoutArea, a hint window became key or the app became active=false, flash hid itself=true
- Totals: 23 FAIL, 12 dialog verified, 25 located, 135 not run, 42 pass

What the results mean: **pass** = the effect was read back from the scratch workbook, was right, was not there before the action, and (for everything Excel can undo) Edit > Undo put the sheet back as it was. **dialog verified** = the expected dialog, menu or edit box opened and was closed again without changing anything. **unverified** = the action ran without an error and changed no cell, but Excel offers no way to read its effect back. **FAIL**, **unverified** and **not run** = the sequence stays switched off.

| Keys | What it does | Route | Result | Detail |
|------|--------------|-------|--------|--------|
| A A A | Add Animation | None | not run | No such control on the Mac ribbon |
| A A P | Animation Painter | Ribbon button | located | "Animation Painter" found exactly once on the Animations tab; not pressed |
| A C | Animation Pane on/off | Ribbon button | located | "Animation Pane" found exactly once on the Animations tab; not pressed |
| A D | Animation duration box | Ribbon box | located | "Duration:" found exactly once on the Animations tab; not pressed |
| A E | Move animation earlier | None | not run | No such control on the Mac ribbon |
| A L | Move animation later | None | not run | No such control on the Mac ribbon |
| A M | Effect Options menu | Ribbon drop-down | located | "Effect Options" found exactly once on the Animations tab; not pressed |
| A P A | AutoPreview on/off | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| A P P | Preview animations | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| A S | Animation gallery | None | not run | No such control on the Mac ribbon (the Mac tab has two unnamed 'show more items' buttons that cannot be told apart) |
| A T A | Start after previous | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| A T C | Start on click | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| A T W | Start with previous | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| G B B | Format Background | Menu bar | not run | No check has been written for this sequence |
| G D | Designer (Mac: Design Suggestions) | Ribbon button | located | "Design Suggestions" found exactly once on the Design tab; not pressed |
| G H | Themes gallery | Ribbon drop-down | located | "show more items" found exactly once on the Design tab; not pressed |
| G S C | Custom slide size (Page Setup) | Ribbon drop-down item | dialog verified | "Page Setup" opened |
| G V B B | Format background | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| G V B R | Reset slide background | Ribbon drop-down item | pass | read back "true" (before: "false"); "Undo Reset Slide Background" put the sheet back |
| G V C C | Customize theme colors | Ribbon drop-down item | dialog verified | "Create Theme Colors" opened |
| G V C R | Reset slide theme colors | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| G V F | Theme fonts gallery | Ribbon drop-down | FAIL | First try: Nothing opened (expected popup "Customize Fonts..."). Open now: nothing. Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| H 1 | Bold on/off | Ribbon button | pass | read back "true" (before: "false"); "Undo Bold" put the sheet back |
| H 2 | Italic on/off | Ribbon button | located | "Italic" found exactly once on the Home tab; not pressed |
| H 3 | Underline on/off | Ribbon button | located | "Underline" found exactly once on the Home tab; not pressed |
| H 4 | Strikethrough on/off | Ribbon button | located | "Strikethrough" found exactly once on the Home tab; not pressed |
| H 5 | Text shadow | None | not run | No such control on the Mac ribbon |
| H 6 L | Character spacing: loose | Ribbon drop-down item | pass | read back "3.0" (before: "0.0"); "Undo Character Spacing" put the sheet back |
| H 6 M | More spacing... | Ribbon drop-down item | dialog verified | "Font" opened |
| H 6 N | Character spacing: normal | Ribbon drop-down item | pass | read back "0.0" (before: "3.0"); "Undo Character Spacing" put the sheet back |
| H 6 O | Character spacing: very loose | Ribbon drop-down item | pass | read back "6.0" (before: "0.0"); "Undo Character Spacing" put the sheet back |
| H 6 T | Character spacing: tight | Ribbon drop-down item | pass | read back "-1.5" (before: "0.0"); "Undo Character Spacing" put the sheet back |
| H 6 V | Character spacing: very tight | Ribbon drop-down item | pass | read back "-3.0" (before: "0.0"); "Undo Character Spacing" put the sheet back |
| H 7 C | Capitalize Each Word | Ribbon drop-down item | pass | read back "Body Line One" (before: "body line one"); "Undo Change Case" put the sheet back |
| H 7 L | lowercase | Ribbon drop-down item | pass | read back "body line one" (before: "Body Line One"); "Undo Change Case" put the sheet back |
| H 7 S | Sentence case | Ribbon drop-down item | pass | read back "Body line one" (before: "body line one"); "Undo Change Case" put the sheet back |
| H 7 T | tOGGLE cASE | Ribbon drop-down item | pass | read back "bODY LINE ONE" (before: "Body line one"); "Undo Change Case" put the sheet back |
| H 7 U | UPPERCASE | Ribbon drop-down item | pass | read back "BODY LINE ONE" (before: "Body line one"); "Undo Change Case" put the sheet back |
| H A C | Center | Ribbon button | located | "Center" found exactly once on the Home tab; not pressed |
| H A D H | Text direction: horizontal | Ribbon drop-down item | pass | read back "horizontal" (before: "upward"); "Undo Text Direction" put the sheet back |
| H A D M | Text direction: more options... | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H A D O | Rotate all text 270° | Ribbon drop-down item | pass | read back "upward" (before: "horizontal"); "Undo Text Direction" put the sheet back |
| H A D R | Rotate all text 90° | Ribbon drop-down item | pass | read back "downward" (before: "horizontal"); "Undo Text Direction" put the sheet back |
| H A D S | Stacked text | Ribbon drop-down item | FAIL | First try: Read back "horizontal rotated east asian", expected "vertical" (before the action: "horizontal"). Second try: Read back "horizontal rotated east asian", expected "vertical" (before the action: "horizontal") |
| H A I | Increase list level | Ribbon button | located | "Demote" found exactly once on the Home tab; not pressed |
| H A J | Justify | Ribbon button | located | "Justify" found exactly once on the Home tab; not pressed |
| H A L | Align left | Ribbon button | located | "Align Left" found exactly once on the Home tab; not pressed |
| H A M H | Three columns | Ribbon drop-down item | pass | read back "3" (before: "1"); "Undo Columns" put the sheet back |
| H A M M | More columns... | Ribbon drop-down item | dialog verified | "Columns" opened |
| H A M O | One column | Ribbon drop-down item | pass | read back "1" (before: "2"); "Undo Columns" put the sheet back |
| H A M T | Two columns | Ribbon drop-down item | pass | read back "2" (before: "1"); "Undo Columns" put the sheet back |
| H A O | Decrease list level | Ribbon button | located | "Promote" found exactly once on the Home tab; not pressed |
| H A R | Align right | Ribbon button | located | "Align Right" found exactly once on the Home tab; not pressed |
| H A T B | Align text bottom | Ribbon drop-down item | pass | read back "anchor bottom" (before: "anchor top"); "Undo Align" put the sheet back |
| H A T M | Align text middle | Ribbon drop-down item | pass | read back "anchor middle" (before: "anchor top"); "Undo Align" put the sheet back |
| H A T O | Align text options... | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H A T T | Align text top | Ribbon drop-down item | pass | read back "anchor top" (before: "anchor bottom"); "Undo Align" put the sheet back |
| H C C | Copy | Ribbon drop-down item | pass | read back "Body line one" (before: "nothing copied yet"); no undo: copying is not an edit: PowerPoint puts nothing on its undo list (nor does it on Windows) (the Edit menu shows "Undo Typing") |
| H C I | Duplicate | Ribbon drop-down item | FAIL | First try: The action reported: "Duplicate" in the "Copy" drop-down is greyed out right now. Second try: The action reported: "Duplicate" in the "Copy" drop-down is greyed out right now |
| H E | Clear formatting | Ribbon button | located | "Clear Formatting" found exactly once on the Home tab; not pressed |
| H F C M | Font color: more colors... | Ribbon drop-down item | dialog verified | "Colors" opened |
| H F D | Find | Menu bar | dialog verified | "Find" opened |
| H F F | Font name box | Ribbon box | located | "Font:" found exactly once on the Home tab; not pressed |
| H F G | Increase font size | Ribbon button | located | "Increase Font Size" found exactly once on the Home tab; not pressed |
| H F K | Decrease font size | Ribbon button | located | "Decrease Font Size" found exactly once on the Home tab; not pressed |
| H F N | Font dialog | Menu bar | dialog verified | "Font" opened |
| H F O | Clipboard pane | None | not run | No such control on the Mac ribbon |
| H F P | Format Painter | Ribbon button | located | "Format" found exactly once on the Home tab; not pressed |
| H F S | Font size box | Ribbon box | located | "Font Size:" found exactly once on the Home tab; not pressed |
| H G A A | Align to slide | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H G A B | Align bottom | Ribbon drop-down item | pass | read back "0" (before: "-177"); "Undo Align Object" put the sheet back |
| H G A C | Align center | Ribbon drop-down item | pass | read back "0" (before: "-46"); "Undo Align Object" put the sheet back |
| H G A H | Distribute horizontally | Ribbon drop-down item | pass | read back "0" (before: "-46"); "Undo Distribute Object" put the sheet back |
| H G A L | Align left | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 584:623: execution error: Microsoft PowerPoint got an error: Can’t make left position of shape 2 of slide 34 of presentation "Presentation3" into type real. (-1700). Second try: Setting up the test sheet failed: 584:623: execution error: Microsoft PowerPoint got an error: Can’t make left position of shape 2 of slide 35 of presentation "Presentation3" into type real. (-1700) |
| H G A M | Align middle | Ribbon drop-down item | pass | read back "0" (before: "-79"); "Undo Align Object" put the sheet back |
| H G A O | Align selected objects | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H G A R | Align right | Ribbon drop-down item | pass | read back "0" (before: "-112"); "Undo Align Object" put the sheet back |
| H G A T | Align top | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 584:613: execution error: Microsoft PowerPoint got an error: Can’t make top of shape 2 of slide 38 of presentation "Presentation3" into type real. (-1700). Second try: Setting up the test sheet failed: 584:613: execution error: Microsoft PowerPoint got an error: Can’t make top of shape 2 of slide 39 of presentation "Presentation3" into type real. (-1700) |
| H G A V | Distribute vertically | Ribbon drop-down item | pass | read back "0" (before: "-79"); "Undo Distribute Object" put the sheet back |
| H G B | Send backward | Ribbon drop-down item | pass | read back "1" (before: "2"); "Undo Send Backward" put the sheet back |
| H G E | Regroup | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H G F | Bring forward | Ribbon drop-down item | pass | read back "3" (before: "2"); "Undo Bring Forward" put the sheet back |
| H G G | Group | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H G K | Send to back | Ribbon drop-down item | pass | read back "1" (before: "2"); "Undo Send to Back" put the sheet back |
| H G O H | Flip horizontal | Ribbon drop-down item | pass | read back "true" (before: "false"); "Undo Flip Object" put the sheet back |
| H G O L | Rotate left 90° | Ribbon drop-down item | pass | read back "270.0" (before: "0.0"); "Undo Rotate Object" put the sheet back |
| H G O M | More rotation options... | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H G O R | Rotate right 90° | Ribbon drop-down item | pass | read back "90.0" (before: "0.0"); "Undo Rotate Object" put the sheet back |
| H G O V | Flip vertical | Ribbon drop-down item | pass | read back "true" (before: "false"); "Undo Flip Object" put the sheet back |
| H G P | Selection pane | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H G R | Bring to front | Ribbon drop-down item | pass | read back "3" (before: "2"); "Undo Bring to Front" put the sheet back |
| H G U | Ungroup | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H I D | Duplicate slide | Ribbon drop-down item | pass | read back "Duplicate me" (before: "Altitude title"); "Undo Duplicate Slide" put the sheet back |
| H I L | Slides from outline | Ribbon drop-down item | FAIL | First try: A dialog opened but not the expected one ("Choose a File"): AXSheet "" showing: open, List, Where:, Choose a File, Cancel, Insert, sidebar, back, forward, search, list view, Recents, clock, Shared, Shared Folder, Favorites, Applications, Downloads, Arrow Down Circle, Desktop, Documents, document, Locations, iCloud Drive, iCloud, OneDrive, markveltre, home, Tags, Red. Second try: A dialog opened but not the expected one ("Choose a File"): AXSheet "" showing: open, List, Where:, Choose a File, Cancel, Insert, sidebar, back, forward, search, list view, Recents, clock, Shared, Shared Folder, Favorites, Applications, Downloads, Arrow Down Circle, Desktop, Documents, document, Locations, iCloud Drive, iCloud, OneDrive, markveltre, home, Tags, Red |
| H I R | Reuse slides | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H K 1 | Line spacing 1.0 | Ribbon drop-down item | pass | read back "1.0" (before: "0.899999976158"); "Undo Line Spacing" put the sheet back |
| H K 2 | Line spacing 2.0 | Ribbon drop-down item | pass | read back "2.0" (before: "0.899999976158"); "Undo Line Spacing" put the sheet back |
| H K 3 | Line spacing 3.0 | Ribbon drop-down item | pass | read back "3.0" (before: "0.899999976158"); "Undo Line Spacing" put the sheet back |
| H K 4 | Line spacing 2.5 | Ribbon drop-down item | pass | read back "2.5" (before: "0.899999976158"); "Undo Line Spacing" put the sheet back |
| H K 5 | Line spacing 1.5 | Ribbon drop-down item | pass | read back "1.5" (before: "0.899999976158"); "Undo Line Spacing" put the sheet back |
| H K L | Line spacing options... | Ribbon drop-down item | dialog verified | "Paragraph" opened |
| H L | Layout menu | Ribbon drop-down | located | "Layout" found exactly once on the Home tab; not pressed |
| H M | Convert to SmartArt menu | Ribbon drop-down | located | "Convert to SmartArt" found exactly once on the Home tab; not pressed |
| H N N | Bullets and numbering... | Ribbon drop-down item | dialog verified | "Bullets and Numbering" opened |
| H Q | Reset slide | Ribbon button | located | "Reset" found exactly once on the Home tab; not pressed |
| H R | Replace | Menu bar | FAIL | First try: Nothing opened (expected dialog "Replace"). Open now: nothing. Second try: Nothing opened (expected dialog "Replace"). Open now: nothing |
| H S E | Shape effects | None | not run | No such control on the Mac ribbon |
| H S F G M | More gradients... | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H S F M | More fill colors... | Ribbon drop-down item | dialog verified | "Colors" opened |
| H S F P | Picture fill... | Ribbon drop-down item | dialog verified | "Choose a Picture" opened |
| H S F T M | More textures... | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H S H | Shapes menu | Ribbon drop-down | located | "Shapes" found exactly once on the Home tab; not pressed |
| H S L | Select menu | None | not run | No such control on the Mac ribbon |
| H S O K M | Sketched: more lines... | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H S O M | More outline colors... | Ribbon drop-down item | dialog verified | "Colors" opened |
| H S O R M | Arrows: more arrows... | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H S O S M | Dashes: more lines... | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H S O W M | Outline weight: more lines... | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| H T A | Add section | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| H T C | Collapse all sections | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| H T E | Expand all sections | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| H T L | Remove all sections | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| H T M | Remove section | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| H T R | Rename section | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| H U N | Bullets and numbering... | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| H V | Paste menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| H X | Cut | Ribbon button | not run | The scratch workbook was not in front |
| J I A | Add pen menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| J I D | Draw (drawing mode) | None | not run | No such control on the Mac ribbon |
| J I E G | Segment eraser | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| J I E L | Small eraser | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| J I E M | Medium eraser | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| J I E S | Stroke eraser | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| J I L | Lasso Select | Ribbon button | not run | The scratch workbook was not in front |
| J I R | Ruler | None | not run | No such control on the Mac ribbon |
| J I T | Draw with Touch (Mac: Trackpad) | Ribbon button | not run | The scratch workbook was not in front |
| K E | Transition duration box | Ribbon box | not run | The scratch workbook was not in front |
| K F | Advance after time on/off | Ribbon button | not run | The scratch workbook was not in front |
| K I | Advance after time box | Ribbon box | not run | The scratch workbook was not in front |
| K L | Apply to all slides | Ribbon button | not run | The scratch workbook was not in front |
| K M | Advance on mouse click | Ribbon button | not run | The scratch workbook was not in front |
| K O | Effect Options menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| K P | Preview transition | Ribbon button | not run | The scratch workbook was not in front |
| K T | Transition gallery | Ribbon drop-down | not run | The scratch workbook was not in front |
| K U A | Applause sound | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| K U L | Loop until next sound | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| K U N | No transition sound | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| K U O | Other sound | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| K U S | Stop previous sound | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| N A | Photo Album | None | not run | No such control on the Mac ribbon |
| N C | Chart menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N D | Date & Time | Ribbon button | not run | The scratch workbook was not in front |
| N E | Equation menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N H | Header & Footer | Ribbon button | not run | The scratch workbook was not in front |
| N I | Link (hyperlink) | Ribbon button | not run | The scratch workbook was not in front |
| N J | Object | Ribbon button | not run | The scratch workbook was not in front |
| N K | Action settings | Ribbon button | not run | The scratch workbook was not in front |
| N L | New comment | Ribbon button | not run | The scratch workbook was not in front |
| N M | SmartArt menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N O | Audio menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N P | Pictures menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N R | Screen Recording | None | not run | No such control on the Mac ribbon |
| N S 3 | 3D Models menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N S C | Screenshot menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N S H | Shapes gallery | Ribbon drop-down | not run | The scratch workbook was not in front |
| N S N | Slide Number | Ribbon button | not run | The scratch workbook was not in front |
| N T | Table menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N U | Symbol | Ribbon button | not run | The scratch workbook was not in front |
| N V | Video menu | Ribbon drop-down | not run | The scratch workbook was not in front |
| N W | WordArt gallery | Ribbon drop-down | not run | The scratch workbook was not in front |
| N X | Text Box | Ribbon button | not run | The scratch workbook was not in front |
| R A 1 A | Check accessibility | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| R A 1 R | Reading order pane | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| R A 1 T | Alt text | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| R A 2 | Accept change | None | not run | No such control on the Mac ribbon |
| R C | New comment | Ribbon button | not run | The scratch workbook was not in front |
| R D A | Delete all comments on slide | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| R D D | Delete comment | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| R D P | Delete all comments in presentation | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| R E | Thesaurus | Ribbon button | not run | The scratch workbook was not in front |
| R F | Previous change | None | not run | No such control on the Mac ribbon |
| R G | Compare | None | not run | No such control on the Mac ribbon |
| R H | Next change | None | not run | No such control on the Mac ribbon |
| R I | Reviewing pane | None | not run | No such control on the Mac ribbon |
| R J | Reject change | None | not run | No such control on the Mac ribbon |
| R L | Translate | Ribbon button | not run | The scratch workbook was not in front |
| R N | Next comment | Ribbon button | not run | The scratch workbook was not in front |
| R P A | Show advanced markup | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| R P C | Comments pane | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| R P M | Show markup | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| R R | Smart Lookup | None | not run | No such control on the Mac ribbon |
| R S | Spelling | Ribbon button | not run | The scratch workbook was not in front |
| R U | Language | Ribbon button | not run | The scratch workbook was not in front |
| R V | Previous comment | Ribbon button | not run | The scratch workbook was not in front |
| R W | End review | None | not run | No such control on the Mac ribbon |
| S B | Play from start | Ribbon button | not run | The scratch workbook was not in front |
| S C | Play from current slide | Ribbon button | not run | The scratch workbook was not in front |
| S H | Hide slide on/off | Ribbon button | not run | The scratch workbook was not in front |
| S L A | Subtitles above slide | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| S L B | Subtitles bottom (overlaid) | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| S L T | Subtitles top (overlaid) | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| S L W | Subtitles below slide | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| S N B | Record from beginning | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| S N C | Record from current slide | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| S N L I | Clear timings on all slides | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| S N L N | Clear narration on current slide | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| S N L R | Clear narrations on all slides | Ribbon drop-down item | not run | No check has been written for this drop-down item |
| S N L T | Clear timing on current slide | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| S P | Play narrations on/off | Ribbon button | not run | The scratch workbook was not in front |
| S S | Set up slide show | Ribbon button | not run | The scratch workbook was not in front |
| S T | Rehearse timings | Ribbon button | not run | The scratch workbook was not in front |
| S U | Use timings on/off | Ribbon button | not run | The scratch workbook was not in front |
| S W W | Custom shows | Ribbon drop-down item | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |
| W A | Arrange all | Menu bar | not run | No check has been written for this sequence |
| W B | Black and white view | None | not run | No such control on the Mac ribbon |
| W C | Color view | None | not run | No such control on the Mac ribbon |
| W D | Reading view | Ribbon button | not run | The scratch workbook was not in front |
| W E | Cascade windows | None | not run | No such control on the Mac ribbon |
| W F | Fit to window | Ribbon button | not run | The scratch workbook was not in front |
| W G | Gridlines on/off | Ribbon button | not run | The scratch workbook was not in front |
| W H | Handout Master view | Ribbon button | not run | The scratch workbook was not in front |
| W I | Slide Sorter view | Ribbon button | not run | The scratch workbook was not in front |
| W K | Notes Master view | Ribbon button | not run | The scratch workbook was not in front |
| W L | Normal view | Ribbon button | not run | The scratch workbook was not in front |
| W M | Slide Master view | Ribbon button | not run | The scratch workbook was not in front |
| W N | New window | Menu bar | not run | No check has been written for this sequence |
| W O | Grayscale view | None | not run | No such control on the Mac ribbon |
| W P M | Macros | Ribbon button | not run | The scratch workbook was not in front |
| W P N | Notes pane on/off | Ribbon button | not run | The scratch workbook was not in front |
| W P O | Outline view | Ribbon button | not run | The scratch workbook was not in front |
| W Q | Zoom dialog | Ribbon button | not run | The scratch workbook was not in front |
| W R | Ruler on/off | Ribbon button | not run | The scratch workbook was not in front |
| W S | Guides on/off | Ribbon button | not run | The scratch workbook was not in front |
| W T | Notes Page view | Ribbon button | not run | The scratch workbook was not in front |
| W V | Move split | None | not run | No such control on the Mac ribbon |
| W W | Switch windows | None | not run | No such control on the Mac ribbon |
| W X | Grid and Guides dialog | Menu bar | FAIL | First try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712). Second try: Setting up the test sheet failed: 66:74: execution error: Microsoft PowerPoint got an error: AppleEvent timed out. (-1712) |

## Locators

Every menu path and ribbon control named in `sequences.json`, looked up in Excel without pressing anything. An action is only ever sent to something that matches exactly once; with no match or several, nothing is pressed. (Options inside dialogs and items inside drop-downs are held to the same rule when the action runs.)

Locators: 211 of 211 menu paths and ribbon controls match exactly one thing in Excel.

## KeyTip positions

Where the letter badges go on Excel's ribbon, read from the real ribbon through Accessibility with the scratch workbook in front. Frames are x,y of the top-left corner and width x height, in screen points. "Not found" keys are listed in the floating panel instead. Keys that have no ribbon home at all (drop-down items such as Alt H O I, and the Excel 2003 menu keys) are always in the panel and are not listed here.

| Keys so far | Badge goes on | Result |
|-------------|---------------|--------|
| A | the Animations tab | found at 439,73 95x26 |
| A A P | Animation Painter (Animations tab) | found at 1203,108 56x66 |
| A C | Animation Pane (Animations tab) | found at 1096,108 56x66 |
| A D | Duration: (Animations tab) | found at 1366,144 78x24 |
| A M | Effect Options (Animations tab) | found at 1046,108 50x66 |
| A P | Preview (Animations tab) | found at 115,108 50x66 |
| A P A | AutoPreview (Animations tab) | NOT FOUND (or not exactly one match) on the ribbon |
| A P P | Preview (Animations tab) | NOT FOUND (or not exactly one match) on the ribbon |
| A T | Start: (Animations tab) | found at 1342,111 102x26 |
| A T A | After Previous (Animations tab) | NOT FOUND (or not exactly one match) on the ribbon |
| A T C | On Click (Animations tab) | NOT FOUND (or not exactly one match) on the ribbon |
| A T W | With Previous (Animations tab) | NOT FOUND (or not exactly one match) on the ribbon |
| G | the Design tab | found at 281,73 68x26 |
| G D | Design Suggestions (Design tab) | found at 1557,108 68x66 |
| G H | show more items (Design tab) | found at 1165,112 18x58 |
| G S | Slide Size (Design tab) | found at 1488,108 50x66 |
| G S C | Page Setup... (Design tab) | NOT FOUND (or not exactly one match) on the ribbon |
| G V | Variants (Design tab) | found at 1203,108 50x66 |
| G V B | Background Styles (Design tab) | found at 1353,108 66x66 |
| G V B B | Format Background... (Design tab) | NOT FOUND (or not exactly one match) on the ribbon |
| G V B R | Reset Slide Background (Design tab) | NOT FOUND (or not exactly one match) on the ribbon |
| G V C | Colors (Design tab) | found at 1253,108 50x66 |
| G V C C | Customize Colors... (Design tab) | NOT FOUND (or not exactly one match) on the ribbon |
| G V C R | Reset Slide Theme Colors (Design tab) | NOT FOUND (or not exactly one match) on the ribbon |
| G V F | Fonts (Design tab) | found at 1303,108 50x66 |
| H | the Home tab | found at 107,73 62x26 |
| H 1 | Bold (Home tab) | found at 405,143 26x26 |
| H 2 | Italic (Home tab) | found at 431,143 26x26 |
| H 3 | Underline (Home tab) | found at 457,143 26x26 |
| H 4 | Strikethrough (Home tab) | found at 483,143 26x26 |
| H 6 | Character Spacing (Home tab) | found at 561,143 38x26 |
| H 6 L | Loose (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 6 M | More Spacing... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 6 N | Normal (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 6 O | Very Loose (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 6 T | Tight (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 6 V | Very Tight (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 7 | Change Case (Home tab) | found at 599,143 38x26 |
| H 7 C | Capitalize Each Word (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 7 L | lowercase (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 7 S | Sentence case. (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 7 T | tOGGLE cASE (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H 7 U | UPPERCASE (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A C | Center (Home tab) | found at 773,143 26x26 |
| H A D | Text Direction (Home tab) | found at 866,143 38x26 |
| H A D H | Horizontal (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A D M | More Options... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A D O | Rotate all text 270° (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A D R | Rotate all text 90° (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A D S | Stacked (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A I | Demote (Home tab) | found at 864,111 26x26 |
| H A J | Justify (Home tab) | found at 825,143 26x26 |
| H A L | Align Left (Home tab) | found at 747,143 26x26 |
| H A M | Columns (Home tab) | found at 958,111 38x26 |
| H A M H | Three Columns (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A M M | More Columns... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A M O | One Column (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A M T | Two Columns (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A O | Promote (Home tab) | found at 838,111 26x26 |
| H A R | Align Right (Home tab) | found at 799,143 26x26 |
| H A T | Align Text (Home tab) | found at 904,143 38x26 |
| H A T B | Bottom (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A T M | Middle (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A T O | Align Text Options... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H A T T | Top (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H C | Copy (Home tab) | found at 168,129 68x22 |
| H C C | Copy (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H C I | Duplicate (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H E | Clear Formatting (Home tab) | found at 702,111 26x26 |
| H F C | Font Color (Home tab) | found at 690,143 38x26 |
| H F C M | More Colors... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H F F | Font: (Home tab) | found at 405,111 174x26 |
| H F G | Increase Font Size (Home tab) | found at 635,111 26x26 |
| H F K | Decrease Font Size (Home tab) | found at 661,111 26x26 |
| H F P | Format (Home tab) | found at 168,151 69x22 |
| H F S | Font Size: (Home tab) | found at 579,111 56x26 |
| H G | Arrange (Home tab) | found at 1172,108 50x66 |
| H G A | Align (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G A A | Align to Slide (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G A B | Align Bottom (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G A C | Align Center (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G A H | Distribute Horizontally (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G A L | Align Left (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G A M | Align Middle (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G A O | Align Selected Objects (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G A R | Align Right (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G A T | Align Top (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G A V | Distribute Vertically (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G B | Send Backward (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G E | Regroup (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G F | Bring Forward (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G G | Group (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G K | Send to Back (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G O | Rotate (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G O H | Flip Horizontal (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G O L | Rotate Left 90° (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G O M | More Rotation Options... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G O R | Rotate Right 90° (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G O V | Flip Vertical (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G P | Selection Pane... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G R | Bring to Front (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H G U | Ungroup (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H I | New Slide (Home tab) | found at 256,108 50x66 |
| H I D | Duplicate Slide (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H I L | Outline... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H I R | Reuse Slides... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K | Line Spacing (Home tab) | found at 905,111 38x26 |
| H K 1 | 1.0 (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K 2 | 2.0 (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K 3 | 3.0 (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K 4 | 2.5 (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K 5 | 1.5 (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H K L | Line Spacing Options... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H L | Layout (Home tab) | found at 306,107 76x22 |
| H M | Convert to SmartArt (Home tab) | found at 957,143 38x26 |
| H N | Numbering (Home tab) | found at 785,111 38x26 |
| H N N | Bullets and Numbering... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H Q | Reset (Home tab) | found at 306,129 61x22 |
| H S F | Shape Fill (Home tab) | found at 1272,111 91x26 |
| H S F G | Gradient (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S F G M | More Gradients... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S F M | More Fill Colors... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S F P | Picture... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S F T | Texture (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S F T M | More Textures... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S H | Shapes (Home tab) | found at 1065,108 50x66 |
| H S O | Shape Outline (Home tab) | found at 1272,143 113x26 |
| H S O K | Sketched (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S O K M | More Lines... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S O M | More Outline Colors... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S O R | Arrows (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S O R M | More Arrows... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S O S | Dashes (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S O S M | More Lines... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S O W | Weight (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H S O W M | More Lines... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T | Section (Home tab) | found at 306,151 80x22 |
| H T A | Add Section (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T C | Collapse All (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T E | Expand All (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T L | Remove All Sections (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T M | Remove Section (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H T R | Rename Section (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H U | Bullets (Home tab) | found at 747,111 38x26 |
| H U N | Bullets and Numbering... (Home tab) | NOT FOUND (or not exactly one match) on the ribbon |
| H V | Paste (Home tab) | found at 118,108 50x66 |
| H X | Cut (Home tab) | found at 168,107 51x22 |
| J I | the Draw tab | found at 226,73 57x26 |
| J I A | Add (Draw tab) | found at 271,108 50x66 |
| J I E | Eraser (Draw tab) | found at 116,108 50x66 |
| J I E G | Segment Eraser (Draw tab) | NOT FOUND (or not exactly one match) on the ribbon |
| J I E L | Small Eraser (Draw tab) | NOT FOUND (or not exactly one match) on the ribbon |
| J I E M | Medium Eraser (Draw tab) | NOT FOUND (or not exactly one match) on the ribbon |
| J I E S | Stroke Eraser (Draw tab) | NOT FOUND (or not exactly one match) on the ribbon |
| J I L | Lasso Select (Draw tab) | found at 166,108 38x66 |
| J I T | Draw with
Trackpad (Draw tab) | found at 340,108 62x67 |
| K | the Transitions tab | found at 347,73 94x26 |
| K E | Duration: (Transitions tab) | found at 1376,112 78x24 |
| K F | After: (Transitions tab) | found at 1469,143 59x26 |
| K I | Automatically (Transitions tab) | found at 1529,144 78x24 |
| K L | Apply To All (Transitions tab) | found at 1622,108 38x66 |
| K M | On Mouse Click (Transitions tab) | found at 1469,111 108x26 |
| K O | Effect Options (Transitions tab) | found at 1211,108 50x66 |
| K P | Preview (Transitions tab) | found at 115,108 45x66 |
| K T | show more items (Transitions tab) | found at 1192,112 18x58 |
| K U | Sound: (Transitions tab) | found at 1352,143 102x26 |
| K U A | Applause (Transitions tab) | NOT FOUND (or not exactly one match) on the ribbon |
| K U L | Loop Until Next Sound (Transitions tab) | NOT FOUND (or not exactly one match) on the ribbon |
| K U N | [No Sound] (Transitions tab) | NOT FOUND (or not exactly one match) on the ribbon |
| K U O | Other Sound... (Transitions tab) | NOT FOUND (or not exactly one match) on the ribbon |
| K U S | [Stop Previous Sound] (Transitions tab) | NOT FOUND (or not exactly one match) on the ribbon |
| N | the Insert tab | found at 167,73 61x26 |
| N C | Chart (Insert tab) | found at 638,108 50x66 |
| N D | Date & Time (Insert tab) | found at 1068,108 40x66 |
| N E | Equation (Insert tab) | found at 1214,108 50x66 |
| N H | Header & Footer (Insert tab) | found at 965,108 53x66 |
| N I | Link (Insert tab) | found at 757,108 38x66 |
| N J | Object (Insert tab) | found at 1155,108 39x66 |
| N K | Action (Insert tab) | found at 795,108 38x66 |
| N L | Comment (Insert tab) | found at 853,108 55x66 |
| N M | SmartArt (Insert tab) | found at 587,108 51x66 |
| N O | Audio (Insert tab) | found at 1377,108 50x66 |
| N P | Pictures (Insert tab) | found at 256,108 50x66 |
| N S 3 | 3D Models (Insert tab) | found at 537,108 50x66 |
| N S C | Screenshot (Insert tab) | found at 306,108 63x66 |
| N S H | Shapes (Insert tab) | found at 449,108 50x66 |
| N S N | Slide Number (Insert tab) | found at 1109,108 46x66 |
| N T | Table (Insert tab) | found at 187,108 50x66 |
| N U | Symbol (Insert tab) | found at 1264,108 43x66 |
| N V | Video (Insert tab) | found at 1327,108 50x66 |
| N W | WordArt (Insert tab) | found at 1018,108 50x66 |
| N X | Text Box (Insert tab) | found at 927,108 38x66 |
| R | the Review tab | found at 691,73 69x26 |
| R A 1 | Check Accessibility (Review tab) | found at 240,108 69x66 |
| R A 1 A | Check Accessibility (Review tab) | NOT FOUND (or not exactly one match) on the ribbon |
| R A 1 R | Reading Order Pane (Review tab) | NOT FOUND (or not exactly one match) on the ribbon |
| R A 1 T | Alt Text (Review tab) | NOT FOUND (or not exactly one match) on the ribbon |
| R C | New Comment (Review tab) | found at 572,108 55x66 |
| R D | Delete (Review tab) | found at 627,108 50x66 |
| R D A | Delete All Comments on Slide (Review tab) | NOT FOUND (or not exactly one match) on the ribbon |
| R D D | Delete (Review tab) | NOT FOUND (or not exactly one match) on the ribbon |
| R D P | Delete All Comments in Presentation (Review tab) | NOT FOUND (or not exactly one match) on the ribbon |
| R E | Thesaurus (Review tab) | found at 162,108 59x66 |
| R L | Translate (Review tab) | found at 329,108 52x66 |
| R N | Next (Review tab) | found at 727,108 38x66 |
| R P | Show Comments (Review tab) | found at 780,108 60x66 |
| R P A | Show Advanced Markup (Review tab) | NOT FOUND (or not exactly one match) on the ribbon |
| R P C | Comments Pane (Review tab) | NOT FOUND (or not exactly one match) on the ribbon |
| R P M | Show Markup (Review tab) | NOT FOUND (or not exactly one match) on the ribbon |
| R S | Spelling (Review tab) | found at 116,108 46x66 |
| R U | Language (Review tab) | found at 381,108 55x66 |
| R V | Previous (Review tab) | found at 677,108 49x66 |
| S | the Slide Show tab | found at 532,73 94x26 |
| S B | Play from Start (Slide Show tab) | found at 118,108 53x66 |
| S C | Play from Current Slide (Slide Show tab) | found at 171,108 72x66 |
| S H | Hide Slide (Slide Show tab) | found at 526,108 38x66 |
| S L | Subtitle Settings (Slide Show tab) | found at 969,143 127x26 |
| S L A | Above Slide (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S L B | Bottom (Overlaid) (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S L T | Top (Overlaid) (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S L W | Below Slide (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S N | Record (Slide Show tab) | found at 632,108 50x66 |
| S N B | From Beginning (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S N C | From Current Slide (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S N L | Clear (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S N L I | Clear Timings on All Slides (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S N L N | Clear Narration on Current Slide (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S N L R | Clear Narrations on All Slides (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S N L T | Clear Timing on Current Slide (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| S P | Play Narrations (Slide Show tab) | found at 682,143 106x26 |
| S S | Set Up Slide Show (Slide Show tab) | found at 464,108 61x66 |
| S T | Rehearse Timings (Slide Show tab) | found at 579,108 53x66 |
| S U | Use Timings (Slide Show tab) | found at 815,111 92x26 |
| S W | Custom Show (Slide Show tab) | found at 314,108 50x66 |
| S W W | Custom Slide Show (Slide Show tab) | NOT FOUND (or not exactly one match) on the ribbon |
| W | the View tab | found at 758,73 55x26 |
| W D | Reading View (View tab) | found at 277,108 47x66 |
| W F | Fit to Window (View tab) | found at 663,108 46x66 |
| W G | Gridlines (View tab) | found at 493,126 75x22 |
| W H | Handout Master (View tab) | found at 384,108 49x66 |
| W I | Slide Sorter (View tab) | found at 201,108 38x66 |
| W K | Notes Master (View tab) | found at 433,108 41x66 |
| W L | Normal (View tab) | found at 116,108 42x66 |
| W M | Slide Master (View tab) | found at 343,108 41x66 |
| W P M | Macros (View tab) | found at 728,108 43x66 |
| W P N | Notes (View tab) | found at 568,108 38x66 |
| W P O | Outline View (View tab) | found at 158,108 42x66 |
| W Q | Zoom (View tab) | found at 625,108 38x66 |
| W R | Ruler (View tab) | found at 493,107 58x22 |
| W S | Guides (View tab) | found at 493,145 66x22 |
| W T | Notes Page (View tab) | found at 239,108 38x66 |

KeyTips: 127 of 251 badge positions found on the ribbon; the other 124 fall back to the floating panel.

Each tab was shown and read the way the live hints do it, within their 0.7 s allowance. Measured: Animations 0.25 s, Design 0.15 s, Home 0.15 s, Draw 0.14 s, Transitions 0.15 s, Insert 0.15 s, Review 0.15 s, Slide Show 0.15 s, View 0.15 s.

