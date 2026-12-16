import AppKit
import Observation

/// The regular apps that are running now (not FnFollow), kept live while the list is shown.
@Observable
final class RunningApps {
    private(set) var apps: [AppIdentity] = []

    init() {
        reload()
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.reload() }
            }
        }
    }

    func reload() {
        let running = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { AppIdentity($0) }
        apps = Dictionary(running.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first }).values
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
