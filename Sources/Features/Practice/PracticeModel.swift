import Foundation
import Observation
import Core
import Platform
import UI

/// Runs practice for one melody: the demo, the count-in, listening to the piano and scoring.
/// The rules (what counts as a hit, the score) live in `Core.PracticeSession`; this model wires them
/// to the microphone, the speakers and the clock.
@MainActor
@Observable
public final class PracticeModel {
    public enum Phase: Equatable {
        case idle
        /// The melody plays through the speakers.
        case demo
        /// Tempo mode: clicks before the first note.
        case countIn(Int)
        case playing
        case finished
    }

    public enum Feedback: Equatable {
        case correct, wrong, missed
    }

    public enum MicProblem: Equatable { case denied, noInput, failed }

    public private(set) var melody: Melody
    public private(set) var phase: Phase = .idle
    public private(set) var session: PracticeSession
    /// The note sounding in the demo (index in `melody.notes`).
    public private(set) var demoIndex: Int?
    /// What the microphone hears right now.
    public private(set) var heard: Pitch?
    /// How far the heard sound is from the target, in cents.
    public private(set) var heardCents: Double?
    public private(set) var feedback: Feedback?
    public private(set) var micProblem: MicProblem?
    public private(set) var lastScore: Score?
    public private(set) var isNewBest = false

    @ObservationIgnored private let synth: PianoSynth
    @ObservationIgnored private let player: MelodyPlayer
    @ObservationIgnored private let listener: MicrophoneListener
    @ObservationIgnored private let progress: ProgressStore
    @ObservationIgnored private let preferences: Preferences
    @ObservationIgnored private var clockTask: Task<Void, Never>?
    @ObservationIgnored private var feedbackTask: Task<Void, Never>?
    /// Ignore the microphone until then (our own hint note is still ringing).
    @ObservationIgnored private var deafUntil = Date.distantPast
    @ObservationIgnored private var silentFrames = 0

    public init(melody: Melody, synth: PianoSynth, listener: MicrophoneListener,
                progress: ProgressStore, preferences: Preferences) {
        self.melody = melody
        self.synth = synth
        self.listener = listener
        self.progress = progress
        self.preferences = preferences
        player = MelodyPlayer(synth: synth)
        session = PracticeSession(melody: melody, mode: preferences.mode, matcher: preferences.matcher)
        listener.onFrame = { [weak self] frame in self?.hear(frame) }
    }

    // MARK: Queries

    public var mode: PracticeSession.Mode { session.mode }
    public var target: Melody.Target? { session.target }
    public var isRunning: Bool { phase == .playing || isCountingIn }
    public var isCountingIn: Bool { if case .countIn = phase { true } else { false } }
    public var playedCount: Int { session.current }
    public var totalCount: Int { session.targets.count }

    /// How each note on the staff is drawn.
    public var marks: [Int: NoteMark] {
        var marks: [Int: NoteMark] = [:]
        for (i, t) in session.targets.enumerated() {
            switch session.outcomes[i] {
            case .clean: marks[t.noteIndex] = .clean
            case .afterMistakes: marks[t.noteIndex] = .slipped
            case .missed: marks[t.noteIndex] = .missed
            case .pending: break
            }
        }
        if phase == .demo, let demoIndex {
            marks[demoIndex] = .playing
        } else if phase != .finished, let t = session.target {
            marks[t.noteIndex] = .current
        }
        return marks
    }

    /// The note to keep in view on the staff.
    public var focus: Int? {
        if phase == .demo { return demoIndex }
        return session.target?.noteIndex ?? melody.notes.indices.last
    }

    /// What the keyboard shows as heard.
    public var heardKey: PianoKeyboard.Heard? {
        guard isRunning, let heard, let frequency = heardFrequency else { return nil }
        let matcher = session.matcher
        if let t = session.target, matcher.matches(frequency, t.pitch) { return .right(heard) }
        if session.current > 0, matcher.matches(frequency, session.targets[session.current - 1].pitch) { return .right(heard) }
        return .wrong(heard)
    }
    @ObservationIgnored private var heardFrequency: Double?

    // MARK: Loading

    /// Switches to another melody (stops whatever is going on).
    public func load(_ melody: Melody) {
        stop()
        self.melody = melody
        reset()
    }

    /// Starts over with the current settings.
    public func reset() {
        session = PracticeSession(melody: melody, mode: preferences.mode, matcher: preferences.matcher)
        phase = .idle
        demoIndex = nil
        lastScore = nil
        isNewBest = false
        feedback = nil
        heard = nil
        heardCents = nil
    }

