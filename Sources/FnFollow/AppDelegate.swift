import AppKit
import IOKit.hid

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var switcher: ModeSwitcher?
    private var statusMenu: StatusMenu?
    private var terminateSignal: DispatchSourceSignal?

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !Self.anotherInstanceIsRunning else { exit(0) }

        let rules = RuleBook()
        let logitechKeyboards = LogitechKeyboards()
        let switcher = ModeSwitcher(rules: rules, logitechKeyboards: logitechKeyboards)
        statusMenu = StatusMenu(
            rules: rules, switcher: switcher, logitechKeyboards: logitechKeyboards, loginItem: LoginItem()
        )
        self.switcher = switcher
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

    private static var anotherInstanceIsRunning: Bool {
        guard let identifier = Bundle.main.bundleIdentifier else { return false }
        return NSRunningApplication.runningApplications(withBundleIdentifier: identifier)
            .contains { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }
    }
}
