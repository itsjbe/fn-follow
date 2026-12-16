import AppKit
import Observation

/// Decides the fn mode from the frontmost app and the rules, and applies it to every keyboard
/// the moment the frontmost app changes.
@Observable
final class ModeSwitcher {
    /// The app in front, ignoring FnFollow itself. Nil until some other app has been activated.
    private(set) var frontmostApp: AppIdentity?
    /// The mode currently in effect.
    private(set) var mode: FnMode

    @ObservationIgnored private let rules: RuleBook
    @ObservationIgnored private let appleKeyboards = AppleKeyboards()
    @ObservationIgnored private let logitechKeyboards: LogitechKeyboards

    init(rules: RuleBook, logitechKeyboards: LogitechKeyboards) {
        self.rules = rules
        self.logitechKeyboards = logitechKeyboards
        mode = rules.defaultMode
    }

    func start() {
        frontmostApp = NSWorkspace.shared.frontmostApplication.flatMap { AppIdentity($0) }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] notification in
            let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            MainActor.assumeIsolated { self?.activated(app) }
        }
        rules.onChange = { [weak self] in self?.refresh() }
        refresh()
    }

    /// Puts every keyboard on the default mode, as when quitting.
    func restoreDefault() {
        apply(rules.defaultMode)
    }

    private func activated(_ app: NSRunningApplication?) {
        // FnFollow's own windows must not change the mode or the current app.
        guard let identity = app.flatMap({ AppIdentity($0) }) else { return }
        frontmostApp = identity
        refresh()
    }

    private func refresh() {
        apply(rules.mode(for: frontmostApp))
    }

    private func apply(_ mode: FnMode) {
        self.mode = mode
        appleKeyboards.apply(mode)
        logitechKeyboards.apply(mode)
    }
}
