import SwiftUI
import AppKit
import Core

/// How a note on the staff is drawn.
public enum NoteMark: Equatable, Sendable {
    case upcoming
    /// The note to play now.
    case current
    /// Sounding in the demo.
    case playing
    case clean
    case slipped
    case missed
}

/// A treble staff with the melody written on it, scrolling so the note in focus stays in view.
public struct StaffView: View {
    var melody: Melody
    var marks: [Int: NoteMark]
    /// Index in `melody.notes` to keep in view.
    var focus: Int?
    var notation: Notation
    var showNames: Bool

    public init(melody: Melody, marks: [Int: NoteMark] = [:], focus: Int? = nil, notation: Notation = .letters, showNames: Bool = true) {
        self.melody = melody
        self.marks = marks
        self.focus = focus
        self.notation = notation
        self.showNames = showNames
    }

    /// Distance between two staff lines.
    static let space: CGFloat = 12
    static let leading: CGFloat = 78
    static let height: CGFloat = 176

    /// Where the notes are scrolled to.
    @State private var position = ScrollPosition(edge: .leading)
    /// The current horizontal scroll offset (read back from the scroll view).
    @State private var scrollX: CGFloat = 0
    /// Where a mouse drag started.
    @State private var dragStartX: CGFloat?

    public var body: some View {
        let layout = Self.layout(melody)
        GeometryReader { geo in
            let width = geo.size.width
            ZStack(alignment: .topLeading) {
                staffLines(width: width)
                clef
                // The notes scroll freely (trackpad, ⇧ + mouse wheel, or drag with the mouse);
                // when the note in focus changes, the staff glides to it again.
                ScrollView(.horizontal) {
                    Canvas { context, size in
                        draw(in: &context, layout: layout)
                    }
                    .frame(width: max(layout.width, width), height: Self.height)
                    .contentShape(Rectangle())
                    .gesture(drag(maxX: max(0, layout.width - width)))
                    .onHover { inside in
                        if inside { NSCursor.openHand.push() } else { NSCursor.pop() }
                    }
                }
                .scrollPosition($position)
                .scrollIndicators(.hidden)
                .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.x } action: { _, x in scrollX = x }
                .frame(width: width, height: Self.height)
                .mask(fadeMask(width: width))
                .onChange(of: focus, initial: true) { follow(layout: layout, width: width, animated: true) }
                .onChange(of: width) { follow(layout: layout, width: width, animated: false) }
            }
            .frame(width: width, height: Self.height, alignment: .topLeading)
        }
        .frame(height: Self.height)
        .accessibilityElement()
        .accessibilityLabel(melody.localizedTitle)
    }

    // MARK: Geometry

    /// The bottom staff line (E4) — everything is measured from it.
    private static let bottomLine: CGFloat = 104
    private static let bottomIndex = 30  // E4

    private static func y(_ diatonic: Int) -> CGFloat {
        bottomLine - CGFloat(diatonic - bottomIndex) * space / 2
    }

    struct Layout {
        var x: [CGFloat]
        var width: CGFloat
    }

    static func layout(_ melody: Melody) -> Layout {
        var x: [CGFloat] = []
        var cursor = leading + 30
        for note in melody.notes {
            x.append(cursor)
            cursor += 30 + 15 * CGFloat(min(note.beats, 3))
        }
        return Layout(x: x, width: cursor + 40)
    }

    // MARK: Scrolling

    /// Scrolls so the note in focus sits about a third of the way in.
    private func follow(layout: Layout, width: CGFloat, animated: Bool) {
        guard width > 0 else { return }
        let focusX = focus.flatMap { layout.x.indices.contains($0) ? layout.x[$0] : nil } ?? 0
        let x = min(max(0, focusX - width * 0.34), max(0, layout.width - width))
        if animated {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.9)) { position.scrollTo(x: x) }
        } else {
            position.scrollTo(x: x)
        }
    }

    /// Grab the notes and pull them sideways, like a sheet of paper.
    private func drag(maxX: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                if dragStartX == nil {
                    dragStartX = scrollX
                    NSCursor.closedHand.push()
                }
                let x = min(max(0, (dragStartX ?? 0) - value.translation.width), maxX)
                position.scrollTo(x: x)
            }
            .onEnded { _ in
                dragStartX = nil
                NSCursor.pop()
            }
    }

    // MARK: Fixed parts

    private func staffLines(width: CGFloat) -> some View {
        Canvas { context, size in
            for line in 0..<5 {
                let y = Self.y(Self.bottomIndex + line * 2)
                var path = Path()
                path.move(to: CGPoint(x: 14, y: y))
                path.addLine(to: CGPoint(x: size.width - 14, y: y))
                context.stroke(path, with: .color(Palette.inkSoft.opacity(0.55)), lineWidth: 1)
            }
        }
        .frame(width: width, height: Self.height)
    }

    private var clef: some View {
        Text("𝄞")
            .font(.music(Self.space * 6.2))
            .foregroundStyle(Palette.ink.opacity(0.85))
            .position(x: 42, y: Self.y(32) + Self.space * 0.2)
    }

    private func fadeMask(width: CGFloat) -> some View {
        LinearGradient(stops: [.init(color: .clear, location: 0),
                               .init(color: .black, location: Self.leading / max(width, 1)),
                               .init(color: .black, location: 0.94),
                               .init(color: .clear, location: 1)],
                       startPoint: .leading, endPoint: .trailing)
            .frame(width: width, height: Self.height)
            .offset(x: 0)
    }

    // MARK: Notes

    private func color(_ mark: NoteMark) -> Color {
        switch mark {
        case .upcoming: Palette.ink
        case .current, .playing: Palette.roseDeep
        case .clean: Palette.sage
        case .slipped: Palette.gold
        case .missed: Palette.terracotta
        }
    }

    private func draw(in context: inout GraphicsContext, layout: Layout) {
        let s = Self.space
        for (i, note) in melody.notes.enumerated() {
            let x = layout.x[i]
            let mark = marks[i] ?? .upcoming
            let ink = color(mark)

            if mark == .current || mark == .playing {
                let glow = Path(roundedRect: CGRect(x: x - s * 1.5, y: 14, width: s * 3, height: Self.height - 18),
                                cornerRadius: s * 1.5)
                context.fill(glow, with: .color(Palette.blush.opacity(0.85)))
            }

            guard let pitch = note.pitch else {
                drawRest(in: &context, beats: note.beats, x: x, color: ink.opacity(0.75))
                continue
            }

            let d = pitch.diatonicIndex(flat: note.flat)
            let y = Self.y(d)

            // Ledger lines below (C4 and lower) and above (A5 and higher).
            var ledgers: [Int] = []
            if d <= 28 { ledgers = Array(stride(from: 28, through: d, by: -2)) }
            if d >= 40 { ledgers = Array(stride(from: 40, through: d, by: 2)) }
            for l in ledgers {
                var path = Path()
                path.move(to: CGPoint(x: x - s * 1.1, y: Self.y(l)))
                path.addLine(to: CGPoint(x: x + s * 1.1, y: Self.y(l)))
                context.stroke(path, with: .color(Palette.inkSoft.opacity(0.7)), lineWidth: 1)
            }

            // Head: a tilted oval, hollow for half and whole notes.
            let head = Path(ellipseIn: CGRect(x: -s * 0.66, y: -s * 0.46, width: s * 1.32, height: s * 0.92))
                .applying(CGAffineTransform(rotationAngle: -0.35))
                .applying(CGAffineTransform(translationX: x, y: y))
            if note.beats >= 2 {
                context.stroke(head, with: .color(ink), lineWidth: 1.8)
            } else {
                context.fill(head, with: .color(ink))
            }

            // Stem and flags.
            if note.beats < 4 {
                let up = d < 34
                let stemX = up ? x + s * 0.6 : x - s * 0.6
                let tip = up ? y - s * 3.3 : y + s * 3.3
                var stem = Path()
                stem.move(to: CGPoint(x: stemX, y: y + (up ? -s * 0.1 : s * 0.1)))
                stem.addLine(to: CGPoint(x: stemX, y: tip))
                context.stroke(stem, with: .color(ink), lineWidth: 1.4)

                let flags = note.beats <= 0.25 ? 2 : (note.beats <= 0.75 ? 1 : 0)
                for f in 0..<flags {
                    let start = tip + CGFloat(f) * (up ? s * 0.8 : -s * 0.8)
                    var flag = Path()
                    flag.move(to: CGPoint(x: stemX, y: start))
                    flag.addCurve(to: CGPoint(x: stemX + s * 0.8, y: start + (up ? s * 2 : -s * 2)),
                                  control1: CGPoint(x: stemX + s * 0.2, y: start + (up ? s * 0.8 : -s * 0.8)),
                                  control2: CGPoint(x: stemX + s * 1.1, y: start + (up ? s * 1.1 : -s * 1.1)))
                    context.stroke(flag, with: .color(ink), lineWidth: 1.6)
                }
            }

            // Dot for dotted lengths.
            if [0.75, 1.5, 3].contains(note.beats) {
                let dotY = d % 2 == 0 ? y - s * 0.5 : y
                context.fill(Path(ellipseIn: CGRect(x: x + s * 1.0, y: dotY - 1.8, width: 3.6, height: 3.6)), with: .color(ink))
            }

            // Accidental.
            let accidental = pitch.accidental(flat: note.flat)
            if !accidental.isEmpty {
                context.draw(Text(accidental).font(.system(size: s * 1.4)).foregroundStyle(ink),
                             at: CGPoint(x: x - s * 1.55, y: y - (note.flat ? s * 0.25 : 0)))
            }

            // The note's name under the staff.
            if showNames {
                let label = Text(pitch.displayName(notation, flat: note.flat))
                    .font(.serif(11, mark == .current ? .semibold : .regular))
                    .foregroundStyle(mark == .upcoming ? Palette.inkSoft : ink)
                context.draw(label, at: CGPoint(x: x, y: Self.height - 18))
            }
        }
    }

    private func drawRest(in context: inout GraphicsContext, beats: Double, x: CGFloat, color: Color) {
        let s = Self.space
        if beats >= 2 {
            // Whole rest hangs from the 4th line, half rest sits on the 3rd.
            let y = beats >= 4 ? Self.y(36) : Self.y(34) - s * 0.5
            context.fill(Path(CGRect(x: x - s * 0.6, y: y, width: s * 1.2, height: s * 0.5)), with: .color(color))
        } else {
            let glyph = beats >= 1 ? "𝄽" : "𝄾"
            context.draw(Text(glyph).font(.music(s * 3.2)).foregroundStyle(color), at: CGPoint(x: x, y: Self.y(34)))
        }
    }
}
