import AppKit

/// The sound styles in the menu bar's Sound Effects menu. Each plays a macOS system sound
/// when Alt mode opens, on every letter typed, and when a command runs. Off by default.
enum SoundStyle: String, CaseIterable {
    case off, soft, bubbly, retro, glass

    var title: String {
        switch self {
        case .off: "Off"
        case .soft: "Soft Clicks"
        case .bubbly: "Bubbly"
        case .retro: "Retro"
        case .glass: "Glass"
        }
    }

    enum Moment { case open, key, done }

    /// Names in /System/Library/Sounds, and how loud.
    private func sound(for moment: Moment) -> (name: String, volume: Float)? {
        switch (self, moment) {
        case (.off, _): nil
        case (.soft, .open), (.soft, .key): ("Tink", 0.35)
        case (.soft, .done): ("Pop", 0.4)
        case (.bubbly, .open): ("Bottle", 0.4)
        case (.bubbly, .key): ("Pop", 0.35)
        case (.bubbly, .done): ("Bottle", 0.5)
        case (.retro, .open), (.retro, .key): ("Morse", 0.3)
        case (.retro, .done): ("Hero", 0.35)
        case (.glass, .open): ("Glass", 0.3)
        case (.glass, .key): ("Tink", 0.3)
        case (.glass, .done): ("Glass", 0.45)
        }
    }

    /// A fresh copy each time, so quick typing plays every key instead of cutting the last one off.
    /// `ignoringSettings`: the menu's preview, played whatever "Every Letter" says.
    @MainActor func play(_ moment: Moment, ignoringSettings: Bool = false) {
        if moment == .key, !Self.onEveryLetter, !ignoringSettings { return }
        guard Self.volume > 0, let (name, base) = sound(for: moment), let sound = NSSound(named: name)?.copy() as? NSSound else { return }
        // At the default 0.4 each sound plays at its own level; the slider goes from silent to
        // two and a half times that, capped at full volume.
        sound.volume = min(1, base * Self.volume * 2.5)
        sound.play()
    }

    /// The volume slider, 0 to 1. The default keeps the sounds quiet.
    @MainActor static var volume: Float {
        get { UserDefaults.standard.object(forKey: "soundVolume") as? Float ?? 0.4 }
        set { UserDefaults.standard.set(newValue, forKey: "soundVolume") }
    }

    /// Off: only Alt opening and a command running make a sound, not every letter.
    @MainActor static var onEveryLetter: Bool {
        get { UserDefaults.standard.object(forKey: "soundOnEveryLetter") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "soundOnEveryLetter") }
    }

    @MainActor static var current: SoundStyle {
        get { UserDefaults.standard.string(forKey: "soundStyle").flatMap(SoundStyle.init(rawValue:)) ?? .off }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "soundStyle") }
    }
}
