import AppKit
import SwiftUI

/// The status-bar item and its menu, laid out like Fluor's, rebuilt each time it opens.
final class StatusMenu: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let rules: RuleBook
    private let switcher: ModeSwitcher
    private let logitechKeyboards: LogitechKeyboards
    private let loginItem: LoginItem
    private let rulesWindow: ContentWindow
    private let runningAppsWindow: ContentWindow

    private static let inputMonitoringURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
    )!

    init(rules: RuleBook, switcher: ModeSwitcher, logitechKeyboards: LogitechKeyboards, loginItem: LoginItem) {
        self.rules = rules
        self.switcher = switcher
        self.logitechKeyboards = logitechKeyboards
        self.loginItem = loginItem
        rulesWindow = ContentWindow(
            title: "Rules", size: NSSize(width: 460, height: 360), content: RulesView(rules: rules)
        )
        let runningApps = RunningApps()
        runningAppsWindow = ContentWindow(
            title: "Running applications", size: NSSize(width: 460, height: 420),
            content: RunningAppsView(runningApps: runningApps, rules: rules)
        )
        super.init()

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        trackMode()
    }

    /// Redraws the menu-bar icon now and each time the mode in effect changes.
    private func trackMode() {
        withObservationTracking {
            updateIcon(for: switcher.mode)
        } onChange: { [weak self] in
            // Fires just before the change lands; look again once it has.
            Task { @MainActor in self?.trackMode() }
        }
    }

    private func updateIcon(for mode: FnMode) {
        guard let button = statusItem.button else { return }
        if let image = mode.menuBarImage {
            button.image = image
            button.title = ""
        } else {
            button.image = nil
            button.title = mode.menuBarTitle
        }
    }

    // MARK: NSMenuDelegate

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        if logitechKeyboards.needsPermission {
            menu.addItem(item("Allow Input Monitoring…", action: #selector(openInputMonitoring)))
            menu.addItem(.separator())
        }

        menu.addItem(rowItem(DefaultModeRow(rules: rules)))
        menu.addItem(.separator())

        if let app = switcher.frontmostApp {
            menu.addItem(rowItem(FrontmostAppRow(app: app, rules: rules)))
            menu.addItem(.separator())
        }

        menu.addItem(item("Manage rules…", symbol: "list.bullet", action: #selector(showRules)))
        menu.addItem(item("Running applications…", symbol: "macwindow.on.rectangle", action: #selector(showRunningApps)))
        menu.addItem(.separator())

        let login = item("Start FnFollow at login", action: #selector(toggleLogin))
        login.state = loginItem.isEnabled ? .on : .off
        menu.addItem(login)
        let disabled = item("Disabled", action: #selector(toggleDisabled))
        disabled.state = rules.isDisabled ? .on : .off
        menu.addItem(disabled)
        menu.addItem(.separator())

        menu.addItem(item("About FnFollow", action: #selector(showAbout)))
        menu.addItem(item("Quit FnFollow", action: #selector(NSApplication.terminate(_:)), key: "q", target: NSApp))
    }

    // MARK: Items

    private func item(
        _ title: String, symbol: String? = nil, action: Selector, key: String = "", target: AnyObject? = nil
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target ?? self
        if let symbol {
            item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        }
        return item
    }

    private func rowItem(_ row: some View) -> NSMenuItem {
        let hostingView = NSHostingView(rootView: row)
        hostingView.frame.size = hostingView.fittingSize
        let item = NSMenuItem()
        item.view = hostingView
        return item
    }

    // MARK: Actions

    @objc private func openInputMonitoring() {
        NSWorkspace.shared.open(Self.inputMonitoringURL)
    }

    @objc private func showRules() {
        rulesWindow.show()
    }

    @objc private func showRunningApps() {
        runningAppsWindow.show()
    }

    @objc private func toggleLogin() {
        loginItem.isEnabled.toggle()
    }

    @objc private func toggleDisabled() {
        rules.isDisabled.toggle()
    }

    @objc private func showAbout() {
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(nil)
    }
}
