# Self-test results

Last written by `Altitude --self-test --app word` on Nov 21, 2026 at 8:24 PM, Word 16.115.1. A run of only some sequences replaces just their rows; the workbook lists below are from the last run.
Every action was run through the same code the keyboard uses, on a scratch workbook the test created itself. This page is written from `Resources/selftest-results.json`, the file the app itself consults: a sequence is only switched on if that file holds a pass for the entry exactly as it is written in `sequences.json`.

- Open workbooks before: missing value
- Scratch workbook created by the test: Document12
- Open workbooks after: missing value
- The scratch workbook was closed without saving and the list of open workbooks is unchanged.
- Hint panel and KeyTip overlay: OK: panel shown=true, overlay shown=true with 36 badges, Excel still the front app=true, same Excel window focused=true, Excel's focused element before/after=AXSplitGroup/AXSplitGroup, a hint window became key or the app became active=false, flash hid itself=true
- Totals: 156 located, 29 not run, 2 pass

What the results mean: **pass** = the effect was read back from the scratch workbook, was right, was not there before the action, and (for everything Excel can undo) Edit > Undo put the sheet back as it was. **dialog verified** = the expected dialog, menu or edit box opened and was closed again without changing anything. **unverified** = the action ran without an error and changed no cell, but Excel offers no way to read its effect back. **FAIL**, **unverified** and **not run** = the sequence stays switched off.

