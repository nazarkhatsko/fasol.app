import Foundation

/// How strictly a note must be in tune to count.
public enum Strictness: String, CaseIterable, Identifiable, Sendable {
    /// Anything that rounds to the right key (±50 cents) — right for any piano.
    case gentle
    /// Within ±35 cents.
    case normal
    /// Within ±20 cents — for well-tuned instruments.
    case strict

    public var id: String { rawValue }

    public var cents: Double {
        switch self {
        case .gentle: 50
        case .normal: 35
        case .strict: 20
        }
    }
}

/// Decides whether a heard frequency is the note the player should be playing.
public struct PitchMatcher: Sendable, Equatable {
    public var toleranceCents: Double
    /// Accept the right note in any octave (laptop microphones often hear a piano an octave off).
    public var anyOctave: Bool
    public var a4: Double

    public init(toleranceCents: Double = 50, anyOctave: Bool = false, a4: Double = 440) {
        self.toleranceCents = toleranceCents
        self.anyOctave = anyOctave
        self.a4 = a4
    }

    /// Cents from the target; with `anyOctave`, measured to the target's nearest octave.
    public func cents(of frequency: Double, from target: Pitch) -> Double {
        var cents = target.cents(of: frequency, a4: a4)
        if anyOctave {
            cents = cents.truncatingRemainder(dividingBy: 1200)
            if cents > 600 { cents -= 1200 } else if cents < -600 { cents += 1200 }
        }
        return cents
    }

    public func matches(_ frequency: Double, _ target: Pitch) -> Bool {
        abs(cents(of: frequency, from: target)) <= toleranceCents
    }
}

/// One practice run through a melody: which note is next, what was hit or missed, the score.
///
/// Two modes:
/// - `wait` — the melody waits for each right note, however long it takes. Wrong notes are counted.
/// - `tempo` — the melody moves on at its tempo; a note not played in time is missed.
///
/// Feed it what the microphone heard with `hear(_:beat:)` and, in tempo mode, the clock with `advance(to:)`.
public struct PracticeSession: Sendable {
    public enum Mode: String, CaseIterable, Identifiable, Sendable {
        case wait, tempo
        public var id: String { rawValue }
    }

    public enum Outcome: Equatable, Sendable {
        case pending
        /// Played right on the first try.
        case clean
        /// Played right after some wrong notes.
        case afterMistakes(Int)
        /// Not played in time (tempo mode).
        case missed

        public var isHit: Bool {
            switch self {
            case .clean, .afterMistakes: true
            case .pending, .missed: false
            }
        }
    }

    public enum Event: Equatable, Sendable {
        case hit(index: Int)
        case wrong(heard: Pitch, index: Int)
        case missed(index: Int)
        case finished
    }

    public let melody: Melody
    public let mode: Mode
    public var matcher: PitchMatcher
    public let targets: [Melody.Target]
    /// How many frames in a row a note must sound before it is judged (filters out the noise of an attack).
    public var holdFrames: Int

    /// The target to play now (== targets.count when finished).
    public private(set) var current = 0
    public private(set) var outcomes: [Outcome]
    private var mistakes: [Int]

    private var candidate: Int?
    private var candidateFrames = 0
    private var judged: Int?

    public init(melody: Melody, mode: Mode, matcher: PitchMatcher = PitchMatcher(), holdFrames: Int = 3) {
        self.melody = melody
        self.mode = mode
        self.matcher = matcher
        self.holdFrames = holdFrames
        targets = melody.targets
        outcomes = Array(repeating: .pending, count: targets.count)
        mistakes = Array(repeating: 0, count: targets.count)
    }

    public var isFinished: Bool { current >= targets.count }
    public var target: Melody.Target? { isFinished ? nil : targets[current] }

    /// Something was heard. `beat` is the position of the clock in tempo mode (ignored in wait mode).
    public mutating func hear(_ frame: PitchFrame, beat: Double = 0) -> [Event] {
        guard !isFinished else { return [] }
        if frame.onset {
            // A new attack: the same key may be judged again (repeated notes like E E E).
            candidate = nil
            candidateFrames = 0
            judged = nil
        }
        guard let frequency = frame.frequency, let heard = Pitch(frequency: frequency, a4: matcher.a4) else {
            candidate = nil
            candidateFrames = 0
            judged = nil
            return []
        }

        if candidate == heard.midi { candidateFrames += 1 } else { candidate = heard.midi; candidateFrames = 1 }
        guard candidateFrames >= holdFrames, judged != heard.midi else { return [] }

        if mode == .tempo, let t = target, beat < t.start - Self.earlyBeats {
            return [] // too early for the next note: wait for its moment
        }
        judged = heard.midi

        let t = targets[current]
        if matcher.matches(frequency, t.pitch) {
            outcomes[current] = mistakes[current] == 0 ? .clean : .afterMistakes(mistakes[current])
            var events: [Event] = [.hit(index: current)]
            current += 1
            if isFinished { events.append(.finished) }
            return events
        }
        // A held right note of the previous target (a legato player) is not a mistake.
        if current > 0, matcher.matches(frequency, targets[current - 1].pitch) { return [] }
        mistakes[current] += 1
        return [.wrong(heard: heard, index: current)]
    }

    /// Tempo mode: the clock moved on. Notes whose time has passed are missed.
    public mutating func advance(to beat: Double) -> [Event] {
        guard mode == .tempo else { return [] }
        var events: [Event] = []
        while let t = target, beat > t.start + max(t.beats, 1) * 0.9 + Self.lateBeats {
            outcomes[current] = .missed
            events.append(.missed(index: current))
            current += 1
            judged = nil
        }
        if !events.isEmpty, isFinished { events.append(.finished) }
        return events
    }

    /// Tempo mode allows a note half a beat early and a quarter beat late.
    static let earlyBeats = 0.5
    static let lateBeats = 0.25

    public var score: Score { Score(outcomes: outcomes) }
}

/// How well a run went.
public struct Score: Equatable, Sendable {
    public var total: Int
    public var clean: Int
    public var afterMistakes: Int
    public var missed: Int

    public init(outcomes: [PracticeSession.Outcome]) {
        total = outcomes.count
        clean = outcomes.filter { $0 == .clean }.count
        afterMistakes = outcomes.filter { if case .afterMistakes = $0 { true } else { false } }.count
        missed = outcomes.filter { $0 == .missed }.count
    }

    /// 0…1: a clean note counts fully, a note found after mistakes counts half.
    public var accuracy: Double {
        total == 0 ? 0 : (Double(clean) + Double(afterMistakes) * 0.5) / Double(total)
    }

    /// 0–3 stars.
    public var stars: Int {
        switch accuracy {
        case 0.95...: 3
        case 0.8..<0.95: 2
        case 0.5..<0.8: 1
        default: 0
        }
    }
}
