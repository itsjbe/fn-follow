import Foundation
import IOKit.hid
import os

/// A Logitech keyboard spoken to over HID++ 2.0, whose fn lock we set.
///
/// The fn lock is feature 0x40A3 ("Fn inversion"): state 1 makes the top row send the printed media
/// actions, state 0 makes it send F1-F12. It is the same switch as fn+Esc on the keyboard.
/// The feature's index differs per keyboard, so it is looked up first through the root feature.
final class LogitechKeyboard {
    let name: String
    private let device: IOHIDDevice
    private let reportBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 64)
    private var lookup = Lookup.pending
    private var wanted: FnMode?
    /// The mode last sent, so each switch goes out once; cleared when a send fails, to retry.
    private var sent: FnMode?

    private enum Lookup {
        case pending
        case found(featureIndex: UInt8)
        case unsupported
    }

    private static let longReport: UInt8 = 0x11
    private static let longReportLength = 20
    private static let receiverIndex: UInt8 = 0xFF       // device itself, not behind a receiver
    private static let softwareID: UInt8 = 0x0B          // tags our requests; Options+ uses others
    private static let rootFeatureIndex: UInt8 = 0x00
    private static let errorFeatureIndex: UInt8 = 0xFF
    private static let fnInversionFeature: UInt16 = 0x40A3
    private static let currentHost: UInt8 = 0xFF         // Easy-Switch channel in use right now

    private static let log = Logger(subsystem: "local.fn-follow", category: "keyboard")

    init(device: IOHIDDevice) {
        self.device = device
        name = IOHIDDeviceGetProperty(device, kIOHIDProductKey as CFString) as? String ?? "Logitech keyboard"
        IOHIDDeviceRegisterInputReportCallback(
            device, reportBuffer, 64,
            { context, _, _, _, _, report, length in
                guard let context else { return }
                let keyboard = Unmanaged<LogitechKeyboard>.fromOpaque(context).takeUnretainedValue()
                let bytes = Array(UnsafeBufferPointer(start: report, count: length))
                MainActor.assumeIsolated { keyboard.handle(reply: bytes) }
            },
            Unmanaged.passUnretained(self).toOpaque()
        )
        let id = Self.fnInversionFeature
        send(featureIndex: Self.rootFeatureIndex, function: 0, parameters: [UInt8(id >> 8), UInt8(id & 0xFF)])
    }

    /// Call before dropping the keyboard, so the HID callback no longer points at it.
    func detach() {
        IOHIDDeviceRegisterInputReportCallback(device, reportBuffer, 64, nil, nil)
    }

    isolated deinit {
        reportBuffer.deallocate()
    }

    /// Sets the keyboard's fn lock to `mode`, once the feature is found. Repeats are free, unless
    /// `resend` is true (after wake, when the keyboard may have forgotten what was sent).
    func apply(_ mode: FnMode, resend: Bool = false) {
        wanted = mode
        guard case .found(let index) = lookup, resend || sent != mode else { return }
        sent = mode
        if !send(featureIndex: index, function: 1, parameters: [Self.currentHost, mode == .mediaKeys ? 1 : 0]) {
            sent = nil
        }
    }

    @discardableResult
    private func send(featureIndex: UInt8, function: UInt8, parameters: [UInt8]) -> Bool {
        var report = [UInt8](repeating: 0, count: Self.longReportLength)
        report[0] = Self.longReport
        report[1] = Self.receiverIndex
        report[2] = featureIndex
        report[3] = function << 4 | Self.softwareID
        report.replaceSubrange(4 ..< 4 + parameters.count, with: parameters)
        let result = IOHIDDeviceSetReport(device, kIOHIDReportTypeOutput, CFIndex(Self.longReport), report, report.count)
        if result != kIOReturnSuccess {
            Self.log.error("\(self.name, privacy: .public): send failed 0x\(String(UInt32(bitPattern: result), radix: 16), privacy: .public)")
            return false
        }
        return true
    }

    private func handle(reply: [UInt8]) {
        guard reply.count >= 7, reply[0] == Self.longReport else { return }

        // Error reply: [11, FF, FF, feature index, function|swid, error code].
        if reply[2] == Self.errorFeatureIndex {
            guard reply[4] & 0x0F == Self.softwareID else { return }
            Self.log.error("\(self.name, privacy: .public): HID++ error \(reply[5]) for feature index \(reply[3])")
            if case .pending = lookup { lookup = .unsupported }
            return
        }
        guard reply[3] & 0x0F == Self.softwareID else { return }   // someone else's reply
        let function = reply[3] >> 4

        switch (lookup, reply[2], function) {
        case (.pending, Self.rootFeatureIndex, 0):
            let index = reply[4]
            guard index != 0 else {
                lookup = .unsupported
                Self.log.info("\(self.name, privacy: .public): no fn lock feature, ignored")
                return
            }
            lookup = .found(featureIndex: index)
            Self.log.info("\(self.name, privacy: .public): fn lock is feature index \(index)")
            if let wanted { apply(wanted) }

        case (.found(let featureIndex), let replyIndex, 1) where replyIndex == featureIndex:
            let state: FnMode = reply[5] == 1 ? .mediaKeys : .functionKeys
            Self.log.info("\(self.name, privacy: .public): now \(state.description, privacy: .public)")

        default:
            break
        }
    }
}
