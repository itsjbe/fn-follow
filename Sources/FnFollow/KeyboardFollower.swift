import AppKit
import IOKit.hid
import os

/// Keeps every connected Logitech keyboard's fn lock equal to the mode macOS applies (which Fluor
/// sets per app), so the keyboard itself sends media keys or F-keys and nothing has to remap them.
final class KeyboardFollower {
    private let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    private var keyboards: [ObjectIdentifier: LogitechKeyboard] = [:]
    private var mode: FnMode?
    private var pollTimer: Timer?

    private static let logitechVendorID = 0x046D
    private static let pollInterval: TimeInterval = 1
    /// Fluor reacts to the same app switch; read the mode once it has had time to flip it.
    private static let readDelaysAfterSwitch: [TimeInterval] = [0.1, 0.35]
    private static let log = Logger(subsystem: "local.fn-follow", category: "follower")

    func start() {
        // Ask for Input Monitoring: this lists FnFollow in System Settings and shows the prompt.
        if IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) != kIOHIDAccessTypeGranted {
            IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
        }
        IOHIDManagerSetDeviceMatching(manager, [
            kIOHIDVendorIDKey: Self.logitechVendorID,
            kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
            kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard,
        ] as CFDictionary)
        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(manager, { context, _, _, device in
            guard let context else { return }
            let follower = Unmanaged<KeyboardFollower>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { follower.attach(device) }
        }, context)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, { context, _, _, device in
            guard let context else { return }
            let follower = Unmanaged<KeyboardFollower>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { follower.detach(device) }
        }, context)
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)

        let result = IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        if result != kIOReturnSuccess {
            // 0xe00002e2: no Input Monitoring permission. 0xe00002c5: another app (Karabiner) has seized it.
            // Exit and let launchd (KeepAlive) start a fresh process, which picks up a permission
            // granted in the meantime. launchd throttles restarts to one per 10 seconds.
            Self.log.error("cannot open keyboards: 0x\(String(UInt32(bitPattern: result), radix: 16), privacy: .public); exiting")
            exit(EXIT_FAILURE)
        }

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.frontmostAppChanged() }
        }
        pollTimer = Timer.scheduledTimer(withTimeInterval: Self.pollInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        refresh()
    }

    private func frontmostAppChanged() {
        for delay in Self.readDelaysAfterSwitch {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                MainActor.assumeIsolated { self?.refresh() }
            }
        }
    }

    private func refresh() {
        guard let current = FnMode.system() else { return }
        if current != mode {
            mode = current
            Self.log.info("macOS fn mode: \(current.description, privacy: .public)")
        }
        for keyboard in keyboards.values { keyboard.apply(current) }
    }

    private func attach(_ device: IOHIDDevice) {
        let keyboard = LogitechKeyboard(device: device)
        keyboards[ObjectIdentifier(device)] = keyboard
        Self.log.info("connected: \(keyboard.name, privacy: .public)")
        if let mode { keyboard.apply(mode) }
    }

    private func detach(_ device: IOHIDDevice) {
        guard let keyboard = keyboards.removeValue(forKey: ObjectIdentifier(device)) else { return }
        keyboard.detach()
        Self.log.info("disconnected: \(keyboard.name, privacy: .public)")
    }
}
