import Foundation

/// Every user-facing string, in one place.
///
/// Keys are stable, semantic identifiers (`practice.start`); the English text is the default value.
/// Translations live in `Resources/<lang>.lproj/Localizable.strings`. To add an interface language,
/// see docs/en/development.md.
public enum L10n {
    public enum Menu {
        public static var about: String { String(localized: "menu.about", defaultValue: "About Fasol") }
        public static var settings: String { String(localized: "menu.settings", defaultValue: "Settings…") }
        public static var hide: String { String(localized: "menu.hide", defaultValue: "Hide Fasol") }
        public static var hideOthers: String { String(localized: "menu.hideOthers", defaultValue: "Hide Others") }
        public static var quit: String { String(localized: "menu.quit", defaultValue: "Quit Fasol") }
        public static var file: String { String(localized: "menu.file", defaultValue: "File") }
        public static var library: String { String(localized: "menu.library", defaultValue: "Show Library") }
        public static var closeWindow: String { String(localized: "menu.closeWindow", defaultValue: "Close Window") }
        public static var edit: String { String(localized: "menu.edit", defaultValue: "Edit") }
        public static var undo: String { String(localized: "menu.undo", defaultValue: "Undo") }
        public static var redo: String { String(localized: "menu.redo", defaultValue: "Redo") }
        public static var cut: String { String(localized: "menu.cut", defaultValue: "Cut") }
        public static var copy: String { String(localized: "menu.copy", defaultValue: "Copy") }
        public static var paste: String { String(localized: "menu.paste", defaultValue: "Paste") }
        public static var selectAll: String { String(localized: "menu.selectAll", defaultValue: "Select All") }
        public static var practice: String { String(localized: "menu.practice", defaultValue: "Practice") }
        public static var listen: String { String(localized: "menu.listen", defaultValue: "Listen to the Melody") }
        public static var startStop: String { String(localized: "menu.startStop", defaultValue: "Start or Stop Playing") }
        public static var restart: String { String(localized: "menu.restart", defaultValue: "Start Over") }
        public static var hint: String { String(localized: "menu.hint", defaultValue: "Play the Next Note") }
        public static var window: String { String(localized: "menu.window", defaultValue: "Window") }
        public static var minimize: String { String(localized: "menu.minimize", defaultValue: "Minimize") }
    }

    public enum Level {
        public static var beginner: String { String(localized: "level.beginner", defaultValue: "First Steps") }
        public static var easy: String { String(localized: "level.easy", defaultValue: "Easy Pieces") }
        public static var intermediate: String { String(localized: "level.intermediate", defaultValue: "A Little Harder") }
    }

    public enum Notes {
        /// Do Re Mi … in the interface language.
        public static var solfege: [String] {
            let names = String(localized: "notes.solfege", defaultValue: "Do Re Mi Fa Sol La Si")
                .split(separator: " ").map(String.init)
            return names.count == 7 ? names : ["Do", "Re", "Mi", "Fa", "Sol", "La", "Si"]
        }
    }

    /// Titles of the built-in melodies.
    public enum Melodies {
        public static func title(id: String) -> String? {
            switch id {
            case "c-major-scale": String(localized: "melody.cMajorScale", defaultValue: "C Major Scale")
            case "five-fingers": String(localized: "melody.fiveFingers", defaultValue: "Five Fingers")
            case "mary-lamb": String(localized: "melody.maryLamb", defaultValue: "Mary Had a Little Lamb")
            case "twinkle": String(localized: "melody.twinkle", defaultValue: "Twinkle, Twinkle, Little Star")
            case "frere-jacques": String(localized: "melody.frereJacques", defaultValue: "Frère Jacques")
            case "ode-to-joy": String(localized: "melody.odeToJoy", defaultValue: "Ode to Joy")
            case "lullaby": String(localized: "melody.lullaby", defaultValue: "Lullaby")
            case "shchedryk": String(localized: "melody.shchedryk", defaultValue: "Shchedryk")
            case "jingle-bells": String(localized: "melody.jingleBells", defaultValue: "Jingle Bells")
            case "happy-birthday": String(localized: "melody.happyBirthday", defaultValue: "Happy Birthday")
            case "fur-elise": String(localized: "melody.furElise", defaultValue: "Für Elise")
            default: nil
            }
        }