    // MARK: Demo

    public func toggleDemo() {
        if phase == .demo { stopDemo(); return }
        stop()
        reset()
        phase = .demo
        player.play(melody, speed: preferences.speed, onNote: { [weak self] index in
            self?.demoIndex = index
        }, onFinish: { [weak self] in
            self?.stopDemo()
        })
    }

    private func stopDemo() {
        player.stop()
        demoIndex = nil
        if phase == .demo { phase = .idle }
    }

    /// Plays the note to play next, softly.
    public func hint() {
        guard let pitch = session.target?.pitch ?? session.targets.first?.pitch else { return }
        deafUntil = Date().addingTimeInterval(0.9)
        synth.play(pitch, seconds: 0.7, velocity: 64)
    }

    // MARK: Playing

    /// Space bar: start, or stop.
    public func toggle() {
        if isRunning { stop() } else { start() }
    }

    public func start() {
        stopDemo()
        reset()
        micProblem = nil
        Task {
            do {
                try await listener.start()
            } catch MicrophoneListener.ListenError.denied {
                micProblem = .denied
                phase = .idle
                return
            } catch MicrophoneListener.ListenError.noInput {
                micProblem = .noInput
                phase = .idle
                return
            } catch {
                micProblem = .failed
                phase = .idle
                return
            }
            if session.mode == .tempo { startClock() } else { phase = .playing }
        }
    }

    public func stop() {
        clockTask?.cancel()
        clockTask = nil
        player.stop()
        listener.stop()
        demoIndex = nil
        heard = nil
        heardCents = nil
        if phase != .finished { phase = .idle }
    }

    public func restart() {
        let wasRunning = isRunning
        stop()
        reset()
        if wasRunning { start() }
    }

    /// Tempo mode: a one-bar count-in, then the clock drives the session.
    private func startClock() {
        let secondsPerBeat = 60 / (melody.tempo * preferences.speed)
        let countIn = 4
        let begin = Date()
        clockTask = Task { @MainActor [weak self] in
            var lastClick = -1
            while !Task.isCancelled, let self {
                let beat = Date().timeIntervalSince(begin) / secondsPerBeat - Double(countIn)
                if beat < 0 {
                    let whole = Int(beat.rounded(.down)) + countIn
                    if whole != lastClick {
                        lastClick = whole
                        self.synth.click(accent: whole == 0)
                        self.deafUntil = Date().addingTimeInterval(0.12)
                        self.phase = .countIn(countIn - whole)
                    }
                } else {
                    if self.phase != .playing { self.phase = .playing }
                    self.currentBeat = beat
                    self.apply(self.session.advance(to: beat))
                    if self.phase == .finished { return }
                }
                try? await Task.sleep(for: .milliseconds(30))
            }
        }
    }
    @ObservationIgnored private var currentBeat = 0.0

    // MARK: Listening

    private func hear(_ frame: PitchFrame) {
        guard phase == .playing || isCountingIn else { return }
        guard Date() >= deafUntil else { return }

        if let f = frame.frequency, frame.clarity > 0.6 {
            silentFrames = 0
            heardFrequency = f
            heard = Pitch(frequency: f, a4: preferences.referencePitch)
            if let t = session.target { heardCents = session.matcher.cents(of: f, from: t.pitch) }
        } else {
            silentFrames += 1
            if silentFrames > 6 { heard = nil; heardCents = nil; heardFrequency = nil }
        }
        guard phase == .playing else { return }
        var cleaned = frame
        if frame.clarity <= 0.6 { cleaned.frequency = nil }
        apply(session.hear(cleaned, beat: currentBeat))
    }

    private func apply(_ events: [PracticeSession.Event]) {
        for event in events {
            switch event {
            case .hit: show(.correct)
            case .wrong: show(.wrong)
            case .missed: show(.missed)
            case .finished: finish()
            }
        }
    }

    private func show(_ feedback: Feedback) {
        self.feedback = feedback
        feedbackTask?.cancel()
        feedbackTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.2))
            if !Task.isCancelled { self?.feedback = nil }
        }
    }

    private func finish() {
        clockTask?.cancel()
        clockTask = nil
        listener.stop()
        heard = nil
        heardCents = nil
        let score = session.score
        lastScore = score
        isNewBest = progress.save(score, for: melody.id) && score.stars > 0
        phase = .finished
    }
}
