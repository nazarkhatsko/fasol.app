import Foundation

/// What the microphone heard in one short slice of sound.
public struct PitchFrame: Equatable, Sendable {
    /// Fundamental frequency in Hz, nil when there is no clear note (silence, noise).
    public var frequency: Double?
    /// How periodic the sound was: 1 is a pure tone, 0 is noise.
    public var clarity: Double
    /// Loudness (root mean square of the samples, 0…1).
    public var level: Double
    /// A new key was struck (the sound got suddenly louder).
    public var onset: Bool

    public init(frequency: Double?, clarity: Double, level: Double, onset: Bool = false) {
        self.frequency = frequency
        self.clarity = clarity
        self.level = level
        self.onset = onset
    }

    public static let silence = PitchFrame(frequency: nil, clarity: 0, level: 0)
}

/// Finds the pitch of a monophonic sound with the YIN algorithm
/// (de Cheveigné & Kawahara, 2002): a cumulative-mean-normalized difference function,
/// an absolute threshold and parabolic interpolation. Pure Swift, no audio frameworks.
public struct PitchDetector: Sendable {
    public var sampleRate: Double
    /// The range of a piano a learner is likely to use: about A1 … C7.
    public var minFrequency: Double
    public var maxFrequency: Double
    /// YIN's absolute threshold: lower is stricter.
    public var threshold: Double
    /// Quieter than this is silence.
    public var noiseGate: Double

    public init(sampleRate: Double, minFrequency: Double = 55, maxFrequency: Double = 2100,
                threshold: Double = 0.15, noiseGate: Double = 0.006) {
        self.sampleRate = sampleRate
        self.minFrequency = minFrequency
        self.maxFrequency = maxFrequency
        self.threshold = threshold
        self.noiseGate = noiseGate
    }

    /// The number of samples needed to detect `minFrequency` (two periods).
    public var preferredWindow: Int { Int(sampleRate / minFrequency) * 2 }

    public func detect(_ samples: [Float]) -> PitchFrame {
        let level = Self.rms(samples)
        guard level >= noiseGate else { return PitchFrame(frequency: nil, clarity: 0, level: level) }

        let tauMin = max(2, Int(sampleRate / maxFrequency))
        let tauMax = min(Int(sampleRate / minFrequency), samples.count / 2)
        guard tauMax > tauMin + 2 else { return PitchFrame(frequency: nil, clarity: 0, level: level) }
        let window = samples.count - tauMax

        // 1–2. Difference function d(τ) and its cumulative mean normalization d'(τ).
        var cmnd = [Double](repeating: 1, count: tauMax + 1)
        samples.withUnsafeBufferPointer { x in
            var runningSum = 0.0
            for tau in 1...tauMax {
                var sum: Float = 0
                for i in 0..<window {
                    let delta = x[i] - x[i + tau]
                    sum += delta * delta
                }
                runningSum += Double(sum)
                cmnd[tau] = runningSum > 0 ? Double(sum) * Double(tau) / runningSum : 1
            }
        }

        // 3. The first dip under the threshold (then its local minimum); else the global minimum.
        var tau = tauMin
        var found: Int?
        while tau <= tauMax {
            if cmnd[tau] < threshold {
                while tau + 1 <= tauMax, cmnd[tau + 1] < cmnd[tau] { tau += 1 }
                found = tau
                break
            }
            tau += 1
        }
        let best = found ?? (tauMin...tauMax).min { cmnd[$0] < cmnd[$1] }!
        let clarity = max(0, 1 - cmnd[best])
        guard found != nil || cmnd[best] < 0.35 else {
            return PitchFrame(frequency: nil, clarity: clarity, level: level)
        }

        // 4. Parabolic interpolation around the dip for sub-sample precision.
        var period = Double(best)
        if best > 1, best < tauMax {
            let a = cmnd[best - 1], b = cmnd[best], c = cmnd[best + 1]
            let denominator = a + c - 2 * b
            if abs(denominator) > 1e-12 { period += (a - c) / (2 * denominator) }
        }
        let frequency = sampleRate / period
        guard frequency >= minFrequency * 0.97, frequency <= maxFrequency * 1.03 else {
            return PitchFrame(frequency: nil, clarity: clarity, level: level)
        }
        return PitchFrame(frequency: frequency, clarity: clarity, level: level)
    }

    public static func rms(_ samples: [Float]) -> Double {
        guard !samples.isEmpty else { return 0 }
        var sum: Float = 0
        for s in samples { sum += s * s }
        return Double((sum / Float(samples.count)).squareRoot())
    }
}

/// Notices when a key is struck: the level jumps well above where it has been.
/// A held piano note only fades, so a jump means a new attack — even of the same key.
public struct OnsetDetector: Sendable {
    /// How much louder than the recent level counts as a new attack.
    public var ratio: Double
    /// Attacks quieter than this are ignored.
    public var minimumLevel: Double
    private var envelope = 0.0

    public init(ratio: Double = 1.8, minimumLevel: Double = 0.012) {
        self.ratio = ratio
        self.minimumLevel = minimumLevel
    }

    public mutating func process(level: Double) -> Bool {
        let onset = level >= minimumLevel && level > envelope * ratio
        // Follow rises at once, fall slowly (like a piano's decay).
        envelope = level > envelope ? level : envelope * 0.85 + level * 0.15
        return onset
    }

    public mutating func reset() { envelope = 0 }
}
