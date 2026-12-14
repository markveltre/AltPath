import SwiftUI

/// AltPath's first-run tutorial (see Tutorial.swift). Shown once on first launch, and from
/// the menu bar: Show Tutorial…
@MainActor
enum AltPathTutorial {
    static func make(openPermissionSettings: @escaping @MainActor () -> Void) -> Tutorial {
        Tutorial(appName: "AltPath", pages: [
            TutorialPage(
                symbol: "option", colors: [.blue, .indigo],
                title: "Welcome to AltPath",
                body: "AltPath gives Excel, Word and PowerPoint the Windows Alt keys. Tap Option, then type letters, just like Alt on a Windows PC.",
                pictureLabel: "The Option key, which works like Alt on Windows.",
                picture: { AnyView(OptionIsAlt()) }),
            TutorialPage(
                symbol: "keyboard", colors: [.blue, .cyan],
                title: "Tap Option",
                body: "Press Option and let go, on its own. Letters appear on the ribbon tabs, the way KeyTips do on Windows.",
                pictureLabel: "Excel's ribbon tabs with a letter under each: H for Home, N for Insert, P for Page Layout, M for Formulas, A for Data, W for View.",
                picture: { AnyView(RibbonWithBadges()) }),
            TutorialPage(
                symbol: "character.cursor.ibeam", colors: [.teal, .blue],
                title: "Type the Letters",
                body: "Type them one at a time to go where they point. For example, H then V then V pastes values.",
                pictureLabel: "Option, then H, V, V: Paste Values.",
                picture: { AnyView(SequencePicture()) }),
            TutorialPage(
                symbol: "list.bullet.rectangle", colors: [.indigo, .purple],
                title: "Every Key Is Shown",
                body: "Keys with no button to sit on, like the items in a drop-down, are listed in a small panel near the bottom of the window.",
                pictureLabel: "A small floating panel listing the next keys: H for Row Height, A for AutoFit Row Height, W for Column Width, I for AutoFit Column Width.",
                picture: { AnyView(KeyListPanel()) }),
            TutorialPage(
                symbol: "escape", colors: [.orange, .pink],
                title: "Changed Your Mind?",
                body: "Esc goes back one level, and tapping Option again closes the letters. A click or a ⌘ shortcut also ends it.",
                pictureLabel: "The Esc key and the Option key.",
                picture: { AnyView(HStack(spacing: 18) { TutorialKey(label: "esc"); Text("or").foregroundStyle(.secondary); TutorialKey(label: "⌥") }) }),
            TutorialPage(
                symbol: "rectangle.and.pencil.and.ellipsis", colors: [.green, .teal],
                title: "Letters in Dialogs",
                body: "In Excel's Paste Special, tap Option and type a letter, such as V for Values. Then press Return.",
                pictureLabel: "Excel's Paste Special dialog with a letter beside each option: V for Values, T for Formats, E for Transpose.",
                picture: { AnyView(PasteSpecialPicture()) }),
            TutorialPage(
                symbol: "menubar.rectangle", colors: [.gray, .blue],
                title: "The Menu Bar Icon",
                body: "It shows whether AltPath is on and lets you pause it, change sounds or open this tutorial again. AltPath does nothing in other apps.",
                pictureLabel: "AltPath's menu: Active, Pause, Show Key List Panel, Sound Effects, Show Tutorial.",
                picture: { AnyView(MenuPicture()) }),
            TutorialPage(
                symbol: "lock.shield", colors: [.blue, .indigo],
                title: "One Permission",
                body: "AltPath needs Accessibility access to notice the Option tap, so switch it on in System Settings. If macOS asks whether AltPath may control Excel, click OK.",
                pictureLabel: "System Settings, Accessibility, with AltPath switched on.",
                picture: { AnyView(PermissionPicture()) },
                action: TutorialAction(title: "Open Accessibility Settings…", run: openPermissionSettings)),
        ])
    }
}

// MARK: - Pictures

private struct OptionIsAlt: View {
    var body: some View {
        HStack(spacing: 22) {
            VStack(spacing: 6) {
                TutorialKey(label: "⌥", highlighted: true).scaleEffect(1.5).frame(width: 90, height: 90)
                Text("option").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
            }
            Image(systemName: "equal").font(.system(size: 26, weight: .semibold)).foregroundStyle(.secondary)
            VStack(spacing: 6) {
                TutorialKey(label: "alt").scaleEffect(1.5).frame(width: 110, height: 90)
                Text("on Windows").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
            }
        }
    }
}

private struct Badge: View {
    var letter: String
    var dim = false
    var body: some View {
        Text(letter)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(minWidth: 20, minHeight: 20)
            .background(RoundedRectangle(cornerRadius: 5).fill(dim ? Color.gray : Color(red: 0.13, green: 0.45, blue: 0.27)))
    }
}

