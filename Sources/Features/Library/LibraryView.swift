import SwiftUI
import Core
import UI

/// The sidebar: the melody library, grouped by level, with the stars earned on each.
public struct LibraryView: View {
    @Binding var selection: String?
    var melodies: [Melody]

    @Environment(ProgressStore.self) private var progress
    @FocusState private var isFocused: Bool

    public init(selection: Binding<String?>, melodies: [Melody] = MelodyLibrary.all) {
        _selection = selection
        self.melodies = melodies
    }

    public var body: some View {
        // A custom list rather than `List(selection:)`: the system draws its selection in the Mac's
        // accent color (blue by default), which doesn't belong in Fasol's palette.
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    header.padding(.horizontal, 10)
                    ForEach(Level.allCases) { level in
                        let items = melodies.filter { $0.level == level }
                        if !items.isEmpty {
                            HStack(spacing: 6) {
                                Text(level.title)
                                    .font(.serif(12, .semibold))
                                    .foregroundStyle(Palette.inkSoft)
                                LevelDots(level)
                            }
                            .padding(.horizontal, 10)
                            .padding(.top, 14)
                            .padding(.bottom, 4)
                            ForEach(items) { melody in
                                MelodyRow(melody: melody, stars: progress.stars(for: melody.id),
                                          isSelected: selection == melody.id)
                                    .id(melody.id)
                                    .onTapGesture { selection = melody.id; isFocused = true }
                            }
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.never)
            .background(Palette.paper.opacity(0.5))
            .focusable()
            .focused($isFocused)
            .focusEffectDisabled()
            .onKeyPress(.upArrow) { move(-1, proxy: proxy) }
            .onKeyPress(.downArrow) { move(1, proxy: proxy) }
        }
    }

    /// ↑ / ↓ move through the library.
    private func move(_ delta: Int, proxy: ScrollViewProxy) -> KeyPress.Result {
        let ids = Level.allCases.flatMap { level in melodies.filter { $0.level == level }.map(\.id) }
        guard !ids.isEmpty else { return .ignored }
        let current = selection.flatMap(ids.firstIndex(of:)) ?? (delta > 0 ? -1 : ids.count)
        let next = min(max(current + delta, 0), ids.count - 1)
        selection = ids[next]
        withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(ids[next]) }
        return .handled
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Fasol")
                    .font(.serif(26, .semibold))
                    .foregroundStyle(Palette.ink)
                Text("♪").font(.serif(20)).foregroundStyle(Palette.rose)
            }
            Text(L10n.Library.tagline)
                .font(.serif(12).italic())
                .foregroundStyle(Palette.inkSoft)
            HStack(spacing: 6) {
                Image(systemName: "star.fill").font(.system(size: 10)).foregroundStyle(Palette.gold)
                Text(L10n.Library.stars(progress.totalStars, of: melodies.count * 3))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.inkSoft)
            }
            .padding(.top, 2)
            Ornament().padding(.top, 6)
        }
        .padding(.vertical, 6)
    }
}

/// One melody in the library.
struct MelodyRow: View {
    var melody: Melody
    var stars: Int
    var isSelected = false

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().fill(isSelected ? Palette.rose : Palette.blush.opacity(0.7))
                Text("♩").font(.serif(15)).foregroundStyle(isSelected ? Color.white : Palette.roseDeep)
            }
            .frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(melody.localizedTitle)
                    .font(.serif(13, .medium))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                Text(melody.localizedComposer)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Palette.inkSoft)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            StarRating(stars, size: 9)
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 10)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isSelected ? Palette.blush : (isHovered ? Palette.blush.opacity(0.4) : .clear))
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Palette.rose.opacity(0.35), lineWidth: 1)
                    }
                }
        }
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.15), value: isSelected)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
