import SwiftUI
import Core

/// Navigation the screens can ask for, provided by the app (screens never know about windows).
public struct AppActions {
    public var openSettings: @MainActor () -> Void
    public var openMelody: @MainActor (_ id: String) -> Void

    public init(openSettings: @escaping @MainActor () -> Void,
                openMelody: @escaping @MainActor (String) -> Void) {
        self.openSettings = openSettings
        self.openMelody = openMelody
    }

    public static let none = AppActions(openSettings: {}, openMelody: { _ in })
}

/// Plays one piano note through the speakers. Like SwiftUI's `OpenURLAction`.
public struct PlayNoteAction {
    private let handler: @MainActor (Pitch) -> Void

    public init(_ handler: @escaping @MainActor (Pitch) -> Void) {
        self.handler = handler
    }

    @MainActor
    public func callAsFunction(_ pitch: Pitch) { handler(pitch) }
}

extension EnvironmentValues {
    /// Navigation between the app's windows.
    @Entry public var appActions: AppActions = .none
    /// Sound a piano key.
    @Entry public var playNote = PlayNoteAction { _ in }
}
