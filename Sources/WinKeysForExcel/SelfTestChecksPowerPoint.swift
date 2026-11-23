import Foundation

/// PowerPoint's checks. Each check's setup and read lines run inside `tell application
/// "Microsoft PowerPoint"` with `pres` bound to the scratch presentation and `sld` to a
/// fresh slide added at its end for this check.
extension Check {
    /// A title and a body line on the check's slide; the body text gets selected (shape 2).
    static let slideText = [
        "set content of text range of text frame of shape 1 of sld to \"Altitude title\"",
        "set content of text range of text frame of shape 2 of sld to \"Body line one\"",
    ]
    static let bodyText = "text range of text frame of shape 2 of sld"

    // ppt-home
    /// Home drop-downs: the title plus a body line of the caller's choosing (for Change Case).
        static func pHomeBodyText(_ text: String) -> [String] { [
            "set content of text range of text frame of shape 1 of sld to \"Altitude title\"",
            "set content of text range of text frame of shape 2 of sld to \"\(text)\"",
        ] }
        static let pHomeContent = "return content of \(bodyText)"
        static let pHomeSpacing = "return (spacing of font of \(bodyText)) as text"
        static let pHomeLineSpacing = "return (space within of paragraph format of \(bodyText)) as text"
        static let pHomeColumns = "return (column number of text column of text frame of shape 2 of sld) as text"
        static let pHomeOrientation = "return (text orientation of text frame of shape 2 of sld) as text"
        static let pHomeAnchor = "return (vertical anchor of text frame of shape 2 of sld) as text"
        /// No section left in the scratch presentation (earlier checks may have added some).
        static let pHomeNoSection = [
            "repeat (get count of sections (section properties of pres)) times",
            "delete section (section properties of pres) at position 1 deleting slides false",
            "end repeat",
        ]
        /// Exactly one section, holding every slide, so the other Section items are enabled.
        static let pHomeOneSection = slideText + pHomeNoSection + [
            "insert section (section properties of pres) before slide 1 titled \"Altitude section\"",
        ]
        static let pHomeSections = "return (get count of sections (section properties of pres)) as text"
        static let pHomeExpanded = "return (get is expanded of section (document window 1) at position 1) as text"
        /// The body is named (shape indexes follow the z-order), the title is moved onto it and a
        /// small rectangle is added on top of it, so every order command has an overlapping neighbour.
        static let pHomeStacked = slideText + [
            "set name of shape 2 of sld to \"AltBody\"",
            "set top of shape 1 of sld to 300",
            "make new shape at end of sld with properties {auto shape type:autoshape rectangle, left position:300, top:300, width:40, height:40}",
        ]
        static let pHomeZ = "return (z order position of shape \"AltBody\" of sld) as text"
        /// The body moved off its centred spot, so every Align command changes where it sits.
        static let pHomeMoved = slideText + ["set left position of shape 2 of sld to 20", "set top of shape 2 of sld to 20"]
        /// The dictionary has no slide height: the scratch presentation is assumed to be 16:9.
        static let pHomeSlideHeight = "((slide width of page setup of pres) * 9 / 16)"
        static let pHomeLeft = "return (round (left position of shape 2 of sld)) as text"
        static let pHomeCenter = "return (round ((left position of shape 2 of sld) + (width of shape 2 of sld) / 2 - (slide width of page setup of pres) / 2)) as text"
        static let pHomeRight = "return (round ((left position of shape 2 of sld) + (width of shape 2 of sld) - (slide width of page setup of pres))) as text"
        static let pHomeTop = "return (round (top of shape 2 of sld)) as text"
        static let pHomeMiddle = "return (round ((top of shape 2 of sld) + (height of shape 2 of sld) / 2 - \(pHomeSlideHeight) / 2)) as text"
        static let pHomeBottom = "return (round ((top of shape 2 of sld) + (height of shape 2 of sld) - \(pHomeSlideHeight))) as text"
        static let pHomeRotation = "return (rotation of shape 2 of sld) as text"
        static let pHomePane = "it opens a task pane inside the presentation window, not a dialog the test can see, and the pane's state cannot be read through the dictionary"
        static let pHomeMultiSelect = "it needs two or more shapes (or a group) selected, and the test can select only one shape with the keyboard"
        static let pHomeAlignMode = "a mode setting of the Align menu with no property in the dictionary"
        static let pHomeSectionView = "collapsing or expanding sections changes only the view: PowerPoint puts nothing on its undo list"

