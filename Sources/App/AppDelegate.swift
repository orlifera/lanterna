import AppKit
import Carbon
import SwiftUI

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private var item: NSStatusItem?
    private let popover = NSPopover()

    func applicationDidFinishLaunching(_ n: Notification) {
        if customData == nil, let id = Bundle.main.bundleIdentifier, NSRunningApplication.runningApplications(withBundleIdentifier: id).contains(where: { $0 != .current }) { NSApp.terminate(nil); return }
        #if DEBUG
        if let p = ProcessInfo.processInfo.environment["LANTERNA_SNAPSHOT"], customData != nil { Snapshot.take(to: p); return }
        #endif
        Dimmer.shared.start()
        let i = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength); i.button?.target = self; i.button?.action = #selector(toggle); item = i; icon()
        store.onChange.append { [weak self] in self?.icon() }
        popover.behavior = .transient; popover.contentViewController = NSHostingController(rootView: PanelView())
        HotKey.register(kVK_ANSI_L, controlKey | optionKey) { store.update { $0.on.toggle() } }
        #if DEBUG
        if let p = ProcessInfo.processInfo.environment["LANTERNA_REPORT"] { DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { try? Dimmer.shared.report.write(toFile: p, atomically: true, encoding: .utf8); exit(0) } }
        #endif
    }
    private func icon() { item?.button?.image = NSImage(systemSymbolName: store.state.on ? "lightbulb.max.fill" : "lightbulb", accessibilityDescription: store.state.on ? "Lanterna, on" : "Lanterna, off") }
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool { toggle(); return false }
    @objc private func toggle() {
        if popover.isShown { popover.performClose(nil) } else if let b = item?.button { NSApp.activate(); popover.show(relativeTo: b.bounds, of: b, preferredEdge: .minY) }
    }
}