| Keys | What it does | Route | Result | Detail |
|------|--------------|-------|--------|--------|
| G D | Set as Default | Ribbon button | located | "Set as Default" found exactly once on the Design tab; not pressed |
| G P B | Page Borders | Ribbon button | located | "Page Borders" found exactly once on the Design tab; not pressed |
| G P C | Page Color menu | Ribbon drop-down | located | "Page Color" found exactly once on the Design tab; not pressed |
| G P S | Paragraph Spacing menu | Ribbon drop-down | located | "Paragraph Spacing" found exactly once on the Design tab; not pressed |
| G P W | Watermark | Ribbon button | located | "Watermark" found exactly once on the Design tab; not pressed |
| G S | Style Sets gallery | Ribbon drop-down | located | "show more items" found exactly once on the Design tab; not pressed |
| G T C | Theme Colors menu | Ribbon drop-down | located | "Colors" found exactly once on the Design tab; not pressed |
| G T E | Theme Effects | None | not run | No such control on the Mac ribbon |
| G T F | Theme Fonts menu | Ribbon drop-down | located | "Fonts" found exactly once on the Design tab; not pressed |
| G T H | Themes menu | Ribbon drop-down | located | "Themes" found exactly once on the Design tab; not pressed |
| H 1 | Bold on/off | Ribbon button | pass | read back "true" (before: "false"); "Undo Bold" put the sheet back |
| H 2 | Italic on/off | Ribbon button | located | "Italic" found exactly once on the Home tab; not pressed |
| H 3 | Underline menu | Ribbon drop-down | located | "Underline" found exactly once on the Home tab; not pressed |
| H 4 | Strikethrough on/off | Ribbon button | located | "Strikethrough" found exactly once on the Home tab; not pressed |
| H 5 | Subscript on/off | Ribbon button | located | "Subscript" found exactly once on the Home tab; not pressed |
| H 6 | Superscript on/off | Ribbon button | located | "Superscript" found exactly once on the Home tab; not pressed |
| H 7 | Change Case menu | Ribbon drop-down | located | "Change Case" found exactly once on the Home tab; not pressed |
| H 8 | Show/hide marks | Ribbon button | located | "Show formatting marks" found exactly once on the Home tab; not pressed |
| H A C | Center | Ribbon button | pass | read back "align paragraph center" (before: "align paragraph left"); "Undo Paragraph Alignment" put the sheet back |
| H A I | Increase indent | Ribbon button | located | "Increase Indent" found exactly once on the Home tab; not pressed |
| H A J | Justify | Ribbon button | located | "Justify" found exactly once on the Home tab; not pressed |
| H A L | Align left | Ribbon button | located | "Align Left" found exactly once on the Home tab; not pressed |
| H A O | Decrease indent | Ribbon button | located | "Decrease Indent" found exactly once on the Home tab; not pressed |
| H A R | Align right | Ribbon button | located | "Align Right" found exactly once on the Home tab; not pressed |
| H B | Borders menu | Ribbon drop-down | located | "Borders" found exactly once on the Home tab; not pressed |
| H C | Copy | Ribbon button | located | "Copy" found exactly once on the Home tab; not pressed |
| H D | Dictate | Ribbon button | located | "Dictate" found exactly once on the Home tab; not pressed |
| H E | Clear formatting | Ribbon button | located | "Clear Formatting" found exactly once on the Home tab; not pressed |
| H F C | Font color menu | Ribbon drop-down | located | "Font Color" found exactly once on the Home tab; not pressed |
| H F D | Find | None | not run | No such control on the Mac ribbon |
| H F F | Font name box | Ribbon box | located | "Font:" found exactly once on the Home tab; not pressed |
| H F G | Grow font | Ribbon button | located | "Grow Font" found exactly once on the Home tab; not pressed |
| H F K | Shrink font | Ribbon button | located | "Shrink Font" found exactly once on the Home tab; not pressed |
| H F N | Font dialog | None | not run | No such control on the Mac ribbon |
| H F O | Clipboard pane | None | not run | No such control on the Mac ribbon |
| H F P | Format Painter | Ribbon button | located | "Format" found exactly once on the Home tab; not pressed |
| H F S | Font size box | Ribbon box | located | "Font Size:" found exactly once on the Home tab; not pressed |
| H F Y | Styles pane | Ribbon button | located | "Styles Pane" found exactly once on the Home tab; not pressed |
| H H | Shading menu | Ribbon drop-down | located | "Shading" found exactly once on the Home tab; not pressed |
| H I | Highlight color menu | Ribbon drop-down | located | "Text Highlight Color" found exactly once on the Home tab; not pressed |
| H K | Line spacing menu | Ribbon drop-down | located | "Line and Paragraph Spacing" found exactly once on the Home tab; not pressed |
| H L | Styles gallery | Ribbon drop-down | located | "Styles" found exactly once on the Home tab; not pressed |
| H M | Multilevel list menu | Ribbon drop-down | located | "Multilevel List" found exactly once on the Home tab; not pressed |
| H N | Numbering menu | Ribbon drop-down | located | "Numbering" found exactly once on the Home tab; not pressed |
| H P G | Paragraph dialog | None | not run | No such control on the Mac ribbon |
| H R | Replace | None | not run | No such control on the Mac ribbon |
| H S L | Select menu | None | not run | No such control on the Mac ribbon |
| H S O | Sort | Ribbon button | located | "Sort" found exactly once on the Home tab; not pressed |
| H T E | Text Effects menu | Ribbon drop-down | located | "Text Effects" found exactly once on the Home tab; not pressed |
| H U | Bullets menu | Ribbon drop-down | located | "Bullets" found exactly once on the Home tab; not pressed |
| H V | Paste menu | Ribbon drop-down | located | "Paste" found exactly once on the Home tab; not pressed |
| H X | Cut | Ribbon button | located | "Cut" found exactly once on the Home tab; not pressed |
| J I A | Add Pen menu | Ribbon drop-down | located | "Add" found exactly once on the Draw tab; not pressed |
| J I D | Draw mode on/off | Ribbon button | located | "Draw" found exactly once on the Draw tab; not pressed |
| J I E | Eraser menu | Ribbon drop-down | located | "Eraser" found exactly once on the Draw tab; not pressed |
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
| N B | Page Break | None | not run | No such control on the Mac ribbon |
| N C | Chart menu | Ribbon drop-down | located | "Chart" found exactly once on the Insert tab; not pressed |
| N D | Date & Time | Ribbon button | located | "Date & Time" found exactly once on the Insert tab; not pressed |
| N E | Equation menu | Ribbon drop-down | located | "Equation" found exactly once on the Insert tab; not pressed |
| N F | Online Pictures | None | not run | No such control on the Mac ribbon |
| N G | Signature Line | None | not run | No such control on the Mac ribbon |
| N H | Header menu | Ribbon drop-down | located | "Header" found exactly once on the Insert tab; not pressed |
| N I | Link | None | not run | No such control on the Mac ribbon |
| N J | Object menu | Ribbon drop-down | located | "Object" found exactly once on the Insert tab; not pressed |
| N K | Bookmark | None | not run | No such control on the Mac ribbon |
| N L | New Comment | Ribbon button | located | "Comment" found exactly once on the Insert tab; not pressed |
| N M | SmartArt menu | Ribbon drop-down | located | "SmartArt" found exactly once on the Insert tab; not pressed |
| N N P | Blank Page | None | not run | No such control on the Mac ribbon |
| N N S | Icons | Ribbon button | located | "Icons" found exactly once on the Insert tab; not pressed |
| N N U | Page Number menu | Ribbon drop-down | located | "Page Number" found exactly once on the Insert tab; not pressed |
| N N V | Online Video (Media menu) | Ribbon drop-down | located | "Media" found exactly once on the Insert tab; not pressed |
| N O | Footer menu | Ribbon drop-down | located | "Footer" found exactly once on the Insert tab; not pressed |
| N P | Pictures menu | Ribbon drop-down | located | "Pictures" found exactly once on the Insert tab; not pressed |
| N Q | Quick Parts | None | not run | No such control on the Mac ribbon |
| N R C | Drop Cap menu | Ribbon drop-down | located | "Drop Cap" found exactly once on the Insert tab; not pressed |
| N R F | Cross-reference | None | not run | No such control on the Mac ribbon |
| N S 3 | 3D Models menu | Ribbon drop-down | located | "3D Models" found exactly once on the Insert tab; not pressed |
| N S C | Screenshot menu | Ribbon drop-down | located | "Screenshot" found exactly once on the Insert tab; not pressed |
| N S H | Shapes gallery | Ribbon drop-down | located | "Shapes" found exactly once on the Insert tab; not pressed |
| N T | Table menu | Ribbon drop-down | located | "Table" found exactly once on the Insert tab; not pressed |
| N U | Symbol | Ribbon button | located | "Advanced Symbol" found exactly once on the Insert tab; not pressed |
| N V | Cover Page (Pages menu) | Ribbon drop-down | located | "Pages" found exactly once on the Insert tab; not pressed |
| N W | WordArt gallery | Ribbon drop-down | located | "WordArt" found exactly once on the Insert tab; not pressed |
| N X | Text Box menu | Ribbon drop-down | located | "Text Box" found exactly once on the Insert tab; not pressed |
| N Z L | Links menu | Ribbon drop-down | located | "Links" found exactly once on the Insert tab; not pressed |
| P A A | Align menu | Ribbon drop-down | located | "Align" found exactly once on the Layout tab; not pressed |
| P A E | Send backward menu | Ribbon drop-down | located | "Send Backward" found exactly once on the Layout tab; not pressed |
| P A F | Bring forward menu | Ribbon drop-down | located | "Bring Forward" found exactly once on the Layout tab; not pressed |
| P A G | Group menu | Ribbon drop-down | located | "Group" found exactly once on the Layout tab; not pressed |
| P A P | Selection pane on/off | Ribbon button | located | "Selection Pane" found exactly once on the Layout tab; not pressed |
| P A Y | Rotate menu | Ribbon drop-down | located | "Rotate" found exactly once on the Layout tab; not pressed |
| P B | Breaks menu | Ribbon drop-down | located | "Breaks" found exactly once on the Layout tab; not pressed |
| P H | Hyphenation menu | Ribbon drop-down | located | "Hyphenation" found exactly once on the Layout tab; not pressed |
| P I L | Indent left box | Ribbon box | located | "Left:" found exactly once on the Layout tab; not pressed |
| P I R | Indent right box | Ribbon box | located | "Right:" found exactly once on the Layout tab; not pressed |
| P J | Columns menu | Ribbon drop-down | located | "Columns" found exactly once on the Layout tab; not pressed |
| P L N | Line numbers menu | Ribbon drop-down | located | "Line Numbers" found exactly once on the Layout tab; not pressed |
| P M | Margins menu | Ribbon drop-down | located | "Margins" found exactly once on the Layout tab; not pressed |
| P O | Orientation menu | Ribbon drop-down | located | "Orientation" found exactly once on the Layout tab; not pressed |
| P P O | Position menu | Ribbon drop-down | located | "Position" found exactly once on the Layout tab; not pressed |
| P S A | Spacing after box | Ribbon box | located | "After:" found exactly once on the Layout tab; not pressed |
| P S B | Spacing before box | Ribbon box | located | "Before:" found exactly once on the Layout tab; not pressed |
| P S Z | Page size menu | Ribbon drop-down | located | "Size" found exactly once on the Layout tab; not pressed |
| P T W | Wrap text menu | Ribbon drop-down | located | "Wrap Text" found exactly once on the Layout tab; not pressed |
| R A 1 | Check Accessibility | Ribbon button | located | "Check Accessibility" found exactly once on the Review tab; not pressed |
| R A 2 | Accept menu | Ribbon drop-down | located | "Accept" found exactly once on the Review tab; not pressed |
| R C | New Comment | Ribbon button | located | "New Comment" found exactly once on the Review tab; not pressed |
| R D | Delete comment menu | Ribbon drop-down | located | "Delete" found exactly once on the Review tab; not pressed |
| R E | Thesaurus | Ribbon button | located | "Thesaurus" found exactly once on the Review tab; not pressed |
| R F | Previous change | Ribbon button | located | "Previous Change" found exactly once on the Review tab; not pressed |
| R G | Track Changes menu | Ribbon drop-down | located | "Tracking" found exactly once on the Review tab; not pressed |
| R H 1 | Next change | Ribbon button | located | "Next Change" found exactly once on the Review tab; not pressed |
| R J | Reject menu | Ribbon drop-down | located | "Reject" found exactly once on the Review tab; not pressed |
| R L | Translate menu | Ribbon drop-down | located | "Translate" found exactly once on the Review tab; not pressed |
| R M | Compare menu | Ribbon drop-down | located | "Compare" found exactly once on the Review tab; not pressed |
| R N | Next comment | Ribbon button | located | "Next" found exactly once on the Review tab; not pressed |
| R O N | Linked Notes | None | not run | No such control on the Mac ribbon |
| R P 1 | Show Comments menu | Ribbon drop-down | located | "Show Comments" found exactly once on the Review tab; not pressed |
| R P B | Block Authors | None | not run | No such control on the Mac ribbon |
| R P E | Protect menu (Restrict Editing) | Ribbon drop-down | located | "Protect" found exactly once on the Review tab; not pressed |
| R R A | Read Aloud | Ribbon button | located | "Read Aloud" found exactly once on the Review tab; not pressed |
| R S | Spelling & Grammar menu | Ribbon drop-down | located | "Spelling and Grammar" found exactly once on the Review tab; not pressed |
| R T D | Display for Review | None | not run | No such control on the Mac ribbon |
| R T M | Show Markup | None | not run | No such control on the Mac ribbon |
| R T P | Reviewing Pane on/off | Ribbon button | located | "Reviewing" found exactly once on the Review tab; not pressed |
| R U | Language | Ribbon button | located | "Language" found exactly once on the Review tab; not pressed |
| R V | Previous comment | Ribbon button | located | "Previous" found exactly once on the Review tab; not pressed |
| R W | Word Count | Ribbon button | located | "Word Count" found exactly once on the Review tab; not pressed |
| S A | Add text menu | Ribbon drop-down | located | "Add Text" found exactly once on the References tab; not pressed |
| S B | Bibliography menu | Ribbon drop-down | located | "Bibliography" found exactly once on the References tab; not pressed |
| S C | Insert citation | Ribbon button | located | "Insert Citation" found exactly once on the References tab; not pressed |
| S D | Update index | Ribbon button | located | "Update Index" found exactly once on the References tab; not pressed |
| S E | Insert endnote | Ribbon button | located | "Insert Endnote" found exactly once on the References tab; not pressed |
| S F | Insert footnote | Ribbon button | located | "Insert Footnote" found exactly once on the References tab; not pressed |
| S G | Insert table of figures | Ribbon button | located | "Insert Table of Figures" found exactly once on the References tab; not pressed |
| S H | Show notes | Ribbon button | located | "Show Notes" found exactly once on the References tab; not pressed |
| S I | Mark citation | Ribbon button | located | "Mark Citation" found exactly once on the References tab; not pressed |
| S L | Citation style menu | Ribbon drop-down | located | "Style:" found exactly once on the References tab; not pressed |
| S M | Manage sources (Citations pane) | Ribbon button | located | "Citations" found exactly once on the References tab; not pressed |
| S N | Mark index entry | Ribbon button | located | "Mark Entry" found exactly once on the References tab; not pressed |
| S O | Next footnote menu | Ribbon drop-down | located | "Next Footnote" found exactly once on the References tab; not pressed |
| S P | Insert caption | Ribbon button | located | "Insert Caption" found exactly once on the References tab; not pressed |
| S R F | Cross-reference | Ribbon button | located | "Cross-reference" found exactly once on the References tab; not pressed |
| S S | Insert table of authorities | Ribbon button | located | "Insert Table of Authorities" found exactly once on the References tab; not pressed |
| S T | Table of contents menu | Ribbon drop-down | located | "Table of Contents" found exactly once on the References tab; not pressed |
| S U | Update table of contents | Ribbon button | located | "Update Table@Update Table" found exactly once on the References tab; not pressed |
| S V | Update table of figures | Ribbon button | located | "Update Table@Update Table of Figures" found exactly once on the References tab; not pressed |
| S X | Insert index | Ribbon button | located | "Insert Index" found exactly once on the References tab; not pressed |
| W 1 | One Page | Ribbon button | located | "One Page" found exactly once on the View tab; not pressed |
| W 2 | Multiple Pages | Ribbon button | located | "Multiple Pages" found exactly once on the View tab; not pressed |
| W A | Arrange All | Ribbon button | located | "Arrange All" found exactly once on the View tab; not pressed |
| W B | View Side by Side | None | not run | No such control on the Mac ribbon |
| W E | Draft view | Ribbon button | located | "Draft" found exactly once on the View tab; not pressed |
| W F | Read Mode | None | not run | No such control on the Mac ribbon |
| W G | Gridlines on/off | Ribbon button | located | "Gridlines" found exactly once on the View tab; not pressed |
| W I | Page Width | Ribbon button | located | "Page Width" found exactly once on the View tab; not pressed |
| W J | Zoom to 100% | Ribbon button | located | "Zoom to 100%" found exactly once on the View tab; not pressed |
| W K | Navigation Pane on/off | Ribbon button | located | "Navigation Pane" found exactly once on the View tab; not pressed |
| W L | Web Layout | Ribbon button | located | "Web Layout" found exactly once on the View tab; not pressed |
| W M | Macros menu | Ribbon drop-down | located | "Macros" found exactly once on the View tab; not pressed |
| W N | New Window | Ribbon button | located | "New Window" found exactly once on the View tab; not pressed |
| W P | Print Layout | Ribbon button | located | "Print Layout" found exactly once on the View tab; not pressed |
| W Q | Zoom | Ribbon button | located | "Zoom" found exactly once on the View tab; not pressed |
| W R | Ruler on/off | Ribbon button | located | "Ruler" found exactly once on the View tab; not pressed |
| W S | Split window | Ribbon button | located | "Split" found exactly once on the View tab; not pressed |
| W T | Reset Window Position | None | not run | No such control on the Mac ribbon |
| W U | Outline view | Ribbon button | located | "Outline" found exactly once on the View tab; not pressed |
| W W | Switch Windows menu | Ribbon drop-down | located | "Switch Windows" found exactly once on the View tab; not pressed |
| W Y S | Synchronous Scrolling | None | not run | No such control on the Mac ribbon |

