# Self-test results

Last written by `Altitude --self-test --app powerpoint` on Nov 21, 2026 at 8:25 PM, PowerPoint 16.115.1. A run of only some sequences replaces just their rows; the workbook lists below are from the last run.
Every action was run through the same code the keyboard uses, on a scratch workbook the test created itself. This page is written from `Resources/selftest-results.json`, the file the app itself consults: a sequence is only switched on if that file holds a pass for the entry exactly as it is written in `sequences.json`.

- Open workbooks before: missing value
- Scratch workbook created by the test: Presentation1
- Open workbooks after: missing value
- The scratch workbook was closed without saving and the list of open workbooks is unchanged.
- Hint panel and KeyTip overlay: OK: panel shown=true, overlay shown=true with 37 badges, Excel still the front app=true, same Excel window focused=true, Excel's focused element before/after=AXLayoutArea/AXLayoutArea, a hint window became key or the app became active=false, flash hid itself=true
- Totals: 113 located, 32 not run, 1 pass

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
| A P | Preview menu | Ribbon drop-down | located | "Preview" found exactly once on the Animations tab; not pressed |
| A S | Animation gallery | None | not run | No such control on the Mac ribbon (the Mac tab has two unnamed 'show more items' buttons that cannot be told apart) |
| A T | Animation start menu | Ribbon drop-down | located | "Start:" found exactly once on the Animations tab; not pressed |
| G B B | Format Background | None | not run | No such control on the Mac ribbon |
| G D | Designer (Mac: Design Suggestions) | Ribbon button | located | "Design Suggestions" found exactly once on the Design tab; not pressed |
| G H | Themes gallery | Ribbon drop-down | located | "show more items" found exactly once on the Design tab; not pressed |
| G S | Slide Size menu | Ribbon drop-down | located | "Slide Size" found exactly once on the Design tab; not pressed |
| G V | Variants menu | Ribbon drop-down | located | "Variants" found exactly once on the Design tab; not pressed |
| H 1 | Bold on/off | Ribbon button | pass | read back "true" (before: "false"); "Undo Bold" put the sheet back |
| H 2 | Italic on/off | Ribbon button | located | "Italic" found exactly once on the Home tab; not pressed |
| H 3 | Underline on/off | Ribbon button | located | "Underline" found exactly once on the Home tab; not pressed |
| H 4 | Strikethrough on/off | Ribbon button | located | "Strikethrough" found exactly once on the Home tab; not pressed |
| H 5 | Text shadow | None | not run | No such control on the Mac ribbon |
| H 6 | Character spacing menu | Ribbon drop-down | located | "Character Spacing" found exactly once on the Home tab; not pressed |
| H 7 | Change case menu | Ribbon drop-down | located | "Change Case" found exactly once on the Home tab; not pressed |
| H A C | Center | Ribbon button | located | "Center" found exactly once on the Home tab; not pressed |
| H A D | Text direction menu | Ribbon drop-down | located | "Text Direction" found exactly once on the Home tab; not pressed |
| H A I | Increase list level | Ribbon button | located | "Demote" found exactly once on the Home tab; not pressed |
| H A J | Justify | Ribbon button | located | "Justify" found exactly once on the Home tab; not pressed |
| H A L | Align left | Ribbon button | located | "Align Left" found exactly once on the Home tab; not pressed |
| H A M | Columns menu | Ribbon drop-down | located | "Columns" found exactly once on the Home tab; not pressed |
| H A O | Decrease list level | Ribbon button | located | "Promote" found exactly once on the Home tab; not pressed |
| H A R | Align right | Ribbon button | located | "Align Right" found exactly once on the Home tab; not pressed |
| H A T | Align text menu | Ribbon drop-down | located | "Align Text" found exactly once on the Home tab; not pressed |
| H C | Copy menu | Ribbon drop-down | located | "Copy" found exactly once on the Home tab; not pressed |
| H E | Clear formatting | Ribbon button | located | "Clear Formatting" found exactly once on the Home tab; not pressed |
| H F C | Font color menu | Ribbon drop-down | located | "Font Color" found exactly once on the Home tab; not pressed |
| H F D | Find | None | not run | No such control on the Mac ribbon |
| H F F | Font name box | Ribbon box | located | "Font:" found exactly once on the Home tab; not pressed |
| H F G | Increase font size | Ribbon button | located | "Increase Font Size" found exactly once on the Home tab; not pressed |
| H F K | Decrease font size | Ribbon button | located | "Decrease Font Size" found exactly once on the Home tab; not pressed |
| H F N | Font dialog | None | not run | No such control on the Mac ribbon |
| H F O | Clipboard pane | None | not run | No such control on the Mac ribbon |
| H F P | Format Painter | Ribbon button | located | "Format" found exactly once on the Home tab; not pressed |
| H F S | Font size box | Ribbon box | located | "Font Size:" found exactly once on the Home tab; not pressed |
| H G | Arrange menu | Ribbon drop-down | located | "Arrange" found exactly once on the Home tab; not pressed |
| H I | New Slide menu | Ribbon drop-down | located | "New Slide" found exactly once on the Home tab; not pressed |
| H K | Line spacing menu | Ribbon drop-down | located | "Line Spacing" found exactly once on the Home tab; not pressed |
| H L | Layout menu | Ribbon drop-down | located | "Layout" found exactly once on the Home tab; not pressed |
| H M | Convert to SmartArt menu | Ribbon drop-down | located | "Convert to SmartArt" found exactly once on the Home tab; not pressed |
| H N | Numbering menu | Ribbon drop-down | located | "Numbering" found exactly once on the Home tab; not pressed |
| H R | Reset slide | Ribbon button | located | "Reset" found exactly once on the Home tab; not pressed |
| H S E | Shape effects | None | not run | No such control on the Mac ribbon |
| H S F | Shape fill menu | Ribbon drop-down | located | "Shape Fill" found exactly once on the Home tab; not pressed |
| H S H | Shapes menu | Ribbon drop-down | located | "Shapes" found exactly once on the Home tab; not pressed |
| H S L | Select menu | None | not run | No such control on the Mac ribbon |
| H S O | Shape outline menu | Ribbon drop-down | located | "Shape Outline" found exactly once on the Home tab; not pressed |
| H T | Section menu | Ribbon drop-down | located | "Section" found exactly once on the Home tab; not pressed |
| H U | Bullets menu | Ribbon drop-down | located | "Bullets" found exactly once on the Home tab; not pressed |
| H V | Paste menu | Ribbon drop-down | located | "Paste" found exactly once on the Home tab; not pressed |
| H X | Cut | Ribbon button | located | "Cut" found exactly once on the Home tab; not pressed |
| J I A | Add pen menu | Ribbon drop-down | located | "Add" found exactly once on the Draw tab; not pressed |
| J I D | Draw (drawing mode) | None | not run | No such control on the Mac ribbon |
| J I E | Eraser menu | Ribbon drop-down | located | "Eraser" found exactly once on the Draw tab; not pressed |
| J I L | Lasso Select | Ribbon button | located | "Lasso Select" found exactly once on the Draw tab; not pressed |
| J I R | Ruler | None | not run | No such control on the Mac ribbon |
| J I T | Draw with Touch (Mac: Trackpad) | Ribbon button | located | "Draw with Trackpad" found exactly once on the Draw tab; not pressed |
| K E | Transition duration box | Ribbon box | located | "Duration:" found exactly once on the Transitions tab; not pressed |
| K F | Advance after time on/off | Ribbon button | located | "After:" found exactly once on the Transitions tab; not pressed |
| K I | Advance after time box | Ribbon box | located | "Automatically" found exactly once on the Transitions tab; not pressed |
| K L | Apply to all slides | Ribbon button | located | "Apply To All" found exactly once on the Transitions tab; not pressed |
| K M | Advance on mouse click | Ribbon button | located | "On Mouse Click" found exactly once on the Transitions tab; not pressed |
| K O | Effect Options menu | Ribbon drop-down | located | "Effect Options" found exactly once on the Transitions tab; not pressed |
| K P | Preview transition | Ribbon button | located | "Preview" found exactly once on the Transitions tab; not pressed |
| K T | Transition gallery | Ribbon drop-down | located | "show more items" found exactly once on the Transitions tab; not pressed |
| K U | Transition sound menu | Ribbon drop-down | located | "Sound:" found exactly once on the Transitions tab; not pressed |
| N A | Photo Album | None | not run | No such control on the Mac ribbon |
| N C | Chart menu | Ribbon drop-down | located | "Chart" found exactly once on the Insert tab; not pressed |
| N D | Date & Time | Ribbon button | located | "Date & Time" found exactly once on the Insert tab; not pressed |
| N E | Equation menu | Ribbon drop-down | located | "Equation" found exactly once on the Insert tab; not pressed |
| N H | Header & Footer | Ribbon button | located | "Header & Footer" found exactly once on the Insert tab; not pressed |
| N I | Link (hyperlink) | Ribbon button | located | "Link" found exactly once on the Insert tab; not pressed |
| N J | Object | Ribbon button | located | "Object" found exactly once on the Insert tab; not pressed |
| N K | Action settings | Ribbon button | located | "Action" found exactly once on the Insert tab; not pressed |
| N L | New comment | Ribbon button | located | "Comment" found exactly once on the Insert tab; not pressed |
| N M | SmartArt menu | Ribbon drop-down | located | "SmartArt" found exactly once on the Insert tab; not pressed |
| N O | Audio menu | Ribbon drop-down | located | "Audio" found exactly once on the Insert tab; not pressed |
| N P | Pictures menu | Ribbon drop-down | located | "Pictures" found exactly once on the Insert tab; not pressed |
| N R | Screen Recording | None | not run | No such control on the Mac ribbon |
| N S 3 | 3D Models menu | Ribbon drop-down | located | "3D Models" found exactly once on the Insert tab; not pressed |
| N S C | Screenshot menu | Ribbon drop-down | located | "Screenshot" found exactly once on the Insert tab; not pressed |
| N S H | Shapes gallery | Ribbon drop-down | located | "Shapes" found exactly once on the Insert tab; not pressed |
| N S N | Slide Number | Ribbon button | located | "Slide Number" found exactly once on the Insert tab; not pressed |
| N T | Table menu | Ribbon drop-down | located | "Table" found exactly once on the Insert tab; not pressed |
| N U | Symbol | Ribbon button | located | "Symbol" found exactly once on the Insert tab; not pressed |
| N V | Video menu | Ribbon drop-down | located | "Video" found exactly once on the Insert tab; not pressed |
| N W | WordArt gallery | Ribbon drop-down | located | "WordArt" found exactly once on the Insert tab; not pressed |
| N X | Text Box | Ribbon button | located | "Text Box" found exactly once on the Insert tab; not pressed |
| R A 1 | Check Accessibility menu | Ribbon drop-down | located | "Check Accessibility" found exactly once on the Review tab; not pressed |
| R A 2 | Accept change | None | not run | No such control on the Mac ribbon |
| R C | New comment | Ribbon button | located | "New Comment" found exactly once on the Review tab; not pressed |
| R D | Delete comments menu | Ribbon drop-down | located | "Delete" found exactly once on the Review tab; not pressed |
| R E | Thesaurus | Ribbon button | located | "Thesaurus" found exactly once on the Review tab; not pressed |
| R F | Previous change | None | not run | No such control on the Mac ribbon |
| R G | Compare | None | not run | No such control on the Mac ribbon |
| R H | Next change | None | not run | No such control on the Mac ribbon |
| R I | Reviewing pane | None | not run | No such control on the Mac ribbon |
| R J | Reject change | None | not run | No such control on the Mac ribbon |
| R L | Translate | Ribbon button | located | "Translate" found exactly once on the Review tab; not pressed |
| R N | Next comment | Ribbon button | located | "Next" found exactly once on the Review tab; not pressed |
| R P | Show Comments menu | Ribbon drop-down | located | "Show Comments" found exactly once on the Review tab; not pressed |
| R R | Smart Lookup | None | not run | No such control on the Mac ribbon |
| R S | Spelling | Ribbon button | located | "Spelling" found exactly once on the Review tab; not pressed |
| R U | Language | Ribbon button | located | "Language" found exactly once on the Review tab; not pressed |
| R V | Previous comment | Ribbon button | located | "Previous" found exactly once on the Review tab; not pressed |
| R W | End review | None | not run | No such control on the Mac ribbon |
| S B | Play from start | Ribbon button | located | "Play from Start" found exactly once on the Slide Show tab; not pressed |
| S C | Play from current slide | Ribbon button | located | "Play from Current Slide" found exactly once on the Slide Show tab; not pressed |
| S H | Hide slide on/off | Ribbon button | located | "Hide Slide" found exactly once on the Slide Show tab; not pressed |
| S N | Record menu | Ribbon drop-down | located | "Record" found exactly once on the Slide Show tab; not pressed |
| S P | Play narrations on/off | Ribbon button | located | "Play Narrations" found exactly once on the Slide Show tab; not pressed |
| S S | Set up slide show | Ribbon button | located | "Set Up Slide Show" found exactly once on the Slide Show tab; not pressed |
| S T | Rehearse timings | Ribbon button | located | "Rehearse Timings" found exactly once on the Slide Show tab; not pressed |
| S U | Use timings on/off | Ribbon button | located | "Use Timings" found exactly once on the Slide Show tab; not pressed |
| S W | Custom show menu | Ribbon drop-down | located | "Custom Show" found exactly once on the Slide Show tab; not pressed |
| W A | Arrange all | None | not run | No such control on the Mac ribbon |
| W B | Black and white view | None | not run | No such control on the Mac ribbon |
| W C | Color view | None | not run | No such control on the Mac ribbon |
| W D | Reading view | Ribbon button | located | "Reading View" found exactly once on the View tab; not pressed |
| W E | Cascade windows | None | not run | No such control on the Mac ribbon |
| W F | Fit to window | Ribbon button | located | "Fit to Window" found exactly once on the View tab; not pressed |
| W G | Gridlines on/off | Ribbon button | located | "Gridlines" found exactly once on the View tab; not pressed |
| W H | Handout Master view | Ribbon button | located | "Handout Master" found exactly once on the View tab; not pressed |
| W I | Slide Sorter view | Ribbon button | located | "Slide Sorter" found exactly once on the View tab; not pressed |
| W K | Notes Master view | Ribbon button | located | "Notes Master" found exactly once on the View tab; not pressed |
| W L | Normal view | Ribbon button | located | "Normal" found exactly once on the View tab; not pressed |
| W M | Slide Master view | Ribbon button | located | "Slide Master" found exactly once on the View tab; not pressed |
| W N | New window | None | not run | No such control on the Mac ribbon |
| W O | Grayscale view | None | not run | No such control on the Mac ribbon |
| W P M | Macros | Ribbon button | located | "Macros" found exactly once on the View tab; not pressed |
| W P N | Notes pane on/off | Ribbon button | located | "Notes" found exactly once on the View tab; not pressed |
| W P O | Outline view | Ribbon button | located | "Outline View" found exactly once on the View tab; not pressed |
| W Q | Zoom dialog | Ribbon button | located | "Zoom" found exactly once on the View tab; not pressed |
| W R | Ruler on/off | Ribbon button | located | "Ruler" found exactly once on the View tab; not pressed |
| W S | Guides on/off | Ribbon button | located | "Guides" found exactly once on the View tab; not pressed |
| W T | Notes Page view | Ribbon button | located | "Notes Page" found exactly once on the View tab; not pressed |
| W V | Move split | None | not run | No such control on the Mac ribbon |
| W W | Switch windows | None | not run | No such control on the Mac ribbon |
| W X | Grid and Guides dialog | None | not run | No such control on the Mac ribbon |

