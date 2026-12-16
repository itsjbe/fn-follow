import Foundation
import Observation
import os

/// The user's settings: the default mode, the per-app rules, and whether switching is off.
/// Saved in FnFollow's own UserDefaults; on the very first launch the rules are imported from Fluor.
@Observable
final class RuleBook {
    var defaultMode: FnMode {
        didSet {
            defaults.set(defaultMode.rawValue, forKey: Self.defaultModeKey)
            onChange?()
        }
    }

    /// While true, every keyboard stays on the default mode and the rules are not consulted.
    var isDisabled: Bool {
        didSet {
            defaults.set(isDisabled, forKey: Self.disabledKey)
            onChange?()
        }
    }

    /// Sorted by app name.
    private(set) var rules: [Rule] {
        didSet {
            saveRules()
            onChange?()
        }
    }

    /// Called after any of the three properties above changed.
    @ObservationIgnored var onChange: (() -> Void)?

    @ObservationIgnored private let defaults = UserDefaults.standard

    private static let defaultModeKey = "defaultMode"
    private static let disabledKey = "disabled"
    private static let rulesKey = "rules"
    private static let corruptRulesKey = "rules.corrupt"
    private static let log = Logger(subsystem: "local.fn-follow", category: "rules")

    init() {
        defaultMode = defaults.string(forKey: Self.defaultModeKey).flatMap(FnMode.init) ?? .mediaKeys
        isDisabled = defaults.bool(forKey: Self.disabledKey)
        if let data = defaults.data(forKey: Self.rulesKey) {
            do {
                rules = try JSONDecoder().decode([Rule].self, from: data)
            } catch {
                // Keep the unreadable data, so the next edit does not silently overwrite it.
                defaults.set(data, forKey: Self.corruptRulesKey)
                Self.log.error("cannot read saved rules, kept under \(Self.corruptRulesKey, privacy: .public): \(error.localizedDescription, privacy: .public)")
                rules = []
            }
        } else {
            rules = Self.sorted(Rule.fromFluor())
            saveRules()
            Self.log.info("first launch: imported \(self.rules.count) rule(s) from Fluor")
        }
    }

    func choice(for app: AppIdentity) -> AppChoice {
        AppChoice(rules.first { $0.app.key == app.key }?.mode)
    }

    /// The mode the keyboards should be in while `app` is in front.
    func mode(for app: AppIdentity?) -> FnMode {
        guard !isDisabled, let app else { return defaultMode }
        return choice(for: app).resolved(default: defaultMode)
    }

    /// Creates, changes or (for `.useDefault`) removes the rule for `app`.
    func setChoice(_ choice: AppChoice, for app: AppIdentity) {
        var updated = rules.filter { $0.app.key != app.key }
        if let mode = choice.fixedMode {
            updated.append(Rule(app: app, mode: mode))
        }
        rules = Self.sorted(updated)
    }

    func setMode(_ mode: FnMode, for rule: Rule) {
        setChoice(AppChoice(mode), for: rule.app)
    }

    func remove(_ rule: Rule) {
        setChoice(.useDefault, for: rule.app)
    }

    private func saveRules() {
        do {
            defaults.set(try JSONEncoder().encode(rules), forKey: Self.rulesKey)
        } catch {
            Self.log.error("cannot save rules: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static func sorted(_ rules: [Rule]) -> [Rule] {
        rules.sorted { $0.app.name.localizedCaseInsensitiveCompare($1.app.name) == .orderedAscending }
    }
}
