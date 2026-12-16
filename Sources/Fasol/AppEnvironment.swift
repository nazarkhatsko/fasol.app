import AppKit
import SwiftUI
import Core
import Platform
import UI

/// The composition root: creates every shared object once and hands it to the screens.
/// Nothing else in the app creates stores or services, so screens can be rendered with any data.
@MainActor
final class AppEnvironment {
    let progress: ProgressStore
    let preferences: Preferences
    let synth: PianoSynth
    let listener: MicrophoneListener
    let interfaceLanguage: InterfaceLanguage

    init(progress: ProgressStore, preferences: Preferences, synth: PianoSynth,
         listener: MicrophoneListener, interfaceLanguage: InterfaceLanguage) {
        self.progress = progress
        self.preferences = preferences
        self.synth = synth
        self.listener = listener
        self.interfaceLanguage = interfaceLanguage
    }

    /// The real app: the user's progress and settings.
    static func live() -> AppEnvironment {
        AppEnvironment(
            progress: ProgressStore(),
            preferences: Preferences(),
            synth: PianoSynth(),
            listener: MicrophoneListener(),
            interfaceLanguage: InterfaceLanguage())
    }
}

extension View {
    /// Injects the app's objects and navigation into a screen.
    @MainActor
    func environment(_ app: AppEnvironment, actions: AppActions) -> some View {
        environment(app.progress)
            .environment(app.preferences)
            .environment(app.listener)
            .environment(app.interfaceLanguage)
            .environment(\.appActions, actions)
            .environment(\.playNote, PlayNoteAction { [synth = app.synth] in synth.play($0) })
            .tint(Palette.rose)
    }
}
