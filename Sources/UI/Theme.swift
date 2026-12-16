import SwiftUI
import AppKit
import Core

/// Fasol's colors: warm ivory paper, ink, dusty rose, sage and a touch of antique gold.
/// Every color adapts to dark mode (paper becomes a soft plum-charcoal).
public enum Palette {
    public static let paper = adaptive(light: 0xFAF6EF, dark: 0x1D191F)
    public static let card = adaptive(light: 0xFFFDF9, dark: 0x28222B)
    public static let ink = adaptive(light: 0x3A3140, dark: 0xEEE7EA)
    public static let inkSoft = adaptive(light: 0x8A7F8C, dark: 0xA89DA8)
    public static let rose = adaptive(light: 0xC07F88, dark: 0xD9A0A8)
    public static let roseDeep = adaptive(light: 0xA9636E, dark: 0xE4B1B8)
    public static let blush = adaptive(light: 0xF4DFE0, dark: 0x4A333A)
    public static let sage = adaptive(light: 0x7FA287, dark: 0x9CC0A3)
    public static let sageSoft = adaptive(light: 0xE2EDE2, dark: 0x2F3D32)
    public static let gold = adaptive(light: 0xB8975A, dark: 0xD6B97F)
    public static let terracotta = adaptive(light: 0xCF8664, dark: 0xE3A07F)
    public static let hairline = adaptive(light: 0xE6DDD3, dark: 0x3D3540)
    /// Ivory piano keys and their ebony neighbours.
    public static let ivoryKey = adaptive(light: 0xFFFEFA, dark: 0xF1EAE2)
    public static let ebonyKey = adaptive(light: 0x2F2733, dark: 0x16121A)

    public static let accent = LinearGradient(colors: [rose, roseDeep], startPoint: .topLeading, endPoint: .bottomTrailing)

    /// A color with a light and a dark variant.
    public static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light)
        })
    }
}

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
}

// MARK: - Typography

extension Font {
    /// The classic voice of the app: a serif (New York).
    public static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    /// Music symbols (𝄞, 𝄽): Apple Symbols ships with every Mac.
    public static func music(_ size: CGFloat) -> Font { .custom("Apple Symbols", size: size) }
}

// MARK: - Surfaces

/// Warm paper with a soft rose glow in one corner and sage in the other.
public struct PaperBackground: View {
    @Environment(\.colorScheme) private var scheme

    public init() {}

    public var body: some View {
        GeometryReader { geo in
            let size = max(geo.size.width, geo.size.height)
            ZStack {
                Palette.paper
                RadialGradient(colors: [Palette.blush.opacity(scheme == .dark ? 0.55 : 0.75), .clear],
                               center: UnitPoint(x: 0.95, y: 0.0), startRadius: 0, endRadius: size * 0.6)
                RadialGradient(colors: [Palette.sageSoft.opacity(scheme == .dark ? 0.45 : 0.7), .clear],
                               center: UnitPoint(x: 0.0, y: 1.0), startRadius: 0, endRadius: size * 0.55)
            }
        }
        .ignoresSafeArea()
    }
}

/// A sheet of card stock: soft fill, a hairline edge and a gentle shadow.
public struct PaperCard: ViewModifier {
    var radius: CGFloat
    var padding: CGFloat
    @Environment(\.colorScheme) private var scheme

    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Palette.card))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Palette.hairline, lineWidth: 1))
            .shadow(color: Color(red: 0.35, green: 0.2, blue: 0.25).opacity(scheme == .dark ? 0.35 : 0.07), radius: 14, x: 0, y: 6)
    }
}

extension View {
    public func paperCard(radius: CGFloat = 18, padding: CGFloat = 18) -> some View {
        modifier(PaperCard(radius: radius, padding: padding))
    }
}

/// A thin rule with a small flourish in the middle.
public struct Ornament: View {
    var symbol: String

    public init(_ symbol: String = "❦") { self.symbol = symbol }

    public var body: some View {
        HStack(spacing: 10) {
            line
            Text(symbol).font(.serif(13)).foregroundStyle(Palette.gold)
            line
        }
    }

    private var line: some View {
        Rectangle().fill(LinearGradient(colors: [Palette.gold.opacity(0), Palette.gold.opacity(0.5), Palette.gold.opacity(0)],
                                        startPoint: .leading, endPoint: .trailing))
            .frame(height: 1)
    }
}

// MARK: - Buttons

