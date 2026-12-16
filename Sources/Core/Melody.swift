import Foundation

/// One note (or a rest) of a melody.
public struct MelodyNote: Hashable, Codable, Sendable {
    /// nil is a rest.
    public var pitch: Pitch?
    /// Length in beats (quarter notes): 1 = quarter, 0.5 = eighth, 2 = half.
    public var beats: Double
    /// Written with a flat (B♭) rather than a sharp (A♯).
    public var flat: Bool

    public init(_ pitch: Pitch?, beats: Double = 1, flat: Bool = false) {
        self.pitch = pitch
        self.beats = beats
        self.flat = flat
    }

    public var isRest: Bool { pitch == nil }
}

/// How hard a melody is.
public enum Level: Int, CaseIterable, Identifiable, Comparable, Codable, Sendable {
    case beginner = 1, easy, intermediate
    public var id: Int { rawValue }
    public static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
}

/// A melody from the library.
public struct Melody: Identifiable, Hashable, Codable, Sendable {
    public var id: String
    public var title: String
    public var composer: String
    public var level: Level
    /// Beats per minute at normal speed.
    public var tempo: Double
    public var notes: [MelodyNote]

    public init(id: String, title: String, composer: String, level: Level, tempo: Double, notes: [MelodyNote]) {
        self.id = id
        self.title = title
        self.composer = composer
        self.level = level
        self.tempo = tempo
        self.notes = notes
    }

    /// Builds a melody from compact text: `"E4 D4 C4:2 r:1 | G4:0.5 G#4:0.5"`.
    /// Each token is a note (`C4`, `F#3`, `Bb4`) or `r` for a rest, with an optional `:beats` (default 1).
    /// Bar lines `|` are ignored. A note without an octave repeats the previous octave.
    public init(id: String, title: String, composer: String, level: Level, tempo: Double, score: String) throws {
        self.init(id: id, title: title, composer: composer, level: level, tempo: tempo,
                  notes: try Melody.parse(score))
    }

    public enum ParseError: Error, Equatable {
        case badToken(String)
    }

    public static func parse(_ score: String) throws -> [MelodyNote] {
        var notes: [MelodyNote] = []
        var lastOctave = 4
        for token in score.split(whereSeparator: { $0.isWhitespace }) where token != "|" {
            let parts = token.split(separator: ":", maxSplits: 1).map(String.init)
            var beats = 1.0
            if parts.count == 2 {
                guard let b = Double(parts[1]), b > 0 else { throw ParseError.badToken(String(token)) }
                beats = b
            }
            let name = parts[0]
            if name.lowercased() == "r" {
                notes.append(MelodyNote(nil, beats: beats))
                continue
            }
            let withOctave = name.last?.isNumber == true ? name : name + "\(lastOctave)"
            guard let (pitch, flat) = Pitch.parse(withOctave) else { throw ParseError.badToken(String(token)) }
            lastOctave = Int(String(withOctave.drop(while: { !$0.isNumber && $0 != "-" }))) ?? lastOctave
            notes.append(MelodyNote(pitch, beats: beats, flat: flat))
        }
        return notes
    }

    // MARK: Queries

    /// Notes to play (rests skipped), each with its start in beats.
    public var targets: [Target] {
        var result: [Target] = []
        var beat = 0.0
        for (i, note) in notes.enumerated() {
            if let pitch = note.pitch {
                result.append(Target(noteIndex: i, pitch: pitch, flat: note.flat, start: beat, beats: note.beats))
            }
            beat += note.beats
        }
        return result
    }

    public var totalBeats: Double { notes.reduce(0) { $0 + $1.beats } }

    /// Seconds at a given speed (1 = normal).
    public func duration(speed: Double = 1) -> Double { totalBeats * 60 / (tempo * speed) }

    public var lowest: Pitch? { notes.compactMap(\.pitch).min() }
    public var highest: Pitch? { notes.compactMap(\.pitch).max() }

    /// A note the player has to hit.
    public struct Target: Hashable, Sendable {
        /// Position in `notes`.
        public var noteIndex: Int
        public var pitch: Pitch
        public var flat: Bool
        /// Start, in beats from the beginning.
        public var start: Double
        public var beats: Double
        public var end: Double { start + beats }
    }
}
