import AVFoundation
import Core

/// A piano that plays through the speakers: an AVAudioUnitSampler with the Mac's built-in
/// General MIDI sound bank (Acoustic Grand Piano). Falls back to the sampler's default tone.
@MainActor
public final class PianoSynth {
    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private var loaded = false

    /// The General MIDI sound bank every Mac ships with.
    private static let soundBank = URL(fileURLWithPath:
        "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls")

    public init() {
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
        engine.mainMixerNode.outputVolume = 0.9
    }

    /// Starts the audio engine and loads the piano (on first use, so launching stays quiet and fast).
    private func prepare() {
        if !loaded {
            loaded = true
            try? sampler.loadSoundBankInstrument(at: Self.soundBank, program: 0,
                                                 bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                                                 bankLSB: UInt8(kAUSampler_DefaultBankLSB))
        }
        if !engine.isRunning { try? engine.start() }
    }

    public func noteOn(_ pitch: Pitch, velocity: UInt8 = 80) {
        prepare()
        sampler.startNote(UInt8(clamping: pitch.midi), withVelocity: velocity, onChannel: 0)
    }

    public func noteOff(_ pitch: Pitch) {
        sampler.stopNote(UInt8(clamping: pitch.midi), onChannel: 0)
    }

    /// Plays one note for a while.
    public func play(_ pitch: Pitch, seconds: Double = 0.6, velocity: UInt8 = 80) {
        noteOn(pitch, velocity: velocity)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            self?.noteOff(pitch)
        }
    }

    /// A soft, short click for the count-in.
    public func click(accent: Bool) {
        play(Pitch(midi: accent ? 96 : 91), seconds: 0.08, velocity: accent ? 70 : 45)
    }

    public func stopAll() {
        for note in 0...127 { sampler.stopNote(UInt8(note), onChannel: 0) }
    }
}

/// Plays a melody on the piano, reporting which note is sounding.
@MainActor
public final class MelodyPlayer {
    private let synth: PianoSynth
    private var task: Task<Void, Never>?

    public init(synth: PianoSynth) {
        self.synth = synth
    }

    public var isPlaying: Bool { task != nil }

    /// - Parameters:
    ///   - from: index in `melody.notes` to start at.
    ///   - onNote: called as each note starts (with its index in `melody.notes`).
    ///   - onFinish: called when the melody ends on its own (not when stopped).
    public func play(_ melody: Melody, speed: Double, from start: Int = 0,
                     onNote: @escaping @MainActor (Int) -> Void, onFinish: @escaping @MainActor () -> Void) {
        stop()
        let secondsPerBeat = 60 / (melody.tempo * speed)
        task = Task { @MainActor [weak self, synth] in
            let clock = ContinuousClock()
            var deadline = clock.now
            for index in melody.notes.indices.dropFirst(start) {
                let note = melody.notes[index]
                onNote(index)
                let length = note.beats * secondsPerBeat
                if let pitch = note.pitch {
                    synth.noteOn(pitch, velocity: 78)
                    // Release a little early so repeated notes are heard as separate strikes.
                    let release = deadline.advanced(by: .seconds(length * 0.92))
                    try? await Task.sleep(until: release, clock: clock)
                    synth.noteOff(pitch)
                }
                deadline = deadline.advanced(by: .seconds(length))
                try? await Task.sleep(until: deadline, clock: clock)
                if Task.isCancelled { return }
            }
            self?.task = nil
            onFinish()
        }
    }

    public func stop() {
        task?.cancel()
        task = nil
        synth.stopAll()
    }
}
