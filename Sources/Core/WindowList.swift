import CoreGraphics
import Foundation

/// One window on the screen, in the order from front to back.
struct Pane: Equatable {
    var id: Int, pid: Int32, layer: Int, frame: CGRect, alpha = 1.0

    /// macOS gives places and sizes to any app. Titles and contents would need a permission, and are not read.
    static func current() -> [Pane] {
        (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []).compactMap { w in
            guard let id = w[kCGWindowNumber as String] as? Int, let pid = w[kCGWindowOwnerPID as String] as? Int32, let layer = w[kCGWindowLayer as String] as? Int,
                  let b = w[kCGWindowBounds as String] as? NSDictionary, let r = CGRect(dictionaryRepresentation: b) else { return nil }
            return Pane(id: id, pid: pid, layer: layer, frame: r, alpha: w[kCGWindowAlpha as String] as? Double ?? 1)
        }
    }
    /// The window to keep bright: the front one of the active app. Tooltips and other small things do not count.
    static func bright(in all: [Pane], app: Int32) -> Pane? { all.first { $0.pid == app && $0.layer == 0 && $0.alpha > 0 && $0.frame.width >= 120 && $0.frame.height >= 80 } }
    /// Whether a layer already lies right under that window, or with nothing but other layers of ours between.
    static func isRight(_ all: [Pane], under id: Int, mine: Set<Int>) -> Bool {
        let l = all.filter { $0.layer == 0 }
        guard let k = l.firstIndex(where: { $0.id == id }) else { return false }
        return Set(l[(k + 1)...].prefix(mine.count).map(\.id)) == mine
    }
}
