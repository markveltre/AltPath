/// What the app needs to know to reach a control when Office has squeezed the ribbon: in
/// a narrow window a group of the ribbon collapses into one button named after the group,
/// and its controls only show once that button is opened. Everything here is pure: it only
/// decides which buttons may be opened, and in which order.
public enum NarrowRibbon {
    /// The ribbon's group names in Office for Mac 16, by app ("excel", "word", "powerpoint")
    /// and tab. Office names a collapsed group's button after its group. The sequence files
    /// do not record groups, so this is the only source; a wrong guess here costs time only.
    /// Groups whose one button carries the group's own name on a wide ribbon (Add-ins, Zoom,
    /// Macros, Designer, Preview, Compare...) are left out: such a button would look like a
    /// collapsed group when nothing is collapsed.
    public static let groups: [String: [String: [String]]] = [
        "excel": [
            "Home": ["Clipboard", "Font", "Alignment", "Number", "Styles", "Cells", "Editing", "Analysis"],
            "Insert": ["Tables", "Illustrations", "Charts", "Tours", "Sparklines", "Filters", "Links", "Comments", "Text", "Symbols"],
            "Page Layout": ["Themes", "Page Setup", "Scale to Fit", "Sheet Options", "Arrange"],
            "Formulas": ["Function Library", "Defined Names", "Formula Auditing", "Calculation"],
            "Data": ["Get & Transform Data", "Get External Data", "Queries & Connections", "Data Types", "Sort & Filter", "Data Tools", "Forecast", "Outline"],
            "Review": ["Proofing", "Accessibility", "Insights", "Comments", "Notes", "Protect", "Ink"],
            "View": ["Workbook Views", "Show", "Window"],
        ],
        "word": [
            "Home": ["Clipboard", "Font", "Paragraph", "Styles", "Editing", "Voice"],
            "Insert": ["Pages", "Tables", "Illustrations", "Media", "Links", "Comments", "Header & Footer", "Text", "Symbols"],
            "Design": ["Document Formatting", "Page Background"],
            "Layout": ["Page Setup", "Paragraph", "Arrange"],
            "References": ["Footnotes", "Citations & Bibliography", "Captions", "Index", "Table of Authorities"],
            "Review": ["Proofing", "Accessibility", "Comments", "Tracking", "Changes", "Protect"],
            "View": ["Views", "Show", "Window"],
        ],
        "powerpoint": [
            "Home": ["Clipboard", "Slides", "Font", "Paragraph", "Drawing", "Editing", "Voice"],
            "Insert": ["Slides", "Tables", "Images", "Illustrations", "Links", "Comments", "Text", "Symbols", "Media"],
            "Design": ["Themes", "Variants", "Customize"],
            "Transitions": ["Transition to This Slide", "Timing"],
            "Animations": ["Animation", "Advanced Animation", "Timing"],
            "Slide Show": ["Start Slide Show", "Set Up", "Monitors"],
            "Review": ["Proofing", "Accessibility", "Comments", "Protect"],
            "View": ["Presentation Views", "Master Views", "Show", "Color/Grayscale", "Window"],
        ],
    ]

