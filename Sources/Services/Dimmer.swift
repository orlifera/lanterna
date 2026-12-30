import AppKit
import Observation

/// One dark sheet per screen, kept right behind the window in use.
@MainActor @Observable final class Dimmer {
    static let shared = Dimmer()
    private(set) var focus = MensolaFocus()
    private(set) var app: NSRunningApplication?
    var focusing: Bool { focus.active(at: .now) }
    @ObservationIgnored private var sheets: [NSWindow] = []
    @ObservationIgnored private var under: Int?
    @ObservationIgnored private var level = 0.0
    @ObservationIgnored private var stamp: Date?
    @ObservationIgnored private let mensola = ProcessInfo.processInfo.environment["LANTERNA_MENSOLA"].map { URL(fileURLWithPath: $0) }
        ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Mensola/state.json")

    func start() {
        build(); readFocus()
        store.onChange.append { [weak self] in self?.update() }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { _ in MainActor.assumeIsolated { Dimmer.shared.build() } }
        for n in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(forName: n, object: nil, queue: .main) { _ in MainActor.assumeIsolated { Dimmer.shared.update() } }
        }
        // macOS does not tell other apps when a window comes to the front inside an app, so look a few times a second.
        every(0.25) { [weak self] in self?.update() }; every(3) { [weak self] in self?.readFocus() }
    }
    private func build() {
        sheets.forEach { $0.orderOut(nil) }; level = 0; under = nil
        sheets = NSScreen.screens.map { s in
            let w = NSWindow(contentRect: s.frame, styleMask: .borderless, backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false; w.isOpaque = false; w.backgroundColor = .black; w.alphaValue = 0; w.hasShadow = false; w.ignoresMouseEvents = true
            w.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle, .fullScreenNone]; w.setFrame(s.frame, display: false); return w
        }
        update()
    }
    private func readFocus() {
        let d = (try? FileManager.default.attributesOfItem(atPath: mensola.path))?[.modificationDate] as? Date
        if d != stamp { stamp = d; let f = (try? Data(contentsOf: mensola)).map(MensolaFocus.parse) ?? MensolaFocus(); if f != focus { focus = f } }
    }
    func update() {
        let me = ProcessInfo.processInfo.processIdentifier, front = NSWorkspace.shared.frontmostApplication
        if let front, front.processIdentifier != me, app != front { app = front }
        let want = store.state.dim(app: front?.bundleIdentifier, focusing: focusing)
        guard want > 0 || level > 0 else { return } // switched off: do no work at all
        let all = want > 0 ? Pane.onScreen() : [], target = front.flatMap { Pane.bright(in: all, app: $0.processIdentifier) }
        guard want > 0, let target else { fade(to: 0); return }
        if level == 0 { sheets.forEach { $0.orderFrontRegardless() } }
        if level == 0 || target.id != under || !Pane.isRight(all, under: target.id, mine: Set(sheets.map(\.windowNumber))) {
            sheets.forEach { $0.order(.below, relativeTo: target.id) }; under = target.id
        }
        fade(to: want)
    }
    private func fade(to v: Double) {
        guard v != level else { return }; level = v
        NSAnimationContext.runAnimationGroup({ c in
            c.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.25
            sheets.forEach { $0.animator().alphaValue = v }
        }, completionHandler: { MainActor.assumeIsolated { if self.level == 0 { self.sheets.forEach { $0.orderOut(nil) } } } })
    }
    #if DEBUG
    /// For the pictures: Finder is in front, and nothing is dimmed.
    func sample() { app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first; readFocus() }
    var report: String { let l = Pane.onScreen().filter { $0.layer == 0 }.map(\.id); return "level \(level) under \(under.flatMap { l.firstIndex(of: $0) } ?? -1) sheets \(sheets.map { l.firstIndex(of: $0.windowNumber) ?? -1 }) alpha \(sheets.map(\.alphaValue)) focusing \(focusing)" }
    #endif
}

extension Pane {
    /// macOS gives places and sizes to any app. Titles and contents would need a permission, and are not read.
    static func onScreen() -> [Pane] { read(CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []) }
}