## Locators

Every menu path and ribbon control named in `sequences.json`, looked up in Excel without pressing anything. An action is only ever sent to something that matches exactly once; with no match or several, nothing is pressed. (Options inside dialogs and items inside drop-downs are held to the same rule when the action runs.)

Locators: 114 of 114 menu paths and ribbon controls match exactly one thing in Excel.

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
| A T | Start: (Animations tab) | found at 1342,111 102x26 |
| G | the Design tab | found at 281,73 68x26 |
| G D | Design Suggestions (Design tab) | found at 1555,108 68x66 |
| G H | show more items (Design tab) | found at 1163,112 18x58 |
| G S | Slide Size (Design tab) | found at 1486,108 50x66 |
| G V | Variants (Design tab) | found at 1201,108 50x66 |
| H | the Home tab | found at 107,73 62x26 |
| H 1 | Bold (Home tab) | found at 406,143 26x26 |
| H 2 | Italic (Home tab) | found at 432,143 26x26 |
| H 3 | Underline (Home tab) | found at 458,143 26x26 |
| H 4 | Strikethrough (Home tab) | found at 484,143 26x26 |
| H 6 | Character Spacing (Home tab) | found at 562,143 38x26 |
| H 7 | Change Case (Home tab) | found at 600,143 38x26 |
| H A C | Center (Home tab) | found at 774,143 26x26 |
| H A D | Text Direction (Home tab) | found at 867,143 38x26 |
| H A I | Demote (Home tab) | found at 865,111 26x26 |
| H A J | Justify (Home tab) | found at 826,143 26x26 |
| H A L | Align Left (Home tab) | found at 748,143 26x26 |
| H A M | Columns (Home tab) | found at 959,111 38x26 |
| H A O | Promote (Home tab) | found at 839,111 26x26 |
| H A R | Align Right (Home tab) | found at 800,143 26x26 |
| H A T | Align Text (Home tab) | found at 905,143 38x26 |
| H C | Copy (Home tab) | found at 169,129 68x22 |
| H E | Clear Formatting (Home tab) | found at 703,111 26x26 |
| H F C | Font Color (Home tab) | found at 691,143 38x26 |
| H F F | Font: (Home tab) | found at 406,111 174x26 |
| H F G | Increase Font Size (Home tab) | found at 636,111 26x26 |
| H F K | Decrease Font Size (Home tab) | found at 662,111 26x26 |
| H F P | Format (Home tab) | found at 169,151 69x22 |
| H F S | Font Size: (Home tab) | found at 580,111 56x26 |
| H G | Arrange (Home tab) | found at 1173,108 50x66 |
| H I | New Slide (Home tab) | found at 257,108 50x66 |
| H K | Line Spacing (Home tab) | found at 906,111 38x26 |
| H L | Layout (Home tab) | found at 307,107 76x22 |
| H M | Convert to SmartArt (Home tab) | found at 958,143 38x26 |
| H N | Numbering (Home tab) | found at 786,111 38x26 |
| H R | Reset (Home tab) | found at 307,129 61x22 |
| H S F | Shape Fill (Home tab) | found at 1273,111 91x26 |
| H S H | Shapes (Home tab) | found at 1066,108 50x66 |
| H S O | Shape Outline (Home tab) | found at 1273,143 113x26 |
| H T | Section (Home tab) | found at 307,151 80x22 |
| H U | Bullets (Home tab) | found at 748,111 38x26 |
| H V | Paste (Home tab) | found at 119,108 50x66 |
| H X | Cut (Home tab) | found at 169,107 51x22 |
| J I | the Draw tab | found at 226,73 57x26 |
| J I A | Add (Draw tab) | found at 270,108 50x66 |
| J I E | Eraser (Draw tab) | found at 115,108 50x66 |
| J I L | Lasso Select (Draw tab) | found at 165,108 38x66 |
| J I T | Draw with
Trackpad (Draw tab) | found at 339,108 62x67 |
| K | the Transitions tab | found at 347,73 94x26 |
| K E | Duration: (Transitions tab) | found at 1378,112 78x24 |
| K F | After: (Transitions tab) | found at 1471,143 59x26 |
| K I | Automatically (Transitions tab) | found at 1531,144 78x24 |
| K L | Apply To All (Transitions tab) | found at 1624,108 38x66 |
| K M | On Mouse Click (Transitions tab) | found at 1471,111 108x26 |
| K O | Effect Options (Transitions tab) | found at 1213,108 50x66 |
| K P | Preview (Transitions tab) | found at 117,108 45x66 |
| K T | show more items (Transitions tab) | found at 1194,112 18x58 |
| K U | Sound: (Transitions tab) | found at 1354,143 102x26 |
| N | the Insert tab | found at 167,73 61x26 |
| N C | Chart (Insert tab) | found at 640,108 50x66 |
| N D | Date & Time (Insert tab) | found at 1070,108 40x66 |
| N E | Equation (Insert tab) | found at 1216,108 50x66 |
| N H | Header & Footer (Insert tab) | found at 967,108 53x66 |
| N I | Link (Insert tab) | found at 759,108 38x66 |
| N J | Object (Insert tab) | found at 1157,108 39x66 |
| N K | Action (Insert tab) | found at 797,108 38x66 |
| N L | Comment (Insert tab) | found at 855,108 55x66 |
| N M | SmartArt (Insert tab) | found at 589,108 51x66 |
| N O | Audio (Insert tab) | found at 1379,108 50x66 |
| N P | Pictures (Insert tab) | found at 258,108 50x66 |
| N S 3 | 3D Models (Insert tab) | found at 539,108 50x66 |
| N S C | Screenshot (Insert tab) | found at 308,108 63x66 |
| N S H | Shapes (Insert tab) | found at 451,108 50x66 |
| N S N | Slide Number (Insert tab) | found at 1111,108 46x66 |
| N T | Table (Insert tab) | found at 189,108 50x66 |
| N U | Symbol (Insert tab) | found at 1266,108 43x66 |
| N V | Video (Insert tab) | found at 1329,108 50x66 |
| N W | WordArt (Insert tab) | found at 1020,108 50x66 |
| N X | Text Box (Insert tab) | found at 929,108 38x66 |
| R | the Review tab | found at 691,73 69x26 |
| R A 1 | Check Accessibility (Review tab) | found at 240,108 69x66 |
| R C | New Comment (Review tab) | found at 572,108 55x66 |
| R D | Delete (Review tab) | found at 627,108 50x66 |
| R E | Thesaurus (Review tab) | found at 162,108 59x66 |
| R L | Translate (Review tab) | found at 329,108 52x66 |
| R N | Next (Review tab) | found at 727,108 38x66 |
| R P | Show Comments (Review tab) | found at 780,108 60x66 |
| R S | Spelling (Review tab) | found at 116,108 46x66 |
| R U | Language (Review tab) | found at 381,108 55x66 |
| R V | Previous (Review tab) | found at 677,108 49x66 |
| S | the Slide Show tab | found at 532,73 94x26 |
| S B | Play from Start (Slide Show tab) | found at 118,108 53x66 |
| S C | Play from Current Slide (Slide Show tab) | found at 171,108 72x66 |
| S H | Hide Slide (Slide Show tab) | found at 526,108 38x66 |
| S N | Record (Slide Show tab) | found at 632,108 50x66 |
| S P | Play Narrations (Slide Show tab) | found at 682,143 106x26 |
| S S | Set Up Slide Show (Slide Show tab) | found at 464,108 61x66 |
| S T | Rehearse Timings (Slide Show tab) | found at 579,108 53x66 |
| S U | Use Timings (Slide Show tab) | found at 815,111 92x26 |
| S W | Custom Show (Slide Show tab) | found at 314,108 50x66 |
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

KeyTips: 123 of 123 badge positions found on the ribbon; the other 0 fall back to the floating panel.

Each tab was shown and read the way the live hints do it, within their 0.7 s allowance. Measured: Animations 0.31 s, Design 0.19 s, Home 0.13 s, Draw 0.11 s, Transitions 0.17 s, Insert 0.15 s, Review 0.15 s, Slide Show 0.15 s, View 0.15 s.
