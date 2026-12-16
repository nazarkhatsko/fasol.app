import Foundation

/// How note names are written: "C D E" or "Do Re Mi".
public enum Notation: String, CaseIterable, Identifiable, Sendable {
    case letters, solfege
    public var id: String { rawValue }
}

/// A piano key, identified by its MIDI number (60 = middle C, 69 = A4).
public struct Pitch: Hashable, Comparable, Codable, Sendable {
    public let midi: Int

    public init(midi: Int) { self.midi = midi }

    public static let middleC = Pitch(midi: 60)
    public static let a4 = Pitch(midi: 69)

    public static func < (a: Pitch, b: Pitch) -> Bool { a.midi < b.midi }

    // MARK: Names

    /// 0 = C … 11 = B.
    public var pitchClass: Int { ((midi % 12) + 12) % 12 }
    /// Scientific octave: middle C is C4.
    public var octave: Int { Int((Double(midi) / 12).rounded(.down)) - 1 }
    /// A black key (C♯, D♯, F♯, G♯, A♯).
    public var isBlack: Bool { [1, 3, 6, 8, 10].contains(pitchClass) }

    /// 0 = C … 6 = B: the white key this note is written on (sharps use the key below, flats the one above).
    public func step(flat: Bool = false) -> Int {
        let sharpSteps = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6]
        let flatSteps = [0, 1, 1, 2, 2, 3, 4, 4, 5, 5, 6, 6]
        return (flat ? flatSteps : sharpSteps)[pitchClass]
    }

    /// Lines-and-spaces position: C4 = 28, D4 = 29 … (7 per octave). Used to place notes on the staff.
    public func diatonicIndex(flat: Bool = false) -> Int { octave * 7 + step(flat: flat) }

    /// "♯", "♭" or "".
    public func accidental(flat: Bool = false) -> String {
        guard isBlack else { return "" }
        return flat ? "♭" : "♯"
    }

    public static let letters = ["C", "D", "E", "F", "G", "A", "B"]
    public static let solfege = ["Do", "Re", "Mi", "Fa", "Sol", "La", "Si"]

    /// "C", "F♯", "Do", "Fa♯" — without the octave.
    public func name(_ notation: Notation = .letters, flat: Bool = false, solfegeNames: [String] = Pitch.solfege) -> String {
        let names = notation == .letters ? Self.letters : solfegeNames
        return names[step(flat: flat)] + accidental(flat: flat)
    }

    /// "C4", "F♯3".
    public func fullName(flat: Bool = false) -> String { name(.letters, flat: flat) + "\(octave)" }

    // MARK: Frequency

    /// Equal temperament, tuned to `a4` (440 Hz by default).
    public func frequency(a4: Double = 440) -> Double {
        a4 * pow(2, Double(midi - 69) / 12)
    }

    /// The nearest key to a frequency.
    public init?(frequency: Double, a4: Double = 440) {
        guard frequency > 0, frequency.isFinite else { return nil }
        midi = Int((69 + 12 * log2(frequency / a4)).rounded())
    }

    /// How far a frequency is from this note, in cents (100 cents = one semitone).
    public func cents(of frequency: Double, a4: Double = 440) -> Double {
        1200 * log2(frequency / self.frequency(a4: a4))
    }

    // MARK: Parsing

    /// Parses "C4", "F#3", "Bb4", "E♭5". Returns the pitch and whether it was spelled with a flat.
    public static func parse(_ text: String) -> (pitch: Pitch, flat: Bool)? {
        var chars = Array(text.trimmingCharacters(in: .whitespaces))
        guard let letter = chars.first.map(String.init)?.uppercased(),
              let step = letters.firstIndex(of: letter) else { return nil }
        chars.removeFirst()
        let naturals = [0, 2, 4, 5, 7, 9, 11]
        var semitone = naturals[step]
        var flat = false
        while let c = chars.first, "#♯b♭".contains(c) {
            if c == "#" || c == "♯" { semitone += 1 } else { semitone -= 1; flat = true }
            chars.removeFirst()
        }
        guard let octave = Int(String(chars)) else { return nil }
        return (Pitch(midi: (octave + 1) * 12 + semitone), flat)
    }
}
