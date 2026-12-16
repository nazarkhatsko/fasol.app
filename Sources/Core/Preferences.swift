import Foundation
import Observation

/// The app's color theme.
public enum Appearance: String, CaseIterable, Identifiable, Sendable {
    case system, light, dark
    public var id: String { rawValue }
}

/// User preferences, stored in UserDefaults. Every key the app writes lives here.
@MainActor
@Observable
public final class Preferences {
    public static let automatic = "auto"

    private enum Key {
        static let appearance = "appearance"
        static let notation = "notation"
        static let mode = "practiceMode"
        static let strictness = "strictness"
        static let anyOctave = "anyOctave"
        static let speed = "speed"
        static let referencePitch = "referencePitch"
        static let showKeyNames = "showKeyNames"
        static let lastMelody = "lastMelody"
    }

    @ObservationIgnored private let defaults: UserDefaults

    /// Light, dark or following the Mac.
    public var appearance: Appearance { didSet { defaults.set(appearance.rawValue, forKey: Key.appearance) } }
    /// "C D E" or "Do Re Mi".
    public var notation: Notation { didSet { defaults.set(notation.rawValue, forKey: Key.notation) } }
    /// Wait for each note, or keep the tempo.
    public var mode: PracticeSession.Mode { didSet { defaults.set(mode.rawValue, forKey: Key.mode) } }
    /// How in tune a note must be.
    public var strictness: Strictness { didSet { defaults.set(strictness.rawValue, forKey: Key.strictness) } }
    /// Accept the right note in any octave.
    public var anyOctave: Bool { didSet { defaults.set(anyOctave, forKey: Key.anyOctave) } }
    /// Playback and tempo-mode speed: 0.5 … 1.25.
    public var speed: Double { didSet { defaults.set(speed, forKey: Key.speed) } }
    /// The frequency of A4 the piano is tuned to (440 Hz in most of the world).
    public var referencePitch: Double { didSet { defaults.set(referencePitch, forKey: Key.referencePitch) } }
    /// Note names on the on-screen keyboard.
    public var showKeyNames: Bool { didSet { defaults.set(showKeyNames, forKey: Key.showKeyNames) } }
    /// The melody open when the app was last used.
    public var lastMelody: String? { didSet { defaults.set(lastMelody, forKey: Key.lastMelody) } }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        appearance = defaults.string(forKey: Key.appearance).flatMap(Appearance.init(rawValue:)) ?? .system
        notation = defaults.string(forKey: Key.notation).flatMap(Notation.init(rawValue:)) ?? .solfege
        mode = defaults.string(forKey: Key.mode).flatMap(PracticeSession.Mode.init(rawValue:)) ?? .wait
        strictness = defaults.string(forKey: Key.strictness).flatMap(Strictness.init(rawValue:)) ?? .gentle
        anyOctave = defaults.object(forKey: Key.anyOctave) as? Bool ?? true
        let speed = defaults.double(forKey: Key.speed)
        self.speed = speed == 0 ? 1 : min(max(speed, 0.5), 1.25)
        let a4 = defaults.double(forKey: Key.referencePitch)
        referencePitch = a4 == 0 ? 440 : min(max(a4, 415), 466)
        showKeyNames = defaults.object(forKey: Key.showKeyNames) as? Bool ?? true
        lastMelody = defaults.string(forKey: Key.lastMelody)
    }

    /// The matcher a practice run uses.
    public var matcher: PitchMatcher {
        PitchMatcher(toleranceCents: strictness.cents, anyOctave: anyOctave, a4: referencePitch)
    }
}
