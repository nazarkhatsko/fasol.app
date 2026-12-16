import Foundation

/// The melodies that ship with Fasol — public-domain tunes, from the first scale to Beethoven.
/// Scores use the compact notation of `Melody.parse` (a note without an octave keeps the previous one).
public enum MelodyLibrary {
    public static let all: [Melody] = entries.map { entry in
        // The scores are checked by the unit tests, so a typo fails `swift test`, not the app.
        (try? Melody(id: entry.id, title: entry.title, composer: entry.composer,
                     level: entry.level, tempo: entry.tempo, score: entry.score))
            ?? Melody(id: entry.id, title: entry.title, composer: entry.composer, level: entry.level, tempo: entry.tempo, notes: [])
    }

    public static func melody(id: String) -> Melody? { all.first { $0.id == id } }

    /// Melodies of one level, in library order.
    public static func melodies(level: Level) -> [Melody] { all.filter { $0.level == level } }

    struct Entry {
        var id: String
        var title: String
        var composer: String
        var level: Level
        var tempo: Double
        var score: String
    }

    static let entries: [Entry] = [
        Entry(id: "c-major-scale", title: "C Major Scale", composer: "Exercise", level: .beginner, tempo: 72,
              score: "C4 D E F | G A B C5:2 | C5 B4 A G | F E D C:2"),
        Entry(id: "five-fingers", title: "Five Fingers", composer: "Exercise", level: .beginner, tempo: 80,
              score: "C4 D E F | G:2 r:2 | G4 F E D | C:2 r:2 | C4 E G E | C:4"),
        Entry(id: "mary-lamb", title: "Mary Had a Little Lamb", composer: "Traditional", level: .beginner, tempo: 100,
              score: "E4 D C D | E E E:2 | D D D:2 | E G G:2 | E D C D | E E E E | D D E D | C:4"),
        Entry(id: "twinkle", title: "Twinkle, Twinkle, Little Star", composer: "Traditional", level: .beginner, tempo: 92,
              score: """
              C4 C G G | A A G:2 | F F E E | D D C:2 |
              G4 G F F | E E D:2 | G G F F | E E D:2 |
              C4 C G G | A A G:2 | F F E E | D D C:2
              """),
        Entry(id: "frere-jacques", title: "Frère Jacques", composer: "Traditional", level: .easy, tempo: 100,
              score: """
              C4 D E C | C D E C | E F G:2 | E F G:2 |
              G4:0.5 A:0.5 G:0.5 F:0.5 E C | G:0.5 A:0.5 G:0.5 F:0.5 E C |
              C4 G3 C4:2 | C4 G3 C4:2
              """),
        Entry(id: "ode-to-joy", title: "Ode to Joy", composer: "Ludwig van Beethoven", level: .easy, tempo: 100,
              score: """
              E4 E F G | G F E D | C C D E | E:1.5 D:0.5 D:2 |
              E4 E F G | G F E D | C C D E | D:1.5 C:0.5 C:2
              """),
        Entry(id: "lullaby", title: "Lullaby", composer: "Johannes Brahms", level: .easy, tempo: 84,
              score: """
              E4:0.5 E:0.5 G:2 | E:0.5 E:0.5 G:2 | E:0.5 G:0.5 C5 B4:1.5 | A4:0.5 A G |
              D4:0.5 E:0.5 F D | D:0.5 E:0.5 F:2 | D:0.5 F:0.5 B4 A G B C5:2
              """),
        Entry(id: "shchedryk", title: "Shchedryk", composer: "Mykola Leontovych", level: .easy, tempo: 104,
              score: """
              Bb4 A:0.5 Bb:0.5 G | Bb4 A:0.5 Bb:0.5 G | Bb4 A:0.5 Bb:0.5 G | Bb4 A:0.5 Bb:0.5 G |
              D5 C:0.5 D:0.5 Bb4 | D5 C:0.5 D:0.5 Bb4 | Bb4 A:0.5 Bb:0.5 G | Bb4 A:0.5 Bb:0.5 G:3
              """),
        Entry(id: "jingle-bells", title: "Jingle Bells", composer: "James Lord Pierpont", level: .intermediate, tempo: 120,
              score: """
              E4 E E:2 | E E E:2 | E G C D | E:4 |
              F4 F F:1.5 F:0.5 | F E E E:0.5 E:0.5 | E D D E | D:2 G:2 |
              E4 E E:2 | E E E:2 | E G C D | E:4 |
              F4 F F F | F E E E:0.5 E:0.5 | G G F D | C:4
              """),
        Entry(id: "happy-birthday", title: "Happy Birthday", composer: "Patty & Mildred Hill", level: .intermediate, tempo: 96,
              score: """
              G3:0.75 G:0.25 A G C4 B3:2 | G3:0.75 G:0.25 A G D4 C:2 |
              G3:0.75 G:0.25 G4 E C B3 A:2 | F4:0.75 F:0.25 E C D C:2
              """),
        Entry(id: "fur-elise", title: "Für Elise", composer: "Ludwig van Beethoven", level: .intermediate, tempo: 72,
              score: """
              E5:0.5 D#:0.5 | E:0.5 D#:0.5 E:0.5 B4:0.5 D5:0.5 C:0.5 | A4:1.5 C4:0.5 E:0.5 A:0.5 | B4:1.5 E4:0.5 G#:0.5 B:0.5 |
              C5:1.5 E4:0.5 E5:0.5 D#:0.5 | E:0.5 D#:0.5 E:0.5 B4:0.5 D5:0.5 C:0.5 | A4:1.5 C4:0.5 E:0.5 A:0.5 |
              B4:1.5 E4:0.5 C5:0.5 B4:0.5 | A4:2
              """),
    ]
}
