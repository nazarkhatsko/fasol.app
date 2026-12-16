import SwiftUI
import Core
import UI

/// Shown when a melody is finished: stars, accuracy and what to do next.
struct ResultsCard: View {
    var score: Score
    var isNewBest: Bool
    var onAgain: () -> Void
    var onNext: (() -> Void)?
    var onClose: () -> Void

    @State private var shownStars = 0

    var body: some View {
        VStack(spacing: 16) {
            Text(score.stars >= 2 ? L10n.Results.title : L10n.Results.titleKeepGoing)
                .font(.serif(30, .semibold))
                .foregroundStyle(Palette.ink)
            HStack(spacing: 14) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: i < shownStars ? "star.fill" : "star")
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(i < shownStars ? Palette.gold : Palette.hairline)
                        .scaleEffect(i < shownStars ? 1 : 0.85)
                        .animation(.spring(response: 0.4, dampingFraction: 0.5), value: shownStars)
                }
            }
            Text(praise)
                .font(.serif(14).italic())
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
            if isNewBest {
                Label(L10n.Results.newBest, systemImage: "sparkles")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.roseDeep)
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(Capsule().fill(Palette.blush))
            }
            Ornament()
            HStack(spacing: 22) {
                ProgressRing(progress: score.accuracy, caption: L10n.Results.accuracy)
                    .frame(width: 84, height: 84)
                VStack(alignment: .leading, spacing: 6) {
                    stat(score.clean, L10n.Results.clean, Palette.sage)
                    stat(score.afterMistakes, L10n.Results.afterMistakes, Palette.gold)
                    if score.missed > 0 { stat(score.missed, L10n.Results.missed, Palette.terracotta) }
                }
            }
            HStack(spacing: 10) {
                Button(L10n.Results.again, action: onAgain).buttonStyle(SoftButtonStyle())
                if let onNext {
                    Button(L10n.Results.next, action: onNext).buttonStyle(PrimaryButtonStyle())
                        .keyboardShortcut(.defaultAction)
                }
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 36)
        .padding(.vertical, 28)
        .frame(width: 400)
        .paperCard(radius: 26, padding: 0)
        .overlay(alignment: .topTrailing) {
            Button(action: onClose) { Image(systemName: "xmark") }
                .buttonStyle(IconButtonStyle())
                .keyboardShortcut(.cancelAction)
                .padding(12)
        }
        .task {
            for i in 1...max(score.stars, 1) where i <= score.stars {
                try? await Task.sleep(for: .milliseconds(260))
                shownStars = i
            }
        }
    }

    private var praise: String {
        switch score.stars {
        case 3: L10n.Results.praise3
        case 2: L10n.Results.praise2
        case 1: L10n.Results.praise1
        default: L10n.Results.praise0
        }
    }

    private func stat(_ value: Int, _ label: String, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text("\(value)").font(.serif(15, .semibold)).foregroundStyle(Palette.ink).monospacedDigit()
            Text(label).font(.system(size: 12)).foregroundStyle(Palette.inkSoft)
        }
    }
}