        public static func composer(_ name: String) -> String {
            switch name {
            case "Exercise": String(localized: "composer.exercise", defaultValue: "Exercise")
            case "Traditional": String(localized: "composer.traditional", defaultValue: "Traditional")
            case "Ludwig van Beethoven": String(localized: "composer.beethoven", defaultValue: "Ludwig van Beethoven")
            case "Johannes Brahms": String(localized: "composer.brahms", defaultValue: "Johannes Brahms")
            case "Mykola Leontovych": String(localized: "composer.leontovych", defaultValue: "Mykola Leontovych")
            case "James Lord Pierpont": String(localized: "composer.pierpont", defaultValue: "James Lord Pierpont")
            case "Patty & Mildred Hill": String(localized: "composer.hill", defaultValue: "Patty & Mildred Hill")
            default: name
            }
        }
    }

    public enum Library {
        public static var tagline: String { String(localized: "library.tagline", defaultValue: "Piano, one note at a time") }
        public static func stars(_ earned: Int, of total: Int) -> String {
            String(localized: "library.stars", defaultValue: "\(earned) of \(total) stars")
        }
    }

    public enum Practice {
        public static var modeWait: String { String(localized: "practice.mode.wait", defaultValue: "Wait for me") }
        public static var modeWaitHint: String {
            String(localized: "practice.mode.wait.hint", defaultValue: "The music waits for each right note — take your time.")
        }
        public static var modeTempo: String { String(localized: "practice.mode.tempo", defaultValue: "Keep tempo") }
        public static var modeTempoHint: String {
            String(localized: "practice.mode.tempo.hint", defaultValue: "The music keeps its pace. Play each note when it lights up.")
        }
        public static var listen: String { String(localized: "practice.listen", defaultValue: "Listen") }
        public static var stopListening: String { String(localized: "practice.stopDemo", defaultValue: "Stop") }
        public static var start: String { String(localized: "practice.start", defaultValue: "Start Playing") }
        public static var stop: String { String(localized: "practice.stop", defaultValue: "Stop") }
        public static var restart: String { String(localized: "practice.restart", defaultValue: "Start over") }
        public static var hint: String { String(localized: "practice.hint", defaultValue: "Play the next note for me") }
        public static var speed: String { String(localized: "practice.speed", defaultValue: "Speed") }
        public static var nextNote: String { String(localized: "practice.nextNote", defaultValue: "Next note") }
        public static var youPlayed: String { String(localized: "practice.youPlayed", defaultValue: "You played") }
        public static var listening: String { String(localized: "practice.listening", defaultValue: "Listening…") }
        public static var silence: String { String(localized: "practice.silence", defaultValue: "Play a key on your piano") }
        public static var countIn: String { String(localized: "practice.countIn", defaultValue: "Get ready…") }
        public static var demoPlaying: String { String(localized: "practice.demoPlaying", defaultValue: "Listen to how it sounds") }
        public static var idleTitle: String { String(localized: "practice.idle.title", defaultValue: "Ready when you are") }
        public static var idleBody: String {
            String(localized: "practice.idle.body", defaultValue: "Listen to the melody first, then press Start and play it on your piano. Fasol listens through the microphone.")
        }
        public static var correct: String { String(localized: "practice.correct", defaultValue: "Lovely!") }
        public static var tryAgain: String { String(localized: "practice.tryAgain", defaultValue: "Not quite — try again") }
        public static var missed: String { String(localized: "practice.missed", defaultValue: "Missed — keep going") }
        public static var flat: String { String(localized: "practice.flat", defaultValue: "a little low") }
        public static var sharp: String { String(localized: "practice.sharp", defaultValue: "a little high") }
        public static var inTune: String { String(localized: "practice.inTune", defaultValue: "in tune") }
        public static func progress(_ played: Int, of total: Int) -> String {
            String(localized: "practice.progress", defaultValue: "Note \(played) of \(total)")
        }
        public static var keyboardHelp: String {
            String(localized: "practice.keyboardHelp", defaultValue: "Click a key to hear it")
        }
    }

    public enum Results {
        public static var title: String { String(localized: "results.title", defaultValue: "Bravo!") }
        public static var titleKeepGoing: String { String(localized: "results.titleKeepGoing", defaultValue: "Well played") }
        public static var accuracy: String { String(localized: "results.accuracy", defaultValue: "accuracy") }
        public static var clean: String { String(localized: "results.clean", defaultValue: "clean") }
        public static var afterMistakes: String { String(localized: "results.afterMistakes", defaultValue: "with slips") }
        public static var missed: String { String(localized: "results.missed", defaultValue: "missed") }
        public static var newBest: String { String(localized: "results.newBest", defaultValue: "New personal best") }
        public static var again: String { String(localized: "results.again", defaultValue: "Play Again") }
        public static var next: String { String(localized: "results.next", defaultValue: "Next Melody") }
        public static var praise3: String { String(localized: "results.praise3", defaultValue: "Beautifully played — every note in its place.") }
        public static var praise2: String { String(localized: "results.praise2", defaultValue: "Very nice. A few more times and it's yours.") }
        public static var praise1: String { String(localized: "results.praise1", defaultValue: "A good start. Try the slower speed to polish it.") }
        public static var praise0: String { String(localized: "results.praise0", defaultValue: "Every pianist starts here. Listen once more and try again.") }
    }

