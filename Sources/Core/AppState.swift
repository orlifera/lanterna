import Foundation

struct AppState: Codable, Equatable {
    var on = true
    /// How dark the rest of the screen gets, from 0 to 1.
    var strength = 0.35
    /// The same, during a focus session in Mensola.
    var focusStrength = 0.65
    var followFocus = true
    /// Bundle ids of apps that nothing is dimmed for.
    var skipped: [String] = []
    init() {}
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self), o = AppState()
        on = try c.decodeIfPresent(Bool.self, forKey: .on) ?? o.on; strength = try c.decodeIfPresent(Double.self, forKey: .strength) ?? o.strength
        focusStrength = try c.decodeIfPresent(Double.self, forKey: .focusStrength) ?? o.focusStrength; followFocus = try c.decodeIfPresent(Bool.self, forKey: .followFocus) ?? o.followFocus
        skipped = try c.decodeIfPresent([String].self, forKey: .skipped) ?? []
    }
    /// How dark it should be now. 0 is no dimming at all.
    func dim(app: String?, focusing: Bool) -> Double {
        guard on, !(app.map(skipped.contains) ?? false) else { return 0 }
        return min(0.9, max(0, followFocus && focusing ? max(strength, focusStrength) : strength))
    }
}

/// The focus timer of Mensola, read from its settings file. Lanterna never writes there.
struct MensolaFocus: Equatable {
    var running = false, endsAt = Date.distantPast
    func active(at now: Date) -> Bool { running && now < endsAt }
    static func parse(_ d: Data) -> MensolaFocus {
        struct File: Decodable { struct Body: Decodable { struct Focus: Decodable { var running: Bool?; var endsAt: Double? }; var focus: Focus? }; var data: Body? }
        guard let f = (try? JSONDecoder().decode(File.self, from: d))?.data?.focus else { return MensolaFocus() }
        return MensolaFocus(running: f.running ?? false, endsAt: Date(timeIntervalSince1970: (f.endsAt ?? 0) / 1000))
    }
}
