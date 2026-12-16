import AppKit
import SwiftUI

/// A titled window around a SwiftUI view, created once and brought back each time it is shown.
final class ContentWindow {
    private let window: NSWindow

    init(title: String, size: NSSize, content: some View) {
        window = NSWindow(contentViewController: NSHostingController(rootView: content))
        window.title = title
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.isReleasedWhenClosed = false
        window.setContentSize(size)
        window.contentMinSize = NSSize(width: 360, height: 200)
        window.center()
    }

    func show() {
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }
}
