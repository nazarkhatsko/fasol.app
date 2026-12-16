import SwiftUI
import Core
import Platform
import UI

/// The practice screen: the melody on a staff, the next note, what the microphone hears and the keyboard.
public struct PracticeView: View {
    @Bindable var model: PracticeModel
    var onNext: (() -> Void)?

    @Environment(Preferences.self) private var preferences
    @Environment(ProgressStore.self) private var progress

    public init(model: PracticeModel, onNext: (() -> Void)? = nil) {
        self.model = model
        self.onNext = onNext
    }

    public var body: some View {
        ZStack {
            PaperBackground()
            VStack(spacing: 18) {
                header
                staffCard
                HStack(alignment: .top, spacing: 16) {
                    nextNoteCard
                    heardCard
                }
                .frame(height: 150)
                controls
                PianoKeyboard(range: PianoKeyboard.range(for: model.melody),
                              target: model.phase == .demo ? model.demoIndex.flatMap { model.melody.notes[$0].pitch } : model.target?.pitch,
                              heard: model.heardKey,
                              notation: preferences.notation,
                              showNames: preferences.showKeyNames)
                    .frame(height: 132)
                    .padding(.horizontal, 4)
            }
            .padding(.horizontal, 28)
            .padding(.top, 34)
            .padding(.bottom, 22)
            .frame(maxWidth: 980)

            if model.phase == .finished, let score = model.lastScore {
                Color.black.opacity(0.12).ignoresSafeArea()
                    .transition(.opacity)
                ResultsCard(score: score, isNewBest: model.isNewBest,
                            onAgain: { model.start() },
                            onNext: onNext,
                            onClose: { model.reset() })
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: model.phase)
        .onChange(of: preferences.mode) { if !model.isRunning { model.reset() } }
        .onChange(of: preferences.strictness) { if !model.isRunning { model.reset() } }
        .onChange(of: preferences.anyOctave) { if !model.isRunning { model.reset() } }
        .onDisappear { model.stop() }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .bottom, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    LevelDots(model.melody.level)
                    Text(model.melody.level.title.uppercased())
                        .font(.system(size: 10, weight: .semibold))
                        .kerning(1.2)
                        .foregroundStyle(Palette.rose)
                }
                Text(model.melody.localizedTitle)
                    .font(.serif(30, .semibold))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                HStack(spacing: 10) {
                    Text(model.melody.localizedComposer)
                        .font(.serif(14).italic())
                        .foregroundStyle(Palette.inkSoft)
                    StarRating(progress.stars(for: model.melody.id), size: 11)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 8) {
                ModePicker(mode: Bindable(preferences).mode)
                    .disabled(model.isRunning)
                SpeedPicker(speed: Bindable(preferences).speed, tempo: model.melody.tempo)
                    .disabled(model.isRunning || model.phase == .demo)
            }
        }
    }

    // MARK: Staff

    private var staffCard: some View {
        VStack(spacing: 10) {
            StaffView(melody: model.melody, marks: model.marks, focus: model.focus,
                      notation: preferences.notation, showNames: true)
            HStack(spacing: 10) {
                ProgressView(value: Double(model.playedCount), total: Double(max(model.totalCount, 1)))
                    .progressViewStyle(.linear)
                    .tint(Palette.rose)
                Text(L10n.Practice.progress(min(model.playedCount + (model.phase == .finished ? 0 : 1), model.totalCount),
                                            of: model.totalCount))
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(Palette.inkSoft)
                    .fixedSize()
            }
            .padding(.horizontal, 14)
        }
        .paperCard(radius: 20, padding: 12)
    }

    // MARK: Note cards

    private var nextNoteCard: some View {
        let target = model.phase == .demo ? nil : model.target
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(L10n.Practice.nextNote.uppercased())
                    .font(.system(size: 10, weight: .semibold)).kerning(1.1)
                    .foregroundStyle(Palette.inkSoft)
                Spacer()
                Button { model.hint() } label: { Image(systemName: "speaker.wave.2") }
                    .buttonStyle(IconButtonStyle())
                    .help(L10n.Practice.hint)
                    .disabled(target == nil)
            }
            Spacer(minLength: 0)
            if let target {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(target.pitch.displayName(preferences.notation, flat: target.flat))
                        .font(.serif(46, .semibold))
                        .foregroundStyle(Palette.roseDeep)
                        .contentTransition(.numericText())
                    Text(target.pitch.fullName(flat: target.flat))
                        .font(.serif(16))
                        .foregroundStyle(Palette.inkSoft)
                }
                .animation(.snappy, value: target)
            } else {
                Text("𝄐").font(.music(44)).foregroundStyle(Palette.hairline)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: 230, maxHeight: .infinity, alignment: .leading)
        .paperCard()
    }

    private var heardCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            switch model.phase {
            case .idle, .finished:
                if let problem = model.micProblem {
                    micProblemView(problem)
                } else {
                    Text(L10n.Practice.idleTitle)
                        .font(.serif(20, .semibold))
                        .foregroundStyle(Palette.ink)
                    Text(model.mode == .wait ? L10n.Practice.modeWaitHint : L10n.Practice.modeTempoHint)
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.inkSoft)
                    Text(L10n.Practice.idleBody)
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            case .demo:
                Label(L10n.Practice.demoPlaying, systemImage: "music.note")
                    .font(.serif(20, .semibold))
                    .foregroundStyle(Palette.ink)
                Text(model.mode.hint)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.inkSoft)
            case .countIn(let n):
                HStack(alignment: .firstTextBaseline) {
                    Text(L10n.Practice.countIn).font(.serif(20, .semibold)).foregroundStyle(Palette.ink)
                    Spacer()
                    Text("\(n)").font(.serif(48, .semibold)).foregroundStyle(Palette.rose)
                        .contentTransition(.numericText(countsDown: true))
                }
            case .playing:
                listeningView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .paperCard()
        .animation(.snappy, value: model.feedback)
    }

    private var listeningView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.Practice.youPlayed.uppercased())
                    .font(.system(size: 10, weight: .semibold)).kerning(1.1)
                    .foregroundStyle(Palette.inkSoft)
                Spacer()
                ListeningDot()
                Text(L10n.Practice.listening).font(.system(size: 11)).foregroundStyle(Palette.inkSoft)
            }
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                if let heard = model.heard {
                    Text(heard.displayName(preferences.notation))
                        .font(.serif(34, .semibold))
                        .foregroundStyle(heardColor)
                    Text(heard.fullName()).font(.serif(14)).foregroundStyle(Palette.inkSoft)
                } else {
                    Text(L10n.Practice.silence)
                        .font(.serif(16).italic())
                        .foregroundStyle(Palette.inkSoft)
                        .padding(.vertical, 9)
                }
                Spacer()
                feedbackLabel
            }
            TuningMeter(cents: model.heardCents, tolerance: preferences.strictness.cents)
            Text(tuningText)
                .font(.system(size: 10.5))
                .foregroundStyle(Palette.inkSoft)
        }
    }

    private var heardColor: Color {
        switch model.heardKey {
        case .right: Palette.sage
        case .wrong: Palette.terracotta
        case nil: Palette.ink
        }
    }

    private var tuningText: String {
        guard let cents = model.heardCents, case .right = model.heardKey else { return " " }
        if abs(cents) <= 10 { return L10n.Practice.inTune }
        return cents < 0 ? L10n.Practice.flat : L10n.Practice.sharp
    }

    @ViewBuilder private var feedbackLabel: some View {
        switch model.feedback {
        case .correct:
            Label(L10n.Practice.correct, systemImage: "checkmark.circle.fill")
                .foregroundStyle(Palette.sage).transition(.scale.combined(with: .opacity))
        case .wrong:
            Label(L10n.Practice.tryAgain, systemImage: "arrow.uturn.left.circle")
                .foregroundStyle(Palette.terracotta).transition(.scale.combined(with: .opacity))
        case .missed:
            Label(L10n.Practice.missed, systemImage: "forward.circle")
                .foregroundStyle(Palette.gold).transition(.scale.combined(with: .opacity))
        case nil:
            EmptyView()
        }
    }

    private func micProblemView(_ problem: PracticeModel.MicProblem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(L10n.Mic.deniedTitle, systemImage: "mic.slash")
                .font(.serif(18, .semibold))
                .foregroundStyle(Palette.terracotta)
            Text(problem == .noInput ? L10n.Mic.noInput : L10n.Mic.deniedBody)
                .font(.system(size: 12))
                .foregroundStyle(Palette.inkSoft)
            if problem == .denied {
                Button(L10n.Mic.openSettings) { MicrophoneListener.openPrivacySettings() }
                    .buttonStyle(SoftButtonStyle())
            }
        }
    }

    // MARK: Controls

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                model.toggleDemo()
            } label: {
                Label(model.phase == .demo ? L10n.Practice.stopListening : L10n.Practice.listen,
                      systemImage: model.phase == .demo ? "stop.fill" : "play.fill")
            }
            .buttonStyle(SoftButtonStyle())
            .keyboardShortcut("l", modifiers: .command)
            .disabled(model.isRunning)

            Button {
                model.toggle()
            } label: {
                Label(model.isRunning ? L10n.Practice.stop : L10n.Practice.start,
                      systemImage: model.isRunning ? "stop.fill" : "mic.fill")
                    .frame(minWidth: 130)
            }
            .buttonStyle(PrimaryButtonStyle())
            .keyboardShortcut(.space, modifiers: [])

            Button {
                model.restart()
            } label: {
                Image(systemName: "arrow.counterclockwise")
            }
            .buttonStyle(IconButtonStyle())
            .help(L10n.Practice.restart)
            .keyboardShortcut("r", modifiers: .command)

            Spacer()
            KeyHint(key: "␣", label: model.isRunning ? L10n.Practice.stop.lowercased() : L10n.Practice.start.lowercased())
            KeyHint(key: "⌘L", label: L10n.Practice.listen.lowercased())
        }
    }
}

