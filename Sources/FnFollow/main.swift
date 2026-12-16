import AppKit

// A background agent with no Dock icon (LSUIElement in Info.plist); its only UI is the status-bar menu.
let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.run()
