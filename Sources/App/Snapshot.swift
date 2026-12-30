#if DEBUG
import AppKit
import SwiftUI

/// Draws the panel into a file without showing it, for the pictures in the README. Not part of release builds.
@MainActor enum Snapshot {
    static func take(to path: String) {
        Dimmer.shared.sample()
        let v = NSHostingView(rootView: PanelView().background(Color(nsColor: .windowBackgroundColor))), w = NSWindow(contentRect: CGRect(origin: .zero, size: v.fittingSize), styleMask: .borderless, backing: .buffered, defer: false)
        w.contentView = v; Shot.save(w, to: path, fit: true)
    }
}
#endif
