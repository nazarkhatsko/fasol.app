import SwiftUI
import Core

/// A piano keyboard drawn in ivory and ebony. Shows the note to play and the note heard;
/// clicking a key sounds it (through `playNote` in the environment).
public struct PianoKeyboard: View {
    public enum Heard: Equatable {
        case right(Pitch)
        case wrong(Pitch)

        var pitch: Pitch {
            switch self { case .right(let p), .wrong(let p): p }
        }
    }

    var range: ClosedRange<Int>
    var target: Pitch?
    var heard: Heard?
    var notation: Notation
    var showNames: Bool

    @Environment(\.playNote) private var playNote
    @State private var pressed: Int?

    public init(range: ClosedRange<Int>, target: Pitch? = nil, heard: Heard? = nil,
                notation: Notation = .letters, showNames: Bool = true) {
        // Start and end on white keys.
        var low = range.lowerBound, high = range.upperBound
        while Pitch(midi: low).isBlack { low -= 1 }
        while Pitch(midi: high).isBlack { high += 1 }
        self.range = low...high
        self.target = target
        self.heard = heard
        self.notation = notation
        self.showNames = showNames
    }

    /// Two octaves around a melody, at least C4–C5.
    public static func range(for melody: Melody) -> ClosedRange<Int> {
        let low = min(melody.lowest?.midi ?? 60, 60)
        let high = max(melody.highest?.midi ?? 72, 72)
        // Round out to whole octaves of C.
        let start = low - Pitch(midi: low).pitchClass
        let end = high + (12 - Pitch(midi: high).pitchClass) % 12
        return start...max(end, start + 24)
    }

    public var body: some View {
        let whites = range.filter { !Pitch(midi: $0).isBlack }
        GeometryReader { geo in
            let keyWidth = geo.size.width / CGFloat(whites.count)
            let height = geo.size.height
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) {
                    ForEach(whites, id: \.self) { midi in
                        whiteKey(midi, height: height)
                            .frame(width: keyWidth, height: height)
                    }
                }
                ForEach(range.filter { Pitch(midi: $0).isBlack }, id: \.self) { midi in
                    let left = whites.firstIndex(of: midi - 1) ?? 0
                    blackKey(midi)
                        .frame(width: keyWidth * 0.58, height: height * 0.62)
                        .offset(x: CGFloat(left + 1) * keyWidth - keyWidth * 0.29)
                }
            }
        }
        .frame(minHeight: 110)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 10, bottomTrailingRadius: 10))
        .overlay(alignment: .top) {
            // The felt strip above the keys.
            Rectangle().fill(Palette.roseDeep.opacity(0.55)).frame(height: 3)
        }
        .help(L10n.Practice.keyboardHelp)
    }

    // MARK: Keys

    private enum KeyState { case normal, target, right, wrong, pressed }

    private func state(_ midi: Int) -> KeyState {
        if pressed == midi { return .pressed }
        if let heard, heard.pitch.midi == midi {
            if case .right = heard { return .right } else { return .wrong }
        }
        if let target, target.midi == midi { return .target }
        return .normal
    }

    private func whiteKey(_ midi: Int, height: CGFloat) -> some View {
        let pitch = Pitch(midi: midi)
        let state = state(midi)
        let fill: Color = switch state {
        case .normal: Palette.ivoryKey
        case .target: Palette.blush
        case .right: Palette.sageSoft
        case .wrong: Palette.terracotta.opacity(0.28)
        case .pressed: Palette.blush.opacity(0.6)
        }
        return ZStack(alignment: .bottom) {
            UnevenRoundedRectangle(bottomLeadingRadius: 6, bottomTrailingRadius: 6)
                .fill(LinearGradient(colors: [fill.opacity(0.92), fill], startPoint: .top, endPoint: .bottom))
                .overlay(UnevenRoundedRectangle(bottomLeadingRadius: 6, bottomTrailingRadius: 6)
                    .strokeBorder(Palette.ink.opacity(0.14), lineWidth: 0.8))
            VStack(spacing: 4) {
                if state == .target {
                    Circle().fill(Palette.roseDeep).frame(width: 8, height: 8)
                        .shadow(color: Palette.rose.opacity(0.6), radius: 4)
                } else if state == .right {
                    Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).foregroundStyle(Palette.sage)
                }
                if showNames || pitch.pitchClass == 0 {
                    Text(pitch.pitchClass == 0 && !showNames ? pitch.fullName() : pitch.displayName(notation))
                        .font(.serif(10, state == .target ? .semibold : .regular))
                        .foregroundStyle(state == .target ? Palette.roseDeep : Palette.inkSoft)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            .padding(.bottom, 8)
        }
        .contentShape(Rectangle())
        .onTapGesture { strike(midi) }
    }

    private func blackKey(_ midi: Int) -> some View {
        let state = state(midi)
        let top: Color = switch state {
        case .normal: Palette.ebonyKey
        case .target, .pressed: Palette.roseDeep
        case .right: Palette.sage
        case .wrong: Palette.terracotta
        }
        return UnevenRoundedRectangle(bottomLeadingRadius: 4, bottomTrailingRadius: 4)
            .fill(LinearGradient(colors: [top, top.opacity(0.82)], startPoint: .top, endPoint: .bottom))
            .overlay(alignment: .bottom) {
                // A soft highlight where the finger rests.
                RoundedRectangle(cornerRadius: 2).fill(.white.opacity(0.10)).frame(height: 6).padding(.horizontal, 3).padding(.bottom, 4)
            }
            .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 2)
            .contentShape(Rectangle())
            .onTapGesture { strike(midi) }
    }

    private func strike(_ midi: Int) {
        playNote(Pitch(midi: midi))
        withAnimation(.easeOut(duration: 0.1)) { pressed = midi }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(220))
            withAnimation(.easeOut(duration: 0.25)) { if pressed == midi { pressed = nil } }
        }
    }
}

/// How far the heard note is from the target: a needle on a gentle arc, −50 … +50 cents.
public struct TuningMeter: View {
    var cents: Double?
    var tolerance: Double

    public init(cents: Double?, tolerance: Double) {
        self.cents = cents
        self.tolerance = tolerance
    }

    public var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let clamped = min(max(cents ?? 0, -50), 50)
            let x = w / 2 + CGFloat(clamped / 50) * (w / 2 - 6)
            let inTune = cents.map { abs($0) <= tolerance } ?? false
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.hairline.opacity(0.6)).frame(height: 4)
                // The accepted zone.
                Capsule()
                    .fill(Palette.sageSoft)
                    .frame(width: max(8, (w - 12) * CGFloat(min(tolerance, 50) / 100)), height: 8)
                    .position(x: w / 2, y: geo.size.height / 2)
                Rectangle().fill(Palette.sage).frame(width: 1.5, height: 14).position(x: w / 2, y: geo.size.height / 2)
                Circle()
                    .fill(cents == nil ? Palette.hairline : (inTune ? Palette.sage : Palette.terracotta))
                    .frame(width: 12, height: 12)
                    .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
                    .position(x: x, y: geo.size.height / 2)
                    .animation(.spring(response: 0.25, dampingFraction: 0.75), value: clamped)
            }
        }
        .frame(height: 18)
    }
}
