/// What the user picked for one app: its own mode, or whatever the default mode is.
enum AppChoice: Hashable {
    case useDefault
    case mediaKeys
    case functionKeys

    init(_ mode: FnMode?) {
        switch mode {
        case nil: self = .useDefault
        case .mediaKeys?: self = .mediaKeys
        case .functionKeys?: self = .functionKeys
        }
    }

    /// The mode this choice pins the app to, nil for `useDefault`.
    var fixedMode: FnMode? {
        switch self {
        case .useDefault: nil
        case .mediaKeys: .mediaKeys
        case .functionKeys: .functionKeys
        }
    }

    func resolved(default defaultMode: FnMode) -> FnMode {
        fixedMode ?? defaultMode
    }
}
