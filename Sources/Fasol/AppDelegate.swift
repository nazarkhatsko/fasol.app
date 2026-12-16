import AppKit
import Core
import Platform
import UI

/// Wires the app together: menus, appearance and the windows.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, AppCommands {
    private let app: AppEnvironment
    private let router: WindowRouter

    init(app: AppEnvironment) {
        self.app = app
        router = WindowRouter(app: app)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        followAppearance()
        NSApp.mainMenu = MainMenu.make(commands: self)
        router.showMain()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { router.showMain() }
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationWillTerminate(_ notification: Notification) {
        router.practice.stop()
    }

    // MARK: Commands

    @objc func openLibrary() { router.showMain() }
    @objc func openSettings() { router.showSettings() }
    @objc func listen() { router.practice.toggleDemo() }
    @objc func startStop() { router.practice.toggle() }
    @objc func restart() { router.practice.restart() }
    @objc func hint() { router.practice.hint() }

    // MARK: Appearance

    /// Applies the theme from Settings now and whenever it changes.
    private func followAppearance() {
        withObservationTracking {
            NSApp.appearance = app.preferences.appearance.nsAppearance
        } onChange: {
            Task { @MainActor [weak self] in self?.followAppearance() }
        }
    }
}
