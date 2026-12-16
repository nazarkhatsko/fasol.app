import Foundation
import Testing
@testable import Core

// MARK: - Helpers

private func tempDirectory() -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("fasol-tests-\(UUID().uuidString)")
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

/// A piano-like tone: a fundamental with decaying harmonics.
private func tone(_ frequency: Double, sampleRate: Double = 44_100, count: Int = 2048,
                  harmonics: [Double] = [1], amplitude: Float = 0.3) -> [Float] {
    (0..<count).map { i in
        let t = Double(i) / sampleRate
        var v = 0.0
        for (h, weight) in harmonics.enumerated() {
            v += weight * sin(2 * .pi * frequency * Double(h + 1) * t)
        }
        return Float(v) * amplitude / Float(harmonics.reduce(0, +))
    }
}

private func frame(_ name: String, onset: Bool = false) -> PitchFrame {
    PitchFrame(frequency: Pitch.parse(name)!.pitch.frequency(), clarity: 1, level: 0.2, onset: onset)
}

// MARK: - Pitch

@Suite struct PitchTests {
    @Test func namesAndOctaves() {
        #expect(Pitch.middleC.fullName() == "C4")
        #expect(Pitch.a4.fullName() == "A4")
        #expect(Pitch(midi: 61).fullName() == "C♯4")
        #expect(Pitch(midi: 70).fullName(flat: true) == "B♭4")
        #expect(Pitch(midi: 59).octave == 3)
        #expect(Pitch(midi: 64).name(.solfege) == "Mi")
        #expect(Pitch(midi: 67).name(.solfege) == "Sol")
    }

    @Test func frequencies() {
        #expect(abs(Pitch.a4.frequency() - 440) < 0.001)
        #expect(abs(Pitch.middleC.frequency() - 261.6256) < 0.001)
        #expect(Pitch(frequency: 262) == .middleC)
        #expect(Pitch(frequency: 452) == .a4)    // +47 cents still rounds to A
        #expect(Pitch(frequency: 0) == nil)
        #expect(abs(Pitch.a4.cents(of: 880) - 1200) < 0.001)
    }

    @Test func parsing() {
        #expect(Pitch.parse("C4")?.pitch.midi == 60)
        #expect(Pitch.parse("F#3")?.pitch.midi == 54)
        #expect(Pitch.parse("Bb4")?.pitch.midi == 70)
        #expect(Pitch.parse("Bb4")?.flat == true)
        #expect(Pitch.parse("E♭5")?.pitch.midi == 75)
        #expect(Pitch.parse("H4") == nil)
        #expect(Pitch.parse("C") == nil)
    }

    @Test func staffPositions() {
        #expect(Pitch.middleC.diatonicIndex() == 28)
        #expect(Pitch(midi: 64).diatonicIndex() == 30)                 // E4: bottom staff line
        #expect(Pitch(midi: 61).diatonicIndex() == 28)                 // C♯ sits on C
        #expect(Pitch(midi: 61).diatonicIndex(flat: true) == 29)       // D♭ sits on D
    }
}

// MARK: - Melodies

@Suite struct MelodyTests {
    @Test func parsesCompactScore() throws {
        let notes = try Melody.parse("E4 D C:2 | r:0.5 G3:0.5 A")
        #expect(notes.count == 6)
        #expect(notes[1].pitch?.midi == 62)
        #expect(notes[2].beats == 2)
        #expect(notes[3].isRest)
        #expect(notes[4].pitch?.midi == 55)
        #expect(notes[5].pitch?.midi == 57)     // octave carried over from G3
    }

    @Test func rejectsBadTokens() {
        #expect(throws: Melody.ParseError.badToken("X4")) { try Melody.parse("C4 X4") }
        #expect(throws: Melody.ParseError.badToken("C4:0")) { try Melody.parse("C4:0") }
    }

