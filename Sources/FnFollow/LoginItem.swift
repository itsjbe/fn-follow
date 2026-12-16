import Foundation
import os

/// Starting FnFollow at login, done with a launchd agent whose plist the app writes itself.
/// The choice is kept in UserDefaults; the plist follows it. `KeepAlive` is "unless it exited
/// cleanly", so Quit stays quit but a crash restarts the app.
struct LoginItem {
    private let defaults = UserDefaults.standard

    private static let preferenceKey = "startAtLogin"
    private static let label = "local.fn-follow"
    private static let log = Logger(subsystem: "local.fn-follow", category: "login")

    private static var plistURL: URL {
        URL.homeDirectory.appending(path: "Library/LaunchAgents/\(label).plist")
    }

    var isEnabled: Bool {
        get { defaults.bool(forKey: Self.preferenceKey) }
        nonmutating set {
            defaults.set(newValue, forKey: Self.preferenceKey)
            writeOrRemovePlist()
        }
    }

    /// On the very first launch turns it on; afterwards, if it is on, rewrites the plist so that
    /// its path to the executable stays current.
    init() {
        if defaults.object(forKey: Self.preferenceKey) == nil {
            defaults.set(true, forKey: Self.preferenceKey)
        }
        writeOrRemovePlist()
    }

    private func writeOrRemovePlist() {
        let url = Self.plistURL
        if !isEnabled {
            try? FileManager.default.removeItem(at: url)
            return
        }
        guard let executable = Bundle.main.executablePath else { return }
        let agent: [String: Any] = [
            "Label": Self.label,
            "ProgramArguments": [executable],
            "RunAtLoad": true,
            "KeepAlive": ["SuccessfulExit": false],
            "ProcessType": "Interactive",
            // The relaunch helper must outlive this process when launchd started it.
            "AbandonProcessGroup": true,
            "LimitLoadToSessionType": "Aqua",
        ]
        do {
            let data = try PropertyListSerialization.data(fromPropertyList: agent, format: .xml, options: 0)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
        } catch {
            Self.log.error("cannot write \(url.path, privacy: .public): \(error.localizedDescription, privacy: .public)")
        }
    }
}
