import AppKit
import SwiftUI
import Core
import UI
import PracticeFeature
import SettingsFeature

/// Owns the app's windows and the navigation between them.
@MainActor
final class WindowRouter {
    private let app: AppEnvironment
    private let navigation: MainNavigation
    let practice: PracticeModel

    private lazy var main = StandardWindowController(
        title: "Fasol", size: NSSize(width: 1180, height: 800), minSize: NSSize(width: 940, height: 720),
        resizable: true, autosaveName: "FasolMain"
    ) { [unowned self] in
        AnyView(MainView(navigation: navigation, practice: practice).environment(app, actions: actions))
    }

    private lazy var settings = StandardWindowController(
        title: L10n.Settings.title, size: NSSize(width: 500, height: 640), minSize: nil,
        resizable: false, autosaveName: nil
    ) { [unowned self] in AnyView(SettingsView().environment(app, actions: actions)) }

    init(app: AppEnvironment) {
        self.app = app
        let first = app.preferences.lastMelody.flatMap(MelodyLibrary.melody(id:)) ?? MelodyLibrary.all[0]
        navigation = MainNavigation(melodyID: first.id)
        practice = PracticeModel(melody: first, synth: app.synth, listener: app.listener,
                                 progress: app.progress, preferences: app.preferences)
    }

    var actions: AppActions {
        AppActions(
            openSettings: { [weak self] in self?.showSettings() },
            openMelody: { [weak self] in self?.showMelody($0) })
    }

    func showMain() { main.show() }
    func showSettings() { settings.show() }

    func showMelody(_ id: String) {
        navigation.melodyID = id
        main.show()
    }
}

/// A titled window with SwiftUI content, created on first show and kept for reuse.
@MainActor
final class StandardWindowController: NSObject, NSWindowDelegate {
    private let title: String
    private let size: NSSize
    private let minSize: NSSize?
    private let resizable: Bool
    private let autosaveName: String?
    private let content: () -> AnyView
    private var window: NSWindow?

    init(title: String, size: NSSize, minSize: NSSize?, resizable: Bool, autosaveName: String?,
         content: @escaping () -> AnyView) {
        self.title = title
        self.size = size
        self.minSize = minSize
        self.resizable = resizable
        self.autosaveName = autosaveName
        self.content = content
    }

    var isVisible: Bool { window?.isVisible ?? false }

    func show() {
        let window = self.window ?? makeWindow()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        var style: NSWindow.StyleMask = [.titled, .closable, .fullSizeContentView]
        if resizable { style.formUnion([.miniaturizable, .resizable]) }
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: style, backing: .buffered, defer: false)
        window.title = title
        window.titlebarAppearsTransparent = true
        if resizable {
            window.titleVisibility = .hidden
        }
        if let minSize { window.minSize = minSize }
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: content())
        window.delegate = self
        window.center()
        if let autosaveName { window.setFrameAutosaveName(autosaveName) }
        self.window = window
        return window
    }
}
