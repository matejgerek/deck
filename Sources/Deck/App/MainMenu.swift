import AppKit

@MainActor
final class MainMenu: NSObject {
    private let openSettings: @MainActor () -> Void

    init(openSettings: @escaping @MainActor () -> Void) {
        self.openSettings = openSettings
    }

    func install() {
        let menu = NSMenu()
        menu.addItem(submenu("Deck", items: [
            item("Settings…", #selector(showSettings), key: ",", target: self),
            .separator(),
            item("Close Window", #selector(NSWindow.performClose(_:)), key: "w"),
            item("Quit Deck", #selector(NSApplication.terminate(_:)), key: "q"),
        ]))
        menu.addItem(submenu("Edit", items: [
            item("Undo", Selector(("undo:")), key: "z"),
            item("Redo", Selector(("redo:")), key: "Z"),
            .separator(),
            item("Cut", #selector(NSText.cut(_:)), key: "x"),
            item("Copy", #selector(NSText.copy(_:)), key: "c"),
            item("Paste", #selector(NSText.paste(_:)), key: "v"),
            item("Select All", #selector(NSText.selectAll(_:)), key: "a"),
        ]))
        NSApp.mainMenu = menu
    }

    @objc private func showSettings() {
        openSettings()
    }

    private func submenu(_ title: String, items: [NSMenuItem]) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu(title: title)
        items.forEach(menu.addItem)
        parent.submenu = menu
        return parent
    }

    private func item(_ title: String, _ action: Selector, key: String, target: AnyObject? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target
        return item
    }
}
