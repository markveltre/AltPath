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
    @MainActor func play(_ moment: Moment) {
        guard let (name, volume) = sound(for: moment), let sound = NSSound(named: name)?.copy() as? NSSound else { return }
        sound.volume = volume
        sound.play()
    }

    @MainActor static var current: SoundStyle {
        get { UserDefaults.standard.string(forKey: "soundStyle").flatMap(SoundStyle.init(rawValue:)) ?? .off }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "soundStyle") }
    }
}
