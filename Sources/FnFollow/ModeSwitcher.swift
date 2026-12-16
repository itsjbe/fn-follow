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
        frontmostApp = NSWorkspace.shared.frontmostApplication.flatMap { Self.identity(of: $0) }
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] notification in
            let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            MainActor.assumeIsolated { self?.activated(app) }
        }
        // macOS may reset the fn mode, and a keyboard its fn lock, over sleep.
        center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh(resend: true) }
        }
        rules.onChange = { [weak self] in self?.refresh() }
        refresh()
    }

    /// Puts every keyboard on the default mode, as when quitting.
    func restoreDefault() {
        apply(rules.defaultMode)
    }

    private func activated(_ app: NSRunningApplication?) {
        guard let identity = app.flatMap({ Self.identity(of: $0) }) else { return }
        frontmostApp = identity
        refresh()
    }

    /// The app as a frontmost-app candidate. Nil for FnFollow itself (its windows must not change the
    /// mode or the current app) and for accessory or background apps such as launcher pop-ups.
    private static func identity(of app: NSRunningApplication) -> AppIdentity? {
        guard app.activationPolicy == .regular else { return nil }
        return AppIdentity(app)
    }

    private func refresh(resend: Bool = false) {
        apply(rules.mode(for: frontmostApp), resend: resend)
    }

    private func apply(_ mode: FnMode, resend: Bool = false) {
        self.mode = mode
        appleKeyboards.apply(mode)
        logitechKeyboards.apply(mode, resend: resend)
    }
}
