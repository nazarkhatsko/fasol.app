import AppKit
import UI

/// Commands the menus trigger (implemented by the app delegate).
@MainActor
@objc protocol AppCommands {
    func openLibrary()
    func openSettings()
    func listen()
    func startStop()
    func restart()
    func hint()
}

/// The main menu. Required for ⌘C / ⌘V / ⌘Q and friends to work.
@MainActor
enum MainMenu {
    static func make(commands: AppCommands) -> NSMenu {
        let main = NSMenu()

        let appMenu = NSMenu()
        appMenu.addItem(withTitle: L10n.Menu.about, action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(command(L10n.Menu.settings, #selector(AppCommands.openSettings), key: ",", target: commands))
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L10n.Menu.hide, action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: L10n.Menu.hideOthers, action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
            .keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L10n.Menu.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        main.addItem(submenu(appMenu))

        let fileMenu = NSMenu(title: L10n.Menu.file)
        fileMenu.addItem(command(L10n.Menu.library, #selector(AppCommands.openLibrary), key: "0", target: commands))
        fileMenu.addItem(withTitle: L10n.Menu.closeWindow, action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        main.addItem(submenu(fileMenu))

        let edit = NSMenu(title: L10n.Menu.edit)
        edit.addItem(withTitle: L10n.Menu.undo, action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: L10n.Menu.redo, action: Selector(("redo:")), keyEquivalent: "z").keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(.separator())
        edit.addItem(withTitle: L10n.Menu.cut, action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: L10n.Menu.copy, action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: L10n.Menu.paste, action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: L10n.Menu.selectAll, action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        main.addItem(submenu(edit))

        // The shortcuts themselves live on the practice screen's buttons; the menu shows them and works too.
        let practice = NSMenu(title: L10n.Menu.practice)
        practice.addItem(command(L10n.Menu.listen, #selector(AppCommands.listen), key: "l", target: commands))
        practice.addItem(command(L10n.Menu.startStop, #selector(AppCommands.startStop), key: "p", target: commands))
        practice.addItem(command(L10n.Menu.restart, #selector(AppCommands.restart), key: "r", target: commands))
        practice.addItem(command(L10n.Menu.hint, #selector(AppCommands.hint), key: "n", target: commands))
        main.addItem(submenu(practice))

        let window = NSMenu(title: L10n.Menu.window)
        window.addItem(withTitle: L10n.Menu.minimize, action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        main.addItem(submenu(window))
        NSApp.windowsMenu = window

        return main
    }

    private static func command(_ title: String, _ action: Selector, key: String, target: AppCommands) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target
        return item
    }

    private static func submenu(_ menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem()
        item.submenu = menu
        return item
    }
}