    public enum Mic {
        public static var deniedTitle: String { String(localized: "mic.denied.title", defaultValue: "Fasol can't hear your piano") }
        public static var deniedBody: String {
            String(localized: "mic.denied.body", defaultValue: "Allow microphone access in System Settings so Fasol can check your notes.")
        }
        public static var openSettings: String { String(localized: "mic.openSettings", defaultValue: "Open System Settings") }
        public static var noInput: String { String(localized: "mic.noInput", defaultValue: "No microphone found.") }
    }

    public enum Settings {
        public static var title: String { String(localized: "settings.title", defaultValue: "Settings") }
        public static var sectionPractice: String { String(localized: "settings.section.practice", defaultValue: "Practice") }
        public static var notation: String { String(localized: "settings.notation", defaultValue: "Note names") }
        public static var notationLetters: String { String(localized: "settings.notation.letters", defaultValue: "C D E") }
        public static var notationSolfege: String { String(localized: "settings.notation.solfege", defaultValue: "Do Re Mi") }
        public static var mode: String { String(localized: "settings.mode", defaultValue: "Mode") }
        public static var speed: String { String(localized: "settings.speed", defaultValue: "Speed") }
        public static var showKeyNames: String { String(localized: "settings.showKeyNames", defaultValue: "Show note names on the keyboard") }
        public static var sectionListening: String { String(localized: "settings.section.listening", defaultValue: "Listening") }
        public static var strictness: String { String(localized: "settings.strictness", defaultValue: "Pitch accuracy") }
        public static var strictnessGentle: String { String(localized: "settings.strictness.gentle", defaultValue: "Gentle") }
        public static var strictnessNormal: String { String(localized: "settings.strictness.normal", defaultValue: "Normal") }
        public static var strictnessStrict: String { String(localized: "settings.strictness.strict", defaultValue: "Strict") }
        public static var anyOctave: String { String(localized: "settings.anyOctave", defaultValue: "Accept the right note in any octave") }
        public static var referencePitch: String { String(localized: "settings.referencePitch", defaultValue: "Tuning (A4)") }
        public static var listeningFooter: String {
            String(localized: "settings.listening.footer",
                   defaultValue: "“Gentle” accepts any note that is closer to the right key than to its neighbours — best for home pianos. Any octave helps when a laptop microphone hears the piano an octave off.")
        }
        public static var sectionInterface: String { String(localized: "settings.section.interface", defaultValue: "Interface") }
        public static var appearance: String { String(localized: "settings.appearance", defaultValue: "Appearance") }
        public static var appearanceSystem: String { String(localized: "settings.appearance.system", defaultValue: "Auto") }
        public static var appearanceLight: String { String(localized: "settings.appearance.light", defaultValue: "Light") }
        public static var appearanceDark: String { String(localized: "settings.appearance.dark", defaultValue: "Dark") }
        public static var appLanguage: String { String(localized: "settings.appLanguage", defaultValue: "App language") }
        public static func appLanguageSystem(_ current: String) -> String {
            String(localized: "settings.appLanguage.system", defaultValue: "Automatic (\(current))")
        }
        public static var restartNeeded: String { String(localized: "settings.restartNeeded", defaultValue: "Restart Fasol to switch the language.") }
        public static var restart: String { String(localized: "settings.restart", defaultValue: "Restart Now") }
        public static var sectionProgress: String { String(localized: "settings.section.progress", defaultValue: "Progress") }
        public static var resetProgress: String { String(localized: "settings.resetProgress", defaultValue: "Reset Stars…") }
        public static var resetConfirm: String { String(localized: "settings.resetConfirm", defaultValue: "Reset every melody's stars?") }
        public static var resetConfirmBody: String { String(localized: "settings.resetConfirm.body", defaultValue: "This can't be undone.") }
        public static var reset: String { String(localized: "settings.reset", defaultValue: "Reset") }
        public static var cancel: String { String(localized: "settings.cancel", defaultValue: "Cancel") }
    }
}
