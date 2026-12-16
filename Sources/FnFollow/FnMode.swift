import AppKit

/// Which layer a keyboard's top row sends when fn is not held.
enum FnMode: String, Codable, Equatable, CustomStringConvertible {
    case mediaKeys
    case functionKeys

    var description: String {
        switch self {
        case .mediaKeys: "media keys"
        case .functionKeys: "F-keys"
        }
    }

    /// The SF Symbol that stands for this mode in the menu bar.
    var symbolName: String {
        switch self {
        case .mediaKeys: "sun.max"
        case .functionKeys: "fn"
        }
    }

    /// The menu-bar icon: the mode's symbol as a template image, or nil if this macOS has no such symbol.
    var menuBarImage: NSImage? {
        let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: description)
        image?.isTemplate = true
        return image
    }

    /// The fallback title when `menuBarImage` is missing.
    var menuBarTitle: String {
        switch self {
        case .mediaKeys: "☀︎"
        case .functionKeys: "fn"
        }
    }
}
