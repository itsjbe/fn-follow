import AppKit

/// An app as the rules know it: a key that survives relaunches, plus a name and path for display.
struct AppIdentity: Codable, Hashable, Identifiable, Sendable {
    /// The bundle identifier, or the executable path for an app without one (Wine's wine64-preloader).
    let key: String
    let name: String
    let path: String

    var id: String { key }

    /// The app's icon, read from its path. A missing app gets the generic icon.
    var icon: NSImage { NSWorkspace.shared.icon(forFile: path) }

    init(key: String, name: String, path: String) {
        self.key = key
        self.name = name
        self.path = path
    }

    /// Nil for FnFollow itself and for a process that has neither bundle identifier nor executable.
    init?(_ app: NSRunningApplication) {
        guard app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return nil }
        let location = app.bundleIdentifier != nil ? app.bundleURL : app.executableURL
        guard let key = app.bundleIdentifier ?? app.executableURL?.path, let location else { return nil }
        self.init(
            key: key,
            name: app.localizedName ?? Self.name(ofAppAt: location.path),
            path: location.path
        )
    }

    /// The last path component without a trailing ".app".
    static func name(ofAppAt path: String) -> String {
        let url = URL(fileURLWithPath: path)
        return url.pathExtension == "app" ? url.deletingPathExtension().lastPathComponent : url.lastPathComponent
    }
}
