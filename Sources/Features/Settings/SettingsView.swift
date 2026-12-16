import SwiftUI
import Core
import Platform
import UI

/// The Settings window: practice, listening, interface and progress.
public struct SettingsView: View {
    @Environment(Preferences.self) private var preferences
    @Environment(ProgressStore.self) private var progress
    @Environment(InterfaceLanguage.self) private var interfaceLanguage
    @State private var confirmReset = false

    public init() {}

    public var body: some View {
        @Bindable var preferences = preferences

        Form {
            Section {
                Picker(L10n.Settings.notation, selection: $preferences.notation) {
                    ForEach(Notation.allCases) { Text(notationSample($0)).tag($0) }
                }
                .pickerStyle(.segmented)
                Picker(L10n.Settings.mode, selection: $preferences.mode) {
                    ForEach(PracticeSession.Mode.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                LabeledContent(L10n.Settings.speed) {
                    HStack {
                        Slider(value: $preferences.speed, in: 0.5...1.25, step: 0.05)
                        Text("\(Int((preferences.speed * 100).rounded()))%")
                            .monospacedDigit()
                            .frame(width: 44, alignment: .trailing)
                    }
                }
                Toggle(L10n.Settings.showKeyNames, isOn: $preferences.showKeyNames)
            } header: {
                Label(L10n.Settings.sectionPractice, systemImage: "pianokeys")
            }

            Section {
                Picker(L10n.Settings.strictness, selection: $preferences.strictness) {
                    ForEach(Strictness.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                Toggle(L10n.Settings.anyOctave, isOn: $preferences.anyOctave)
                LabeledContent(L10n.Settings.referencePitch) {
                    Stepper(value: $preferences.referencePitch, in: 415...466, step: 1) {
                        Text("\(Int(preferences.referencePitch)) Hz").monospacedDigit()
                    }
                }
            } header: {
                Label(L10n.Settings.sectionListening, systemImage: "ear")
            } footer: {
                Text(L10n.Settings.listeningFooter)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section {
                Picker(L10n.Settings.appearance, selection: $preferences.appearance) {
                    ForEach(Appearance.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
                }
                .pickerStyle(.segmented)
                Picker(L10n.Settings.appLanguage, selection: interfaceChoice) {
                    Text(L10n.Settings.appLanguageSystem(InterfaceLanguage.nativeName(interfaceLanguage.systemLanguage)))
                        .tag(Preferences.automatic)
                    Divider()
                    ForEach(interfaceLanguage.available, id: \.self) { Text(InterfaceLanguage.nativeName($0)).tag($0) }
                }
                if interfaceLanguage.needsRelaunch {
                    HStack {
                        Label(L10n.Settings.restartNeeded, systemImage: "arrow.clockwise.circle.fill")
                            .foregroundStyle(Palette.rose)
                        Spacer()
                        Button(L10n.Settings.restart) { interfaceLanguage.relaunch() }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                }
            } header: {
                Label(L10n.Settings.sectionInterface, systemImage: "paintpalette")
            }

            Section {
                HStack {
                    StarRating(min(3, progress.totalStars), size: 12)
                    Text(L10n.Library.stars(progress.totalStars, of: MelodyLibrary.all.count * 3))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(L10n.Settings.resetProgress) { confirmReset = true }
                        .disabled(progress.records.isEmpty)
                }
            } header: {
                Label(L10n.Settings.sectionProgress, systemImage: "star")
            }
        }
        .formStyle(.grouped)
        .tint(Palette.rose)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
        .confirmationDialog(L10n.Settings.resetConfirm, isPresented: $confirmReset) {
            Button(L10n.Settings.reset, role: .destructive) { progress.reset() }
            Button(L10n.Settings.cancel, role: .cancel) {}
        } message: {
            Text(L10n.Settings.resetConfirmBody)
        }
    }

    private func notationSample(_ notation: Notation) -> String {
        (0..<3).map { Pitch(midi: 60 + [0, 2, 4][$0]).displayName(notation) }.joined(separator: " ")
    }

    private var interfaceChoice: Binding<String> {
        Binding(get: { interfaceLanguage.override ?? Preferences.automatic },
                set: { interfaceLanguage.set($0 == Preferences.automatic ? nil : $0) })
    }
}