    /// The group a control most likely sits in, tried first among the collapsed groups. Only
    /// the Home tabs' commonly collapsing groups are listed; anything else is tried in order.
    /// A name two controls share is listed as "role:name" (Excel's "Format" is Format Painter,
    /// a checkbox in Clipboard, and the Cells group's Format drop-down).
    static let likelyGroup: [String: [String: String]] = {
        func map(_ pairs: [(String, [String])]) -> [String: String] {
            var result: [String: String] = [:]
            for (group, controls) in pairs { for control in controls { result[control] = group } }
            return result
        }
        let excel = map([
            ("Clipboard", ["Cut", "Copy", "Paste", "AXCheckBox:Format"]),
            ("Font", ["Font:", "Font Size:", "Increase Font Size", "Decrease Font Size", "Bold", "Italic", "Underline", "Borders", "Shading", "Font Color"]),
            ("Alignment", ["Top Align", "Middle Align", "Bottom Align", "Align Left", "Center", "Align Right", "Orientation", "Wrap Text",
                           "Decrease Indent", "Increase Indent", "Merge & Center"]),
            ("Number", ["Number Format", "Accounting Number Format", "Percent Style", "Comma Style", "Increase Decimal", "Decrease Decimal"]),
            ("Styles", ["Conditional Formatting", "Format as Table", "Cell Styles"]),
            ("Cells", ["Insert", "Delete", "AXMenuButton:Format"]),
            ("Editing", ["AutoSum", "Fill", "Clear", "Sort & Filter", "Find & Select"]),
        ])
        let text = map([
            ("Clipboard", ["Cut", "Copy", "Paste"]),
            ("Font", ["Font:", "Font Size:", "Increase Font Size", "Decrease Font Size", "Bold", "Italic", "Underline", "Strikethrough",
                      "Subscript", "Superscript", "Change Case", "Clear Formatting", "Font Color", "Text Highlight Color", "Character Spacing"]),
            ("Paragraph", ["Bullets", "Numbering", "Multilevel List", "Decrease Indent", "Increase Indent", "Promote", "Demote", "Align Left",
                           "Center", "Align Right", "Justify", "Line Spacing", "Shading", "Borders", "Show formatting marks", "Sort",
                           "Text Direction", "Align Text", "Columns"]),
            ("Editing", ["Find", "Replace", "Select"]),
        ])
        return ["excel": excel, "word": text, "powerpoint": text]
    }()

    /// Roles a collapsed group's button may have.
    public static let buttonRoles: Set<String> = ["AXMenuButton", "AXPopUpButton", "AXButton"]

    /// The most collapsed groups opened while looking for one control.
    public static let candidateCap = 6

    /// A button on the shown tab, as read through Accessibility.
    public struct Button: Equatable, Sendable {
        public let role: String
        public let title: String
        public let description: String
        public let help: String
        /// It shows a current value (a font name, a number format): a box, not a group.
        public let hasValue: Bool

        public init(role: String, title: String, description: String = "", help: String = "", hasValue: Bool = false) {
            self.role = role
            self.title = title
            self.description = description
            self.help = help
            self.hasValue = hasValue
        }

        /// What the button is called: its title, or for a button that lost its label in a
        /// narrow window, its description, else its help text.
        public var label: String {
            !title.isEmpty ? title : !description.isEmpty ? description : help
        }
    }

    /// The group names of `tab` in `app`.
    public static func groupNames(app: String, tab: String) -> Set<String> {
        Set(groups[app]?[tab] ?? [])
    }

    /// The buttons worth opening to find `wanted`, best first, as indices into `buttons`.
    /// Only buttons named after one of the tab's groups are offered, the group the control
    /// most likely sits in first. Never offered: any other button (an unknown drop-down may be
    /// a split button whose press runs its command, such as Shape Fill), a button that fits
    /// the wanted name itself, one with a value (a box), and one named like a control the
    /// sequence file uses on this tab (`commands`: opening it would run or open that command).
    /// The group `likelyGroup` lists for a control by role and name, else by name alone.
    public static func likely(app: String, control: RibbonControlName, role: String?) -> String? {
        let known = likelyGroup[app] ?? [:]
        if let role, let group = known["\(role):\(control.title)"] { return group }
        return known[control.title]
    }

    public static func candidates(
        _ buttons: [Button], wanted: RibbonControlName, role: String? = nil, app: String, tab: String, commands: Set<String>, cap: Int = candidateCap
    ) -> [Int] {
        let groupNames = groupNames(app: app, tab: tab)
        let likely = likely(app: app, control: wanted, role: role)
        var named: [Int] = []
        for (index, button) in buttons.enumerated() {
            let label = button.label
            guard buttonRoles.contains(button.role), !label.isEmpty, !button.hasValue, !commands.contains(label),
                  !wanted.matchesLoosely(title: button.title, description: button.description, help: button.help) else { continue }
            if groupNames.contains(label) { named.append(index) }
        }
        // Stable: the likely group first, the rest in the order the ribbon shows them.
        let ordered = named.filter { buttons[$0].label == likely } + named.filter { buttons[$0].label != likely }
        return Array(ordered.prefix(cap))
    }

