import Foundation
import IOKit
import IOKit.hid
import os

/// The MacBook's own keyboard (and any Apple keyboard): they follow macOS's fn mode, which is
/// `HIDFKeyMode` in IOHIDSystem's parameters. This sets it the way Fluor does.
struct AppleKeyboards {
    private static let parameterName = "HIDFKeyMode" as CFString
    private static let log = Logger(subsystem: "local.fn-follow", category: "apple")

    /// 0 makes the top row send media keys, 1 makes it send F1-F12.
    func apply(_ mode: FnMode) {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass))
        guard service != IO_OBJECT_NULL else {
            Self.log.error("IOHIDSystem not found")
            return
        }
        defer { IOObjectRelease(service) }

        var connection: io_connect_t = IO_OBJECT_NULL
        let opened = IOServiceOpen(service, mach_task_self_, UInt32(kIOHIDParamConnectType), &connection)
        guard opened == kIOReturnSuccess else {
            Self.log.error("cannot open IOHIDSystem: 0x\(String(UInt32(bitPattern: opened), radix: 16), privacy: .public)")
            return
        }
        defer { IOServiceClose(connection) }

        let value = NSNumber(value: mode == .functionKeys ? 1 : 0)
        let result = IOHIDSetCFTypeParameter(connection, Self.parameterName, value)
        if result != kIOReturnSuccess {
            Self.log.error("cannot set HIDFKeyMode: 0x\(String(UInt32(bitPattern: result), radix: 16), privacy: .public)")
        }
    }
}