    // ppt-tabs
    /// Body text plus an Appear entrance effect on shape 2 (starts On Click).
        static let pTabsAnimated = slideText + ["add effect (main sequence of timeline of sld) for shape 2 of sld fx animation type appear"]
        static let pTabsSoundType = "sound type of sound effect transition of slide show transition of sld"
        static let pTabsReadSoundType = ["return (\(pTabsSoundType)) as text"]
        /// Five seconds of advance timing on the slide, for the Clear Timing lines.
        static let pTabsTimed = slideText + [
            "set advance on time of slide show transition of sld to true",
            "set advance time of slide show transition of sld to 5",
        ]
        static let pTabsReadTiming = ["return (advance time of slide show transition of sld) as text"]
        /// A red slide background that no longer follows the master.
        static let pTabsOwnBackground = slideText + [
            "set follow master background of sld to false",
            "set fore color of fill format of background of sld to {255, 0, 0}",
        ]
        static let pTabsNoEraserRead = "picking an eraser only changes the ink tool; nothing in the dictionary reports it"
        static let pTabsNoComments = "comments cannot be added through the dictionary, and these lines are disabled without one"
        static let pTabsPane = "it opens a task pane, which the dictionary cannot read"
        static let pTabsSubtitlePref = "subtitle position is an app preference the dictionary cannot read (this also changes the user's setting)"
        static let pTabsNoStartRead = "an effect's start (trigger) has no readable property in the dictionary (neither effect nor timing has one)"

