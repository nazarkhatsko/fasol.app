import AVFoundation
import AppKit
import Observation
import Core

/// Listens to the microphone and reports the pitch it hears, about 25 times a second.
@MainActor
@Observable
public final class MicrophoneListener {
    public enum Permission: Sendable { case undetermined, granted, denied }

    public enum ListenError: Error { case denied, noInput, engine(Error) }

    public private(set) var permission: Permission = MicrophoneListener.currentPermission
    public private(set) var isListening = false
    /// The latest loudness, 0…1 (for a level meter).
    public private(set) var level: Double = 0

    /// Every analysed frame, on the main actor.
    @ObservationIgnored public var onFrame: (@MainActor (PitchFrame) -> Void)?

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var analyzer: PitchAnalyzer?

    public init() {}

    public static var currentPermission: Permission {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: .granted
        case .notDetermined: .undetermined
        default: .denied
        }
    }

    /// Asks for microphone access once; returns whether it is granted.
    public func requestPermission() async -> Bool {
        if Self.currentPermission == .undetermined {
            _ = await AVCaptureDevice.requestAccess(for: .audio)
        }
        permission = Self.currentPermission
        return permission == .granted
    }

    public func start() async throws {
        guard !isListening else { return }
        guard await requestPermission() else { throw ListenError.denied }

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw ListenError.noInput }

        let analyzer = PitchAnalyzer(sampleRate: format.sampleRate) { [weak self] frame in
            Task { @MainActor in
                guard let self, self.isListening else { return }
                self.level = frame.level
                self.onFrame?(frame)
            }
        }
        self.analyzer = analyzer
        Self.installTap(on: input, format: format, analyzer: analyzer)
        do {
            engine.prepare()
            try engine.start()
            isListening = true
        } catch {
            input.removeTap(onBus: 0)
            throw ListenError.engine(error)
        }
    }

    public func stop() {
        guard isListening else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        analyzer = nil
        isListening = false
        level = 0
    }

    /// Opens System Settings → Privacy & Security → Microphone.
    public static func openPrivacySettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")!)
    }

    /// Not on the main actor: the tap runs on the audio thread.
    private nonisolated static func installTap(on input: AVAudioInputNode, format: AVAudioFormat, analyzer: PitchAnalyzer) {
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            analyzer.append(buffer)
        }
    }
}

/// Collects microphone samples into overlapping windows and runs the pitch detector off the audio thread.
final class PitchAnalyzer: @unchecked Sendable {
    private let detector: PitchDetector
    private let window: Int
    private let hop: Int
    private let queue = DispatchQueue(label: "fasol.pitch", qos: .userInteractive)
    private let output: @Sendable (PitchFrame) -> Void
    // Touched only on `queue`.
    private var samples: [Float] = []
    private var onsets = OnsetDetector()

    init(sampleRate: Double, output: @escaping @Sendable (PitchFrame) -> Void) {
        detector = PitchDetector(sampleRate: sampleRate)
        // ~2 periods of the lowest note, rounded up to a power of two: 2048 at 44.1/48 kHz.
        var size = 1024
        while size < detector.preferredWindow { size *= 2 }
        window = size
        hop = Int(sampleRate / 25)
        self.output = output
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        guard let channels = buffer.floatChannelData else { return }
        let count = Int(buffer.frameLength)
        let channelCount = Int(buffer.format.channelCount)
        // Mix down to mono.
        var mono = [Float](repeating: 0, count: count)
        for c in 0..<channelCount {
            let data = channels[c]
            for i in 0..<count { mono[i] += data[i] }
        }
        if channelCount > 1 {
            let scale = 1 / Float(channelCount)
            for i in 0..<count { mono[i] *= scale }
        }
        queue.async { [self] in process(mono) }
    }

    private func process(_ new: [Float]) {
        samples.append(contentsOf: new)
        while samples.count >= window {
            var frame = detector.detect(Array(samples.prefix(window)))
            frame.onset = onsets.process(level: frame.level)
            output(frame)
            samples.removeFirst(min(hop, samples.count))
        }
    }
}