## Locators

Every menu path and ribbon control named in `sequences.json`, looked up in Excel without pressing anything. An action is only ever sent to something that matches exactly once; with no match or several, nothing is pressed. (Options inside dialogs and items inside drop-downs are held to the same rule when the action runs.)

Locators: 154 of 158 menu paths and ribbon controls match exactly one thing in Excel.

| Keys | Looks for | Problem |
|------|-----------|---------|
| P I L | Left: (Layout tab) | 0 matches |
| P I R | Right: (Layout tab) | 0 matches |
| P S A | After: (Layout tab) | 0 matches |
| P S B | Before: (Layout tab) | 0 matches |

## KeyTip positions

Where the letter badges go on Excel's ribbon, read from the real ribbon through Accessibility with the scratch workbook in front. Frames are x,y of the top-left corner and width x height, in screen points. "Not found" keys are listed in the floating panel instead. Keys that have no ribbon home at all (drop-down items such as Alt H O I, and the Excel 2003 menu keys) are always in the panel and are not listed here.

| Keys so far | Badge goes on | Result |
|-------------|---------------|--------|
| G | the Design tab | found at 705,90 68x26 |
| G D | Set as Default (Design tab) | found at 1303,160 105x26 |
| G P B | Page Borders (Design tab) | found at 1571,125 45x66 |
| G P C | Page Color (Design tab) | found at 1521,125 50x66 |
| G P S | Paragraph Spacing (Design tab) | found at 1303,128 138x26 |
| G P W | Watermark (Design tab) | found at 1460,125 61x66 |
| G S | show more items (Design tab) | found at 1184,129 18x58 |
| G T C | Colors (Design tab) | found at 1203,125 50x66 |
| G T F | Fonts (Design tab) | found at 1253,125 50x66 |
| G T H | Themes (Design tab) | found at 541,125 50x66 |
| H | the Home tab | found at 531,90 62x26 |
| H 1 | Bold (Home tab) | found at 636,160 26x26 |
| H 2 | Italic (Home tab) | found at 662,160 26x26 |
| H 3 | Underline (Home tab) | found at 688,160 38x26 |
| H 4 | Strikethrough (Home tab) | found at 726,160 26x26 |
| H 5 | Subscript (Home tab) | found at 752,160 26x26 |
| H 6 | Superscript (Home tab) | found at 778,160 26x26 |
| H 7 | Change Case (Home tab) | found at 860,128 38x26 |
| H 8 | Show formatting marks (Home tab) | found at 1195,128 26x26 |
| H A C | Center (Home tab) | found at 984,160 26x26 |
| H A I | Increase Indent (Home tab) | found at 1113,128 26x26 |
| H A J | Justify (Home tab) | found at 1036,160 26x26 |
| H A L | Align Left (Home tab) | found at 958,160 26x26 |
| H A O | Decrease Indent (Home tab) | found at 1087,128 26x26 |
| H A R | Align Right (Home tab) | found at 1010,160 26x26 |
| H B | Borders (Home tab) | found at 1168,160 38x26 |
| H C | Copy (Home tab) | found at 593,146 24x22 |
| H D | Dictate (Home tab) | found at 1347,125 42x66 |
| H E | Clear Formatting (Home tab) | found at 913,128 26x26 |
| H F C | Font Color (Home tab) | found at 895,160 38x26 |
| H F F | Font: (Home tab) | found at 636,128 101x26 |
| H F G | Grow Font (Home tab) | found at 793,128 26x26 |
| H F K | Shrink Font (Home tab) | found at 819,128 26x26 |
| H F P | Format (Home tab) | found at 593,168 24x22 |
| H F S | Font Size: (Home tab) | found at 737,128 56x26 |
| H F Y | Styles Pane (Home tab) | found at 1290,125 38x66 |
| H H | Shading (Home tab) | found at 1130,160 38x26 |
| H I | Text Highlight Color (Home tab) | found at 857,160 38x26 |
| H K | Line and Paragraph Spacing (Home tab) | found at 1077,160 38x26 |
| H L | Styles (Home tab) | found at 1240,125 50x66 |
| H M | Multilevel List (Home tab) | found at 1034,128 38x26 |
| H N | Numbering (Home tab) | found at 996,128 38x26 |
| H S O | Sort (Home tab) | found at 1154,128 26x26 |
| H T E | Text Effects (Home tab) | found at 819,160 38x26 |
| H U | Bullets (Home tab) | found at 958,128 38x26 |
| H V | Paste (Home tab) | found at 543,125 50x66 |
| H X | Cut (Home tab) | found at 593,124 24x22 |
| J I | the Draw tab | found at 650,90 57x26 |
| J I A | Add (Draw tab) | found at 894,125 50x66 |
| J I D | Draw (Draw tab) | found at 539,125 38x66 |
| J I E | Eraser (Draw tab) | found at 577,125 50x66 |
| J I T | Draw with
Trackpad (Draw tab) | found at 963,125 62x67 |
| M | the Mailings tab | found at 930,90 77x26 |
| M B | Update Labels (Mailings tab) | found at 1035,125 43x66 |
| M D | Edit Recipient List (Mailings tab) | found at 767,125 74x66 |
| M E | Envelopes (Mailings tab) | found at 539,125 57x66 |
| M F | Finish & Merge (Mailings tab) | found at 1559,125 50x66 |
| M I | Insert Merge Field (Mailings tab) | found at 919,125 65x66 |
| M L | Labels (Mailings tab) | found at 596,125 39x66 |
| M N | Find Recipient (Mailings tab) | found at 1142,160 106x26 |
| M P | Preview Results (Mailings tab) | found at 1097,125 45x66 |
| M R | Select Recipients (Mailings tab) | found at 709,125 58x66 |
| M S | Start Mail Merge (Mailings tab) | found at 654,125 54x66 |
| M U | Rules (Mailings tab) | found at 985,125 50x66 |
| N | the Insert tab | found at 591,90 61x26 |
| N C | Chart (Insert tab) | found at 869,146 70x22 |
| N D | Date & Time (Insert tab) | found at 1518,146 24x22 |
| N E | Equation (Insert tab) | found at 1573,125 50x66 |
| N H | Header (Insert tab) | found at 1199,125 50x66 |
| N J | Object (Insert tab) | found at 1518,168 36x22 |
| N L | Comment (Insert tab) | found at 1125,125 55x66 |
| N M | SmartArt (Insert tab) | found at 869,124 87x22 |
| N N S | Icons (Insert tab) | found at 781,125 38x66 |
| N N U | Page Number (Insert tab) | found at 1299,125 50x66 |
| N N V | Media (Insert tab) | found at 987,125 50x66 |
| N O | Footer (Insert tab) | found at 1249,125 50x66 |
| N P | Pictures (Insert tab) | found at 681,125 50x66 |
| N R C | Drop Cap (Insert tab) | found at 1468,125 50x66 |
| N S 3 | 3D Models (Insert tab) | found at 819,125 50x66 |
| N S C | Screenshot (Insert tab) | found at 869,168 99x22 |
| N S H | Shapes (Insert tab) | found at 731,125 50x66 |
| N T | Table (Insert tab) | found at 612,125 50x66 |
| N U | Advanced Symbol (Insert tab) | found at 1624,125 56x66 |
| N V | Pages (Insert tab) | found at 543,125 50x66 |
| N W | WordArt (Insert tab) | found at 1418,125 50x66 |
| N X | Text Box (Insert tab) | found at 1368,125 50x66 |
| N Z L | Links (Insert tab) | found at 1056,125 50x66 |
| P | the Layout tab | found at 771,90 67x26 |
| P A A | Align (Layout tab) | found at 1508,125 50x66 |
| P A E | Send Backward (Layout tab) | found at 1399,125 55x66 |
| P A F | Bring Forward (Layout tab) | found at 1349,125 50x66 |
| P A G | Group (Layout tab) | found at 1558,125 50x66 |
| P A P | Selection Pane (Layout tab) | found at 1455,125 53x66 |
| P A Y | Rotate (Layout tab) | found at 1608,125 50x66 |
| P B | Breaks (Layout tab) | found at 751,125 50x66 |
| P H | Hyphenation (Layout tab) | found at 801,160 107x26 |
| P I L | Left: (Layout tab) | found at 1000,147 78x20 |
| P I R | Right: (Layout tab) | found at 1000,169 78x20 |
| P J | Columns (Layout tab) | found at 701,125 50x66 |
| P L N | Line Numbers (Layout tab) | found at 801,128 113x26 |
| P M | Margins (Layout tab) | found at 539,125 50x66 |
| P O | Orientation (Layout tab) | found at 589,125 62x66 |
| P P O | Position (Layout tab) | found at 1249,125 50x66 |
| P S A | After: (Layout tab) | found at 1152,169 78x20 |
| P S B | Before: (Layout tab) | found at 1152,147 78x20 |
| P S Z | Size (Layout tab) | found at 651,125 50x66 |
| P T W | Wrap Text (Layout tab) | found at 1299,125 50x66 |
| R | the Review tab | found at 1005,90 69x26 |
| R A 1 | Check Accessibility (Review tab) | found at 689,125 69x66 |
| R A 2 | Accept (Review tab) | found at 1326,125 50x66 |
| R C | New Comment (Review tab) | found at 904,125 55x66 |
| R D | Delete (Review tab) | found at 959,124 75x22 |
| R E | Thesaurus (Review tab) | found at 577,146 24x22 |
| R F | Previous Change (Review tab) | found at 1426,128 26x26 |
| R G | Tracking (Review tab) | found at 1181,125 50x66 |
| R H 1 | Next Change (Review tab) | found at 1426,160 26x26 |
| R J | Reject (Review tab) | found at 1376,125 50x66 |
| R L | Translate (Review tab) | found at 777,125 52x66 |
| R M | Compare (Review tab) | found at 1471,125 52x66 |
| R N | Next (Review tab) | found at 1036,128 57x26 |
| R P 1 | Show Comments (Review tab) | found at 1036,160 126x26 |
| R P E | Protect (Review tab) | found at 1542,125 50x66 |
| R R A | Read Aloud (Review tab) | found at 632,125 38x66 |
| R S | Spelling and Grammar (Review tab) | found at 577,124 36x22 |
| R T P | Reviewing (Review tab) | found at 1250,125 57x66 |
| R U | Language (Review tab) | found at 830,125 55x66 |
| R V | Previous (Review tab) | found at 959,168 76x22 |
| R W | Word Count (Review tab) | found at 577,168 24x22 |
| S | the References tab | found at 836,90 96x26 |
| S A | Add Text (References tab) | found at 594,128 87x26 |
| S B | Bibliography (References tab) | found at 1042,160 106x26 |
| S C | Insert Citation (References tab) | found at 946,125 45x66 |
| S D | Update Index (References tab) | found at 1469,160 26x26 |
| S E | Insert Endnote (References tab) | found at 765,125 48x66 |
| S F | Insert Footnote (References tab) | found at 714,125 51x66 |
| S G | Insert Table of Figures (References tab) | found at 1231,125 65x66 |
| S H | Show Notes (References tab) | found at 813,160 94x26 |
| S I | Mark Citation (References tab) | found at 1514,125 45x66 |
| S L | Style: (References tab) | found at 1064,128 102x26 |
| S M | Citations (References tab) | found at 991,125 51x66 |
| S N | Mark Entry (References tab) | found at 1431,125 38x66 |
| S O | Next Footnote (References tab) | found at 813,128 113x26 |
| S P | Insert Caption (References tab) | found at 1185,125 45x66 |
| S R F | Cross-reference (References tab) | found at 1296,160 116x26 |
| S S | Insert Table of Authorities (References tab) | found at 1560,128 26x26 |
| S T | Table of Contents (References tab) | found at 542,125 52x66 |
| S U | Update Table@Update Table (References tab) | found at 594,160 101x26 |
| S V | Update Table@Update Table of Figures (References tab) | found at 1296,128 101x26 |
| S X | Insert Index (References tab) | found at 1469,128 26x26 |
| W | the View tab | found at 1072,90 55x26 |
| W 1 | One Page (View tab) | found at 1095,124 82x22 |
| W 2 | Multiple Pages (View tab) | found at 1095,146 107x22 |
| W A | Arrange All (View tab) | found at 1268,125 46x66 |
| W E | Draft (View tab) | found at 618,160 59x26 |
| W G | Gridlines (View tab) | found at 881,146 75x22 |
| W I | Page Width (View tab) | found at 1095,168 91x22 |
| W J | Zoom to 100% (View tab) | found at 1048,125 47x66 |
| W K | Navigation Pane (View tab) | found at 881,168 110x22 |
| W L | Web Layout (View tab) | found at 578,125 40x66 |
| W M | Macros (View tab) | found at 1442,125 50x66 |
| W N | New Window (View tab) | found at 1221,125 46x66 |
| W P | Print Layout (View tab) | found at 538,125 40x66 |
| W Q | Zoom (View tab) | found at 1010,125 38x66 |
| W R | Ruler (View tab) | found at 881,124 58x22 |
| W S | Split (View tab) | found at 1314,125 38x66 |
| W U | Outline (View tab) | found at 618,128 70x26 |
| W W | Switch Windows (View tab) | found at 1371,125 51x66 |

KeyTips: 167 of 167 badge positions found on the ribbon; the other 0 fall back to the floating panel.

Each tab was shown and read the way the live hints do it, within their 0.7 s allowance. Measured: Design 0.42 s, Home 0.14 s, Draw 0.09 s, Mailings 0.10 s, Insert 0.13 s, Layout 0.10 s, Review 0.14 s, References 0.12 s, View 0.07 s.
