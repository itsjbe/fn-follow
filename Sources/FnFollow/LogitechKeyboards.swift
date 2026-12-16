import Foundation
import IOKit.hid
import os

/// Every connected Logitech keyboard, found through an IOHIDManager, each kept on the wanted fn mode.
///
/// Opening the manager needs Input Monitoring, and fails while another app (Karabiner) holds the
/// keyboard exclusively. Until it opens, it is retried every few seconds, so a permission granted
/// later takes effect without a restart.
final class LogitechKeyboards {
    private var manager: IOHIDManager?
    private var keyboards: [ObjectIdentifier: LogitechKeyboard] = [:]
    private var wanted: FnMode?
    private var retryTimer: Timer?
    private var lastFailure: IOReturn?

    private static let logitechVendorID = 0x046D
    private static let retryInterval: TimeInterval = 3
    private static let log = Logger(subsystem: "local.fn-follow", category: "logitech")

    /// True while Input Monitoring is not granted, so the keyboards cannot be reached.
    var needsPermission: Bool {
        IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) != kIOHIDAccessTypeGranted
    }

    func start() {
        // Ask for Input Monitoring: this lists FnFollow in System Settings and shows the prompt.
        if needsPermission {
            IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
        }
        connect()
    }

    /// Sets every connected keyboard to `mode`, and any that connects later.
    func apply(_ mode: FnMode) {
        wanted = mode
        for keyboard in keyboards.values { keyboard.apply(mode) }
    }

    private func connect() {
        retryTimer?.invalidate()
        retryTimer = nil

        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatching(manager, [
            kIOHIDVendorIDKey: Self.logitechVendorID,
            kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
            kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard,
        ] as CFDictionary)
        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(manager, { context, _, _, device in
            guard let context else { return }
            let keyboards = Unmanaged<LogitechKeyboards>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { keyboards.attach(device) }
        }, context)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, { context, _, _, device in
            guard let context else { return }
            let keyboards = Unmanaged<LogitechKeyboards>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { keyboards.detach(device) }
        }, context)
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)

        let result = IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        guard result == kIOReturnSuccess else {
            // Drop the failed manager before the run loop can deliver anything from it.
            IOHIDManagerRegisterDeviceMatchingCallback(manager, nil, nil)
            IOHIDManagerRegisterDeviceRemovalCallback(manager, nil, nil)
            IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            // 0xe00002e2: no Input Monitoring permission. 0xe00002c5: another app (Karabiner) has seized it.
            if result != lastFailure {
                lastFailure = result
                Self.log.error("cannot open keyboards: 0x\(String(UInt32(bitPattern: result), radix: 16), privacy: .public); retrying every \(Int(Self.retryInterval)) s")
            }
            retryTimer = Timer.scheduledTimer(withTimeInterval: Self.retryInterval, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated { self?.connect() }
            }
            return
        }
        self.manager = manager
        lastFailure = nil
        Self.log.info("listening for Logitech keyboards")
    }

    private func attach(_ device: IOHIDDevice) {
        let keyboard = LogitechKeyboard(device: device)
        keyboards[ObjectIdentifier(device)] = keyboard
        Self.log.info("connected: \(keyboard.name, privacy: .public)")
        if let wanted { keyboard.apply(wanted) }
    }

    private func detach(_ device: IOHIDDevice) {
        guard let keyboard = keyboards.removeValue(forKey: ObjectIdentifier(device)) else { return }
        keyboard.detach()
        Self.log.info("disconnected: \(keyboard.name, privacy: .public)")
    }
}