    @Test func targetsSkipRests() throws {
        let melody = try Melody(id: "t", title: "t", composer: "", level: .beginner, tempo: 60, score: "C4 r D:2 E")
        #expect(melody.targets.map(\.pitch.midi) == [60, 62, 64])
        #expect(melody.targets.map(\.start) == [0, 2, 4])
        #expect(melody.totalBeats == 5)
        #expect(melody.duration() == 5)
        #expect(melody.duration(speed: 0.5) == 10)
    }

    @Test func everyLibraryScoreParses() throws {
        for entry in MelodyLibrary.entries {
            let notes = try Melody.parse(entry.score)
            #expect(notes.count >= 8, "\(entry.id)")
            let range = notes.compactMap(\.pitch?.midi)
            #expect(range.allSatisfy { (48...84).contains($0) }, "\(entry.id) leaves the learner's range")
        }
        #expect(Set(MelodyLibrary.all.map(\.id)).count == MelodyLibrary.all.count)
    }

    @Test func knownMelodies() {
        let ode = MelodyLibrary.melody(id: "ode-to-joy")!
        #expect(ode.notes.prefix(4).compactMap { $0.pitch?.fullName() } == ["E4", "E4", "F4", "G4"])
        let shchedryk = MelodyLibrary.melody(id: "shchedryk")!
        #expect(shchedryk.notes[0].flat)
        #expect(shchedryk.notes[0].pitch?.fullName(flat: true) == "B♭4")
    }
}

// MARK: - Pitch detection

@Suite struct PitchDetectorTests {
    let detector = PitchDetector(sampleRate: 44_100)

    @Test(arguments: [110.0, 196.0, 261.63, 440.0, 659.26, 1046.5])
    func pureTones(frequency: Double) throws {
        let result = detector.detect(tone(frequency))
        let found = try #require(result.frequency)
        #expect(abs(1200 * log2(found / frequency)) < 5)
        #expect(result.clarity > 0.8)
    }

    @Test func pianoLikeToneFindsFundamental() throws {
        // Strong second harmonic — the classic octave trap.
        let found = try #require(detector.detect(tone(220, harmonics: [1, 0.9, 0.5, 0.3])).frequency)
        #expect(Pitch(frequency: found) == Pitch(midi: 57))
    }

    @Test func silenceAndNoise() {
        #expect(detector.detect([Float](repeating: 0, count: 2048)).frequency == nil)
        var rng = SystemRandomNumberGenerator()
        let noise = (0..<2048).map { _ in Float.random(in: -0.3...0.3, using: &rng) }
        #expect(detector.detect(noise).frequency == nil)
    }

    @Test func onsets() {
        var onset = OnsetDetector()
        let levels = [0.2, 0.18, 0.15, 0.4, 0.005]
        let detected = levels.map { onset.process(level: $0) }
        // first strike, decaying, decaying, struck again, quiet
        #expect(detected == [true, false, false, true, false])
    }
}

// MARK: - Practice

@Suite struct PracticeSessionTests {
    let melody = try! Melody(id: "t", title: "t", composer: "", level: .beginner, tempo: 60, score: "C4 E4 E4 G4")

    private func feed(_ session: inout PracticeSession, _ f: PitchFrame, times: Int = 3, beat: Double = 0) -> [PracticeSession.Event] {
        (0..<times).flatMap { i in
            var copy = f
            copy.onset = f.onset && i == 0
            return session.hear(copy, beat: beat)
        }
    }

    @Test func waitModeHitsAndMistakes() {
        var session = PracticeSession(melody: melody, mode: .wait)
        #expect(feed(&session, frame("C4", onset: true)) == [.hit(index: 0)])
        #expect(session.current == 1)
        #expect(feed(&session, frame("D4", onset: true)) == [.wrong(heard: Pitch(midi: 62), index: 1)])
        #expect(feed(&session, frame("E4", onset: true)) == [.hit(index: 1)])
        #expect(session.outcomes[1] == .afterMistakes(1))
    }