/// The main call to action: a dusty-rose capsule.
public struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .background(
                Capsule().fill(Palette.accent)
                    .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1))
            )
            .shadow(color: Palette.roseDeep.opacity(isEnabled ? 0.3 : 0), radius: 8, x: 0, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(isEnabled ? 1 : 0.45)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// A quieter button: an outlined capsule on paper.
public struct SoftButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Capsule().fill(configuration.isPressed ? Palette.blush : Palette.card))
            .overlay(Capsule().strokeBorder(Palette.hairline, lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(isEnabled ? 1 : 0.45)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// A round icon button.
public struct IconButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Palette.inkSoft)
            .frame(width: 30, height: 30)
            .background(Circle().fill(configuration.isPressed ? Palette.blush : Palette.card))
            .overlay(Circle().strokeBorder(Palette.hairline))
            .contentShape(Circle())
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
    }
}

// MARK: - Small pieces

/// ★★☆
public struct StarRating: View {
    var stars: Int
    var size: CGFloat

    public init(_ stars: Int, size: CGFloat = 11) {
        self.stars = stars
        self.size = size
    }

    public var body: some View {
        HStack(spacing: size * 0.2) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < stars ? "star.fill" : "star")
                    .font(.system(size: size, weight: .medium))
                    .foregroundStyle(i < stars ? Palette.gold : Palette.hairline)
            }
        }
    }
}

/// Three dots for a level: ●○○
public struct LevelDots: View {
    var level: Level

    public init(_ level: Level) { self.level = level }

    public var body: some View {
        HStack(spacing: 3) {
            ForEach(Level.allCases) { l in
                Circle()
                    .fill(l <= level ? Palette.rose : Palette.hairline)
                    .frame(width: 5, height: 5)
            }
        }
        .help(level.title)
    }
}

/// A small key and what it does: "␣ start".
public struct KeyHint: View {
    var key: String
    var label: String

    public init(key: String, label: String) {
        self.key = key
        self.label = label
    }

    public var body: some View {
        HStack(spacing: 4) {
            Text(key)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 4).fill(Palette.ink.opacity(0.06)))
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Palette.hairline))
            Text(label).font(.system(size: 11))
        }
        .foregroundStyle(Palette.inkSoft)
    }
}

/// A ring with a percentage, in rose and gold.
public struct ProgressRing: View {
    var progress: Double
    var caption: String
    var lineWidth: CGFloat

    public init(progress: Double, caption: String, lineWidth: CGFloat = 7) {
        self.progress = progress
        self.caption = caption
        self.lineWidth = lineWidth
    }

    public var body: some View {
        ZStack {
            Circle().stroke(Palette.hairline, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(progress, 0.001))
                .stroke(AngularGradient(colors: [Palette.rose, Palette.gold, Palette.rose], center: .center),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(Int((progress * 100).rounded()))%")
                    .font(.serif(20, .semibold))
                    .foregroundStyle(Palette.ink)
                    .contentTransition(.numericText())
                Text(caption)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Palette.inkSoft)
            }
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
    }
}

// MARK: - Model presentation

extension Level {
    public var title: String {
        switch self {
        case .beginner: L10n.Level.beginner
        case .easy: L10n.Level.easy
        case .intermediate: L10n.Level.intermediate
        }
    }
}

extension Appearance {
    public var title: String {
        switch self {
        case .system: L10n.Settings.appearanceSystem
        case .light: L10n.Settings.appearanceLight
        case .dark: L10n.Settings.appearanceDark
        }
    }

    public var symbol: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }
}

extension PracticeSession.Mode {
    public var title: String {
        switch self {
        case .wait: L10n.Practice.modeWait
        case .tempo: L10n.Practice.modeTempo
        }
    }

    public var hint: String {
        switch self {
        case .wait: L10n.Practice.modeWaitHint
        case .tempo: L10n.Practice.modeTempoHint
        }
    }
}

extension Strictness {
    public var title: String {
        switch self {
        case .gentle: L10n.Settings.strictnessGentle
        case .normal: L10n.Settings.strictnessNormal
        case .strict: L10n.Settings.strictnessStrict
        }
    }
}

extension Notation {
    public var title: String {
        switch self {
        case .letters: L10n.Settings.notationLetters
        case .solfege: L10n.Settings.notationSolfege
        }
    }
}

extension Pitch {
    /// The name in the user's notation, with solfège in the interface language ("Соль" in Ukrainian).
    public func displayName(_ notation: Notation, flat: Bool = false, octave: Bool = false) -> String {
        let base = name(notation, flat: flat, solfegeNames: L10n.Notes.solfege)
        return octave ? base + "\(self.octave)" : base
    }
}

extension Melody {
    /// The title in the interface language.
    public var localizedTitle: String { L10n.Melodies.title(id: id) ?? title }
    public var localizedComposer: String { L10n.Melodies.composer(composer) }
}
