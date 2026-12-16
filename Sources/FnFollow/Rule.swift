import Foundation

/// One app pinned to a mode.
struct Rule: Codable, Hashable, Identifiable {
    let app: AppIdentity
    var mode: FnMode

    var id: String { app.key }
}

extension Rule {
    /// The rules Fluor has saved (`AppRules` in its preferences), for the one-time import.
    /// Each entry is `{id, path, behavior}`; behavior 1 is media keys, 2 is F-keys, anything else no rule.
    static func fromFluor() -> [Rule] {
        let value = CFPreferencesCopyAppValue("AppRules" as CFString, "com.pyrolyse.Fluor" as CFString)
        guard let entries = value as? [[String: Any]] else { return [] }
        return entries.compactMap { entry in
            guard
                let id = entry["id"] as? String,
                let path = entry["path"] as? String,
                let behavior = entry["behavior"] as? Int
            else { return nil }
            let mode: FnMode
            switch behavior {
            case 1: mode = .mediaKeys
            case 2: mode = .functionKeys
            default: return nil
            }
            let app = AppIdentity(key: id.contains(".") ? id : path, name: AppIdentity.name(ofAppAt: path), path: path)
            return Rule(app: app, mode: mode)
        }
    }
}
