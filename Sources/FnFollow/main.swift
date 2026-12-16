import AppKit

// A background agent with no window or Dock icon (LSUIElement in Info.plist).
let follower = KeyboardFollower()
follower.start()
NSApplication.shared.run()
