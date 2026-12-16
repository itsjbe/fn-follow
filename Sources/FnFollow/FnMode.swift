import Foundation
import IOKit

/// Which layer a keyboard's top row sends when fn is not held.
enum FnMode: Equatable, CustomStringConvertible {
    case functionKeys
    case mediaKeys

    /// The mode macOS applies right now: `HIDFKeyMode` in IOHIDSystem's `HIDParameters`.
    /// Fluor flips it each time the frontmost app changes; nil if it cannot be read.
    static func system() -> FnMode? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOHIDSystem"))
        guard service != IO_OBJECT_NULL else { return nil }
        defer { IOObjectRelease(service) }
        guard
            let property = IORegistryEntryCreateCFProperty(service, "HIDParameters" as CFString, kCFAllocatorDefault, 0),
            let parameters = property.takeRetainedValue() as? [String: Any],
            let value = parameters["HIDFKeyMode"] as? Int
        else { return nil }
        return value == 0 ? .mediaKeys : .functionKeys
    }

    var description: String {
        switch self {
        case .functionKeys: "F-keys"
        case .mediaKeys: "media keys"
        }
    }
}
