import AppKit
import os

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var switcher: ModeSwitcher?
    private var statusMenu: StatusMenu?
    private var terminateSignal: DispatchSourceSignal?

    private static let lastRelaunchKey = "lastRelaunch"
    private static let minimumRelaunchGap: TimeInterval = 60
    private static let log = Logger(subsystem: "local.fn-follow", category: "app")

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !Self.anotherInstanceIsRunning else { exit(0) }

        let rules = RuleBook()
        let logitechKeyboards = LogitechKeyboards()
        let switcher = ModeSwitcher(rules: rules, logitechKeyboards: logitechKeyboards)
        statusMenu = StatusMenu(
            rules: rules, switcher: switcher, logitechKeyboards: logitechKeyboards, loginItem: LoginItem()
        )
        self.switcher = switcher
        logitechKeyboards.onPermissionNotHonoured = { [weak self] in self?.relaunch() }
        logitechKeyboards.start()
        switcher.start()

        // `launchctl bootout` and logout send SIGTERM; quit through the normal path so the keyboards are reset.
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler { NSApp.terminate(nil) }
        source.resume()
        terminateSignal = source
    }

    func applicationWillTerminate(_ notification: Notification) {
        switcher?.restoreDefault()
    }

    /// Quits and starts a fresh copy, which is the only process macOS lets use a newly granted
    /// Input Monitoring permission. At most once a minute, so a refusal that persists cannot loop.
    private func relaunch() {
        let defaults = UserDefaults.standard
        if let last = defaults.object(forKey: Self.lastRelaunchKey) as? Date,
           Date.now.timeIntervalSince(last) < Self.minimumRelaunchGap {
            Self.log.info("Input Monitoring granted but still refused; relaunched recently, only retrying")
            return
        }
        defaults.set(Date.now, forKey: Self.lastRelaunchKey)

        // The path is an argument ($1), never part of the script text.
        let helper = Process()
        helper.executableURL = URL(filePath: "/bin/sh")
        helper.arguments = ["-c", "sleep 1; /usr/bin/open \"$1\"", "sh", Bundle.main.bundlePath]
        do {
            try helper.run()
        } catch {
            Self.log.error("cannot relaunch: \(error.localizedDescription, privacy: .public)")
            return
        }
        Self.log.info("Input Monitoring granted; relaunching to use it")
        NSApp.terminate(nil)
    }

    private static var anotherInstanceIsRunning: Bool {
        guard let identifier = Bundle.main.bundleIdentifier else { return false }
        return NSRunningApplication.runningApplications(withBundleIdentifier: identifier)
            .contains { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }
    }
}