/// "Wait for me | Keep tempo".
struct ModePicker: View {
    @Binding var mode: PracticeSession.Mode
    @Namespace private var selection

    var body: some View {
        HStack(spacing: 2) {
            ForEach(PracticeSession.Mode.allCases) { value in
                let selected = mode == value
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { mode = value }
                } label: {
                    Text(value.title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(selected ? Color.white : Palette.inkSoft)
                        .padding(.horizontal, 12)
                        .frame(height: 26)
                        .background {
                            if selected {
                                Capsule().fill(Palette.accent).matchedGeometryEffect(id: "mode", in: selection)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help(value.hint)
            }
        }
        .padding(2)
        .background(Capsule().fill(Palette.card))
        .overlay(Capsule().strokeBorder(Palette.hairline))
    }
}

/// Speed menu: 50 % … 125 %, with the resulting tempo.
struct SpeedPicker: View {
    @Binding var speed: Double
    var tempo: Double

    private let options: [Double] = [0.5, 0.75, 1, 1.25]

    var body: some View {
        Menu {
            ForEach(options, id: \.self) { value in
                Button {
                    speed = value
                } label: {
                    let text = "\(Int(value * 100))% · ♩ = \(Int(tempo * value))"
                    if value == speed { Label(text, systemImage: "checkmark") } else { Text(text) }
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "metronome").font(.system(size: 11))
                Text("\(L10n.Practice.speed) \(Int(speed * 100))%")
                    .font(.system(size: 11.5, weight: .medium))
                Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold))
            }
            .foregroundStyle(Palette.inkSoft)
            .padding(.horizontal, 10)
            .frame(height: 24)
            .background(Capsule().fill(Palette.card))
            .overlay(Capsule().strokeBorder(Palette.hairline))
            .contentShape(Capsule())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }
}

/// A softly pulsing dot while the microphone is on.
struct ListeningDot: View {
    @State private var pulse = false

    var body: some View {
        Circle()
            .fill(Palette.rose)
            .frame(width: 7, height: 7)
            .scaleEffect(pulse ? 1.25 : 0.85)
            .opacity(pulse ? 1 : 0.55)
            .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: pulse)
            .onAppear { pulse = true }
    }
}
