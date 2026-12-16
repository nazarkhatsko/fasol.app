import SwiftUI
import Core
import UI
import LibraryFeature
import PracticeFeature

/// Which melody is open.
@MainActor
@Observable
final class MainNavigation {
    var melodyID: String?

    init(melodyID: String?) {
        self.melodyID = melodyID
    }
}

/// The main window: the library in the sidebar, practice on the right.
struct MainView: View {
    @Bindable var navigation: MainNavigation
    var practice: PracticeModel

    @Environment(Preferences.self) private var preferences

    var body: some View {
        NavigationSplitView {
            LibraryView(selection: $navigation.melodyID)
                .navigationSplitViewColumnWidth(min: 230, ideal: 260, max: 320)
        } detail: {
            PracticeView(model: practice, onNext: nextMelody)
                .id(practice.melody.id)
                .transition(.opacity)
        }
        .frame(minWidth: 940, minHeight: 720)
        .onChange(of: navigation.melodyID, initial: true) { _, id in
            guard let id, let melody = MelodyLibrary.melody(id: id) else { return }
            preferences.lastMelody = id
            if practice.melody.id != id { practice.load(melody) }
        }
    }

    private var nextMelody: (() -> Void)? {
        let all = MelodyLibrary.all
        guard let i = all.firstIndex(where: { $0.id == practice.melody.id }), i + 1 < all.count else { return nil }
        return { navigation.melodyID = all[i + 1].id }
    }
}