    static let powerpoint: [Check] = [
        Check(keys: ["H 1"], setup: slideText, read: ["return (bold of font of \(bodyText)) as text"], expect: "true"),
        // ppt-home
        // Home: Copy drop-down
        Check(keys: ["H C C"], setup: slideText + ["set the clipboard to \"nothing copied yet\""], read: ["return (the clipboard as text)"], expect: "Body line one",
        cannotUndo: "copying is not an edit: PowerPoint puts nothing on its undo list (nor does it on Windows)"),
        Check(keys: ["H C I"], setup: slideText, read: ["return (count of shapes of sld) as text"], expect: "3"),
        // Home: New Slide drop-down. `sld` is re-bound to the last slide when reading, which is then the duplicate.
        Check(keys: ["H I D"], setup: ["set content of text range of text frame of shape 1 of sld to \"Duplicate me\""],
        read: ["return content of text range of text frame of shape 1 of slide ((count of slides of pres) - 1) of pres"], expect: "Duplicate me", selectShape: 0),
        Check(keys: ["H I L"], setup: slideText, opens: Opens(showing: "Choose a File"), selectShape: 0),
        // Home: Section drop-down. Each setup first removes the sections earlier checks left behind.
        Check(keys: ["H T A"], setup: slideText + pHomeNoSection, opens: Opens(showing: "Rename Section"), selectShape: 0),
        Check(keys: ["H T R"], setup: pHomeOneSection, opens: Opens(showing: "Rename Section"), selectShape: 0),
        Check(keys: ["H T M"], setup: pHomeOneSection, read: [pHomeSections], expect: "0", selectShape: 0),
        Check(keys: ["H T L"], setup: pHomeOneSection, read: [pHomeSections], expect: "0", selectShape: 0),
        Check(keys: ["H T C"], setup: pHomeOneSection, read: [pHomeExpanded], expect: "false", cannotUndo: pHomeSectionView, selectShape: 0),
        Check(keys: ["H T E"], setup: pHomeOneSection + ["collapse section (document window 1) at position 1"], read: [pHomeExpanded], expect: "true",
        cannotUndo: pHomeSectionView, selectShape: 0),
        // Home: Character Spacing drop-down (points: -3, -1.5, 0, 3, 6)
        Check(keys: ["H 6 V"], setup: slideText, read: [pHomeSpacing], expect: "-3.0"),
        Check(keys: ["H 6 T"], setup: slideText, read: [pHomeSpacing], expect: "-1.5"),
        Check(keys: ["H 6 N"], setup: slideText + ["set spacing of font of \(bodyText) to 3"], read: [pHomeSpacing], expect: "0.0"),
        Check(keys: ["H 6 L"], setup: slideText, read: [pHomeSpacing], expect: "3.0"),
        Check(keys: ["H 6 O"], setup: slideText, read: [pHomeSpacing], expect: "6.0"),
        Check(keys: ["H 6 M"], setup: slideText, opens: Opens(showing: "Font")),
        // Home: Change Case drop-down
        Check(keys: ["H 7 S"], setup: pHomeBodyText("body line one"), read: [pHomeContent], expect: "Body line one"),
        Check(keys: ["H 7 L"], setup: pHomeBodyText("Body Line One"), read: [pHomeContent], expect: "body line one"),
        Check(keys: ["H 7 U"], setup: pHomeBodyText("Body line one"), read: [pHomeContent], expect: "BODY LINE ONE"),
        Check(keys: ["H 7 C"], setup: pHomeBodyText("body line one"), read: [pHomeContent], expect: "Body Line One"),
        Check(keys: ["H 7 T"], setup: pHomeBodyText("Body line one"), read: [pHomeContent], expect: "bODY LINE ONE"),
        // Home: Font Color, Bullets, Numbering drop-downs
        Check(keys: ["H F C M"], setup: slideText, opens: Opens(showing: "Colors")),
        Check(keys: ["H U N"], setup: slideText, opens: Opens(showing: "Bullets and Numbering")),
        Check(keys: ["H N N"], setup: slideText, opens: Opens(showing: "Bullets and Numbering")),
        // Home: Line Spacing drop-down (the body placeholder starts at 0.9 lines)
        Check(keys: ["H K 1"], setup: slideText, read: [pHomeLineSpacing], expect: "1.0"),
        Check(keys: ["H K 5"], setup: slideText, read: [pHomeLineSpacing], expect: "1.5"),
        Check(keys: ["H K 2"], setup: slideText, read: [pHomeLineSpacing], expect: "2.0"),
        Check(keys: ["H K 4"], setup: slideText, read: [pHomeLineSpacing], expect: "2.5"),
        Check(keys: ["H K 3"], setup: slideText, read: [pHomeLineSpacing], expect: "3.0"),
        Check(keys: ["H K L"], setup: slideText, opens: Opens(showing: "Paragraph")),
        // Home: Columns drop-down
        Check(keys: ["H A M O"], setup: slideText + ["set column number of text column of text frame of shape 2 of sld to 2"], read: [pHomeColumns], expect: "1"),
        Check(keys: ["H A M T"], setup: slideText, read: [pHomeColumns], expect: "2"),
        Check(keys: ["H A M H"], setup: slideText, read: [pHomeColumns], expect: "3"),
        Check(keys: ["H A M M"], setup: slideText, opens: Opens(showing: "Columns")),
        // Home: Text Direction drop-down
        Check(keys: ["H A D H"], setup: slideText + ["set text orientation of text frame of shape 2 of sld to upward"], read: [pHomeOrientation], expect: "horizontal"),
        Check(keys: ["H A D R"], setup: slideText, read: [pHomeOrientation], expect: "downward"),
        Check(keys: ["H A D O"], setup: slideText, read: [pHomeOrientation], expect: "upward"),
        Check(keys: ["H A D S"], setup: slideText, read: [pHomeOrientation], expect: "vertical"),
        // Home: Align Text drop-down
        Check(keys: ["H A T T"], setup: slideText + ["set vertical anchor of text frame of shape 2 of sld to anchor bottom"], read: [pHomeAnchor], expect: "anchor top"),
        Check(keys: ["H A T M"], setup: slideText, read: [pHomeAnchor], expect: "anchor middle"),
        Check(keys: ["H A T B"], setup: slideText, read: [pHomeAnchor], expect: "anchor bottom"),
        // Home: Arrange drop-down, order (the body starts in the middle: z order 2 of 3)
        Check(keys: ["H G R"], setup: pHomeStacked, read: [pHomeZ], expect: "3"),
        Check(keys: ["H G K"], setup: pHomeStacked, read: [pHomeZ], expect: "1"),
        Check(keys: ["H G F"], setup: pHomeStacked, read: [pHomeZ], expect: "3"),
        Check(keys: ["H G B"], setup: pHomeStacked, read: [pHomeZ], expect: "1"),
        // Home: Arrange > Align (one shape selected: aligned to the slide)
        Check(keys: ["H G A L"], setup: pHomeMoved, read: [pHomeLeft], expect: "0"),
        Check(keys: ["H G A C"], setup: pHomeMoved, read: [pHomeCenter], expect: "0"),
        Check(keys: ["H G A R"], setup: pHomeMoved, read: [pHomeRight], expect: "0"),
        Check(keys: ["H G A T"], setup: pHomeMoved, read: [pHomeTop], expect: "0"),
        Check(keys: ["H G A M"], setup: pHomeMoved, read: [pHomeMiddle], expect: "0"),
        Check(keys: ["H G A B"], setup: pHomeMoved, read: [pHomeBottom], expect: "0"),
        Check(keys: ["H G A H"], setup: pHomeMoved, read: [pHomeCenter], expect: "0"),
        Check(keys: ["H G A V"], setup: pHomeMoved, read: [pHomeMiddle], expect: "0"),
        // Home: Arrange > Rotate
        Check(keys: ["H G O R"], setup: slideText, read: [pHomeRotation], expect: "90.0"),
        Check(keys: ["H G O L"], setup: slideText, read: [pHomeRotation], expect: "270.0"),
        Check(keys: ["H G O V"], setup: slideText, read: ["return (vertical flip of shape 2 of sld) as text"], expect: "true"),
        Check(keys: ["H G O H"], setup: slideText, read: ["return (horizontal flip of shape 2 of sld) as text"], expect: "true"),
        // Home: Shape Fill drop-down
        Check(keys: ["H S F M"], setup: slideText, opens: Opens(showing: "Colors")),
        Check(keys: ["H S F P"], setup: slideText, opens: Opens(showing: "Choose a Picture")),
        // Home: Shape Outline drop-down
        Check(keys: ["H S O M"], setup: slideText, opens: Opens(showing: "Colors")),
        // ppt-tabs
        Check(keys: ["G S C"], setup: slideText, opens: Opens(showing: "Page Setup"), selectShape: 0),
        Check(keys: ["G V C C"], setup: slideText, opens: Opens(showing: "Create Theme Colors"), selectShape: 0),
        Check(keys: ["G V B R"], setup: pTabsOwnBackground, read: ["return (follow master background of sld) as text"], expect: "true", selectShape: 0),
        Check(keys: ["G V F"], setup: slideText, opens: Opens(kind: .popup, showing: "Customize Fonts..."), selectShape: 0),
        Check(keys: ["K U N"], setup: slideText + ["set \(pTabsSoundType) to sound effect stop previous"], read: pTabsReadSoundType, expect: "sound effect none", selectShape: 0),
        Check(keys: ["K U S"], setup: slideText, read: pTabsReadSoundType, expect: "sound effect stop previous", selectShape: 0),
        Check(keys: ["K U A"], setup: slideText, read: pTabsReadSoundType, expect: "sound effect file", selectShape: 0),
        Check(keys: ["K U O"], setup: slideText, opens: Opens(showing: "Choose a Sound"), selectShape: 0),
        Check(keys: ["K U L"], setup: slideText, read: ["return (loop sound until next of slide show transition of sld) as text"], expect: "true", selectShape: 0),
        Check(keys: ["S W W"], setup: slideText, opens: Opens(showing: "Custom Shows"), selectShape: 0),
        Check(keys: ["S N L T"], setup: pTabsTimed, read: pTabsReadTiming, expect: "0.0", selectShape: 0),
        Check(keys: ["S N L I"], setup: pTabsTimed, read: pTabsReadTiming, expect: "0.0", selectShape: 0),
        // ppt-menus
        Check(keys: ["H F D"], setup: slideText, opens: Opens(showing: "Find")),
        Check(keys: ["H F N"], setup: slideText, opens: Opens(showing: "Font")),
        Check(keys: ["W X"], setup: slideText, opens: Opens(showing: "Grid and Guides"), selectShape: 0),
        Check(keys: ["H R"], setup: slideText, opens: Opens(showing: "Replace")),
    ]
}