    @Test func repeatedNoteNeedsANewStrike() {
        var session = PracticeSession(melody: melody, mode: .wait)
        _ = feed(&session, frame("C4", onset: true))
        #expect(feed(&session, frame("E4", onset: true)) == [.hit(index: 1)])
        #expect(feed(&session, frame("E4"), times: 10).isEmpty)          // still the same sustained key
        #expect(feed(&session, frame("E4", onset: true)) == [.hit(index: 2)])
        #expect(feed(&session, frame("G4", onset: true)) == [.hit(index: 3), .finished])
        #expect(session.isFinished)
        #expect(session.score.stars == 3)
    }

    @Test func shortBlipsAreIgnored() {
        var session = PracticeSession(melody: melody, mode: .wait)
        #expect(feed(&session, frame("D4", onset: true), times: 2).isEmpty)
        #expect(session.outcomes[0] == .pending)
    }

    @Test func anyOctave() {
        var strict = PracticeSession(melody: melody, mode: .wait, matcher: PitchMatcher(anyOctave: false))
        #expect(feed(&strict, frame("C5", onset: true)) == [.wrong(heard: Pitch(midi: 72), index: 0)])
        var relaxed = PracticeSession(melody: melody, mode: .wait, matcher: PitchMatcher(anyOctave: true))
        #expect(feed(&relaxed, frame("C5", onset: true)) == [.hit(index: 0)])
    }

    @Test func tempoModeMissesLateNotes() {
        var session = PracticeSession(melody: melody, mode: .tempo)
        #expect(feed(&session, frame("C4", onset: true), beat: 0.1) == [.hit(index: 0)])
        #expect(session.advance(to: 1.5).isEmpty)
        #expect(session.advance(to: 2.2) == [.missed(index: 1)])
        // Too early for G4 (starts at beat 3)
        #expect(feed(&session, frame("E4", onset: true), beat: 2.3) == [.hit(index: 2)])
        #expect(feed(&session, frame("G4", onset: true), beat: 2.0).isEmpty)
        #expect(session.advance(to: 9) == [.missed(index: 3), .finished])
        #expect(session.score.missed == 2)
        #expect(session.score.stars == 1)
    }

    @Test func scoring() {
        let score = Score(outcomes: [.clean, .clean, .afterMistakes(2), .missed])
        #expect(score.accuracy == 0.625)
        #expect(score.stars == 1)
        #expect(Score(outcomes: Array(repeating: .clean, count: 20)).stars == 3)
        #expect(Score(outcomes: []).accuracy == 0)
    }
}

// MARK: - Storage

@Suite @MainActor struct StorageTests {
    @Test func progressKeepsTheBest() {
        let dir = tempDirectory()
        let store = ProgressStore(directory: dir)
        #expect(store.save(Score(outcomes: [.clean, .missed]), for: "a"))
        #expect(store.save(Score(outcomes: [.clean, .clean]), for: "a"))
        #expect(!store.save(Score(outcomes: [.missed, .missed]), for: "a"))
        #expect(store.record(for: "a")?.plays == 3)
        #expect(store.stars(for: "a") == 3)

        let reloaded = ProgressStore(directory: dir)
        #expect(reloaded.record(for: "a")?.bestAccuracy == 1)
        #expect(reloaded.totalStars == 3)
    }

    @Test func preferencesDefaultsAndPersistence() {
        let suite = "fasol-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        let prefs = Preferences(defaults: defaults)
        #expect(prefs.notation == .solfege)
        #expect(prefs.mode == .wait)
        #expect(prefs.speed == 1)
        #expect(prefs.referencePitch == 440)
        prefs.mode = .tempo
        prefs.speed = 0.75
        let again = Preferences(defaults: defaults)
        #expect(again.mode == .tempo)
        #expect(again.speed == 0.75)
        defaults.removePersistentDomain(forName: suite)
    }
}