    /// True when the tab shows at least one button named after one of its groups (and not
    /// pressed as a command): the window is narrow enough for Office to collapse groups.
    public static func looksSqueezed(_ buttons: [Button], app: String, tab: String, commands: Set<String>) -> Bool {
        let groupNames = groupNames(app: app, tab: tab)
        return buttons.contains {
            buttonRoles.contains($0.role) && !$0.hasValue && groupNames.contains($0.label) && !commands.contains($0.label)
        }
    }
}

extension RibbonControlName {
    /// `matches`, and also a control that lost both title and description (an icon-only
    /// button in a narrow window) but keeps the name as its help text. Used only when the
    /// strict match finds nothing, so a wide ribbon's matches never change.
    public func matchesLoosely(title: String, description: String, help: String) -> Bool {
        if matches(title: title, description: description, help: help) { return true }
        return self.help == nil && title.isEmpty && description.isEmpty && help == self.title
    }
}

extension SequenceTable {
    /// Every control name the file presses, opens or badges on `tab` (from actions and tips),
    /// without any "@help" part. Such a name on a button is a command, never a collapsed group.
    public func ribbonControlNames(onTab tab: String) -> Set<String> {
        var names: Set<String> = []
        for sequence in sequences {
            if sequence.action.tab == tab, let control = sequence.action.control { names.insert(RibbonControlName(control).title) }
            guard let tabLevel = sequence.tips.firstIndex(where: { !$0.isEmpty }), sequence.tips[tabLevel] == tab else { continue }
            for tip in sequence.tips.dropFirst(tabLevel + 1) where !tip.isEmpty {
                let parts = tip.split(separator: ":", maxSplits: 1).map(String.init)
                let name = parts.count == 2 && parts[0].hasPrefix("AX") ? parts[1] : tip
                if !(parts.count == 2 && parts[0] == "AXMenuItem") { names.insert(RibbonControlName(name).title) }
            }
        }
        return names
    }
}

extension NarrowRibbon {
    /// Highest a ribbon showing only its tab names is (Excel 16: 36 pt); a ribbon showing
    /// commands is well over 100 pt.
    public static let collapsedHeight: Double = 60

    /// A ribbon collapsed to its tab names: tabs-only high, tabs and no commands area.
    public static func ribbonLooksCollapsed(height: Double, childRoles: [String]) -> Bool {
        height > 0 && height < collapsedHeight && childRoles.contains("AXRadioButton") && !childRoles.contains("AXScrollArea")
    }
}

extension NarrowRibbon {
    /// Which of the elements found inside an opened group are the wanted control, by the same
    /// rules as on the tab: only the wanted roles (exactly those of the wide ribbon: a menu item
    /// never stands in for a button, checkbox or drop-down), the strict name match first, and
    /// the help-text match only when the strict one finds nothing. Indices into `elements`.
    public static func matchesInGroup(
        _ elements: [(role: String, title: String, description: String, help: String)], wanted: RibbonControlName, roles: Set<String>
    ) -> [Int] {
        let eligible = elements.indices.filter { roles.contains(elements[$0].role) }
        let strict = eligible.filter { wanted.matches(title: elements[$0].title, description: elements[$0].description, help: elements[$0].help) }
        if !strict.isEmpty { return strict }
        return eligible.filter { wanted.matchesLoosely(title: elements[$0].title, description: elements[$0].description, help: elements[$0].help) }
    }
}

extension NarrowRibbon {
    /// Whether a keyboard action may stop waiting for the tab early and open a collapsed group:
    /// only when the group the control is known to sit in (`likely`) shows as a collapsed-group
    /// button. Any other collapsed button (Excel's Insert may always show Text and Symbols
    /// collapsed) leaves the tab's full wait in place, so a control that draws late is found as
    /// before.
    public static func startsEarly(
        _ buttons: [Button], wanted: RibbonControlName, role: String?, app: String, tab: String, commands: Set<String>
    ) -> Bool {
        guard let group = likely(app: app, control: wanted, role: role) else { return false }
        return candidates(buttons, wanted: wanted, role: role, app: app, tab: tab, commands: commands, cap: .max)
            .contains { buttons[$0].label == group }
    }
}