private struct MockWindow<Content: View>: View {
    var width: CGFloat
    @ViewBuilder var content: Content
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                ForEach([Color.red, .yellow, .green], id: \.self) { Circle().fill($0.opacity(0.8)).frame(width: 10, height: 10) }
            }
            .padding(10)
            content
        }
        .frame(width: width)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(TutorialPalette.card(scheme)))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 8)
    }
}

private struct RibbonWithBadges: View {
    let tabs = [("Home", "H"), ("Insert", "N"), ("Page Layout", "P"), ("Formulas", "M"), ("Data", "A"), ("View", "W")]
    var body: some View {
        MockWindow(width: 470) {
            HStack(spacing: 16) {
                ForEach(tabs, id: \.0) { tab in
                    VStack(spacing: 6) {
                        Text(tab.0).font(.system(size: 12, weight: tab.0 == "Home" ? .semibold : .regular))
                        Badge(letter: tab.1)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 14)
            Rectangle().fill(Color.primary.opacity(0.06)).frame(height: 60)
                .overlay(HStack(spacing: 10) {
                    ForEach(0..<7, id: \.self) { _ in RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.1)).frame(width: 44, height: 34) }
                })
                .clipShape(UnevenCorners())
        }
    }
}

/// Rounds only the bottom corners (macOS 13 has no UnevenRoundedRectangle).
private struct UnevenCorners: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path(roundedRect: rect, cornerRadius: 12)
        p.addRect(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height / 2))
        return p
    }
}

private struct SequencePicture: View {
    var body: some View {
        VStack(spacing: 22) {
            HStack(spacing: 10) {
                TutorialKey(label: "⌥")
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
                TutorialKey(label: "H", highlighted: true)
                TutorialKey(label: "V", highlighted: true)
                TutorialKey(label: "V", highlighted: true)
            }
            Label("Paste Values", systemImage: "doc.on.clipboard")
                .font(.system(size: 15, weight: .semibold))
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(Capsule().fill(Color.primary.opacity(0.08)))
        }
    }
}

private struct KeyListPanel: View {
    @Environment(\.colorScheme) private var scheme
    let rows = [("H", "Row Height…"), ("A", "AutoFit Row Height"), ("W", "Column Width…"), ("I", "AutoFit Column Width")]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Home  ›  Format").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            ForEach(rows, id: \.0) { row in
                HStack(spacing: 10) { Badge(letter: row.0); Text(row.1).font(.system(size: 13)) }
            }
        }
        .padding(16)
        .frame(width: 240, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.ultraThinMaterial))
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(TutorialPalette.card(scheme).opacity(0.9)))
        .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
    }
}

private struct PasteSpecialPicture: View {
    let options = [("Values", "V", true), ("Formats", "T", false), ("Formulas", "F", false), ("Transpose", "E", false)]
    var body: some View {
        MockWindow(width: 300) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Paste Special").font(.system(size: 13, weight: .semibold))
                ForEach(options, id: \.0) { o in
                    HStack(spacing: 10) {
                        Image(systemName: o.2 ? "largecircle.fill.circle" : "circle")
                            .foregroundStyle(o.2 ? Color.accentColor : .secondary)
                        Text(o.0).font(.system(size: 13))
                        Spacer()
                        Badge(letter: o.1)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 16)
        }
    }
}

private struct MenuPicture: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(alignment: .trailing, spacing: 6) {
            Image(systemName: "keyboard.fill")
                .font(.system(size: 15))
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 5).fill(Color.primary.opacity(0.12)))
            VStack(alignment: .leading, spacing: 7) {
                Text("Active in Excel, Word and PowerPoint").foregroundStyle(.secondary)
                Divider()
                Text("Pause")
                Text("Show Key List Panel")
                Text("Sound Effects")
                Divider()
                Text("Show Tutorial…").fontWeight(.semibold)
                Text("How to Use AltPath…")
            }
            .font(.system(size: 13))
            .padding(12)
            .frame(width: 270, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(TutorialPalette.card(scheme)))
            .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
        }
    }
}

private struct PermissionPicture: View {
    var body: some View {
        MockWindow(width: 340) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Accessibility").font(.system(size: 15, weight: .bold))
                Text("Allow the apps below to control your computer.").font(.system(size: 11)).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 6).fill(LinearGradient(colors: [.blue, .indigo], startPoint: .top, endPoint: .bottom))
                        .frame(width: 26, height: 26)
                        .overlay(Image(systemName: "option").font(.system(size: 13, weight: .bold)).foregroundStyle(.white))
                    Text("AltPath").font(.system(size: 13))
                    Spacer()
                    Capsule().fill(Color.accentColor).frame(width: 38, height: 22)
                        .overlay(Circle().fill(.white).frame(width: 18, height: 18).offset(x: 8))
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.05)))
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 18)
        }
    }
}
