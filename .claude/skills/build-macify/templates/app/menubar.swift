// Native macOS menu-bar (status bar) launcher for {{APP_NAME}}.
// Compiled by scripts/build-app.sh into the .app's executable. On launch it
// boots the servers + opens the app, then stays in the menu bar so you can
// re-open it, restart, or Quit (which stops EVERYTHING).
//
// REPO_ROOT_PLACEHOLDER is substituted with the absolute repo path at build time.

import Cocoa

let repoRoot = "REPO_ROOT_PLACEHOLDER"

final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory) // menu-bar only, no Dock icon

        // Boot the servers and open the app (idempotent, non-blocking so the
        // menu bar appears immediately).
        runScript("\(repoRoot)/scripts/launch.sh")

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            if let img = NSImage(systemSymbolName: "{{SF_SYMBOL}}",
                                 accessibilityDescription: "{{APP_NAME}}") {
                img.isTemplate = true
                button.image = img
            } else {
                button.title = "{{FALLBACK_GLYPH}}"
            }
        }

        let menu = NSMenu()
        let header = NSMenuItem(title: "{{APP_NAME}}", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())
        menu.addItem(item("Open {{APP_NAME}}", #selector(openApp), "o"))
        menu.addItem(item("Restart servers", #selector(restart), "r"))
        menu.addItem(.separator())
        menu.addItem(item("Quit (stop everything)", #selector(quitAll), "q"))
        statusItem.menu = menu
    }

    private func item(_ title: String, _ action: Selector, _ key: String) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
        i.target = self
        return i
    }

    private func runScript(_ path: String, wait: Bool = false) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/bash")
        p.arguments = [path]
        try? p.run()
        if wait { p.waitUntilExit() }
    }

    private func runCommand(_ cmd: String, wait: Bool = false) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/bash")
        p.arguments = ["-lc", cmd]
        try? p.run()
        if wait { p.waitUntilExit() }
    }

    @objc func openApp() {
        runCommand("/usr/bin/open -a '{{BROWSER}}' '{{OPEN_URL}}' "
                   + "|| /usr/bin/open '{{OPEN_URL}}'")
    }

    @objc func restart() {
        runCommand("'\(repoRoot)/scripts/stop.sh'; '\(repoRoot)/scripts/launch.sh'")
    }

    @objc func quitAll() {
        // Stop the servers, then quit the menu-bar app itself.
        runScript("\(repoRoot)/scripts/stop.sh", wait: true)
        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
