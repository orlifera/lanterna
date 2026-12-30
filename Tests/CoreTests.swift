import XCTest

final class CoreTests: XCTestCase {
    func testHowDark() {
        var s = AppState(); s.strength = 0.4; s.focusStrength = 0.7
        XCTAssertEqual(s.dim(app: "a", focusing: false), 0.4); XCTAssertEqual(s.dim(app: "a", focusing: true), 0.7)
        s.followFocus = false; XCTAssertEqual(s.dim(app: "a", focusing: true), 0.4)
        s.followFocus = true; s.focusStrength = 0.2; XCTAssertEqual(s.dim(app: nil, focusing: true), 0.4, "a focus session never makes it lighter")
        s.skipped = ["a"]; XCTAssertEqual(s.dim(app: "a", focusing: true), 0); XCTAssertEqual(s.dim(app: "b", focusing: false), 0.4)
        s.on = false; XCTAssertEqual(s.dim(app: "b", focusing: true), 0)
        s.on = true; s.strength = 5; XCTAssertEqual(s.dim(app: "b", focusing: false), 0.9)
    }
    func testMensolaFocus() {
        let f = MensolaFocus.parse(Data(#"{"data":{"focus":{"running":true,"endsAt":2000000,"left":5},"note":"x"},"other":1}"#.utf8))
        XCTAssertTrue(f.active(at: Date(timeIntervalSince1970: 1999))); XCTAssertFalse(f.active(at: Date(timeIntervalSince1970: 2001)))
        for bad in ["", "{}", #"{"data":{}}"#, #"{"data":{"focus":{"running":false,"endsAt":2000000}}}"#] { XCTAssertFalse(MensolaFocus.parse(Data(bad.utf8)).active(at: Date(timeIntervalSince1970: 1))) }
    }
    private func pane(_ id: Int, _ pid: Int32, layer: Int = 0, w: Double = 500, alpha: Double = 1) -> Pane { Pane(id: id, pid: pid, layer: layer, frame: CGRect(x: 0, y: 0, width: w, height: 400), alpha: alpha) }
    func testBrightWindow() {
        let l = [pane(1, 7, layer: 25), pane(2, 7, w: 40), pane(3, 7, alpha: 0), pane(4, 8), pane(5, 7), pane(6, 7)]
        XCTAssertEqual(Pane.bright(in: l, app: 7)?.id, 5); XCTAssertNil(Pane.bright(in: l, app: 9))
    }
    func testSheetsStayRightBehind() {
        let l = [pane(9, 1, layer: 25), pane(5, 7), pane(20, 1), pane(21, 1), pane(6, 8)]
        XCTAssertTrue(Pane.isRight(l, under: 5, mine: [20, 21])); XCTAssertFalse(Pane.isRight(l, under: 6, mine: [20, 21])); XCTAssertFalse(Pane.isRight([l[2], l[1], l[3]], under: 5, mine: [20, 21])); XCTAssertFalse(Pane.isRight(l, under: 99, mine: [20]))
    }
    func testStoreKeepsDefaults() throws {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); defer { try? FileManager.default.removeItem(at: d) }
        Store(folder: d).update { $0.on = false }; XCTAssertFalse(Store(folder: d).state.on)
        try Data(#"{"strength":0.5}"#.utf8).write(to: d.appendingPathComponent("state.json")); XCTAssertEqual(Store(folder: d).state.strength, 0.5); XCTAssertTrue(Store(folder: d).state.on)
    }
    func testADamagedFileIsKept() throws {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); defer { try? FileManager.default.removeItem(at: d) }
        try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        let file = d.appendingPathComponent("state.json"); try Data("oops".utf8).write(to: file)
        let s = Store(folder: d); XCTAssertEqual(s.state, AppState())
        var told = 0; s.onChange.append { told += 1 }
        s.update { $0.on = false }; s.update { $0.on = false }; XCTAssertEqual(told, 1, "the same value again is not a change")
        XCTAssertEqual(try String(contentsOf: file.appendingPathExtension("damaged"), encoding: .utf8), "oops"); XCTAssertFalse(Store(folder: d).state.on)
        XCTAssertEqual(try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int, 0o600)
    }
    func testAnEmptySettingsFileKeepsEveryDefault() throws { XCTAssertEqual(try JSONDecoder().decode(AppState.self, from: Data("{}".utf8)), AppState()) }
    func testReadsTheWindowListOfMacOS() {
        func w(_ id: Int, _ more: [String: Any] = [:]) -> [String: Any] { ["kCGWindowNumber": id, "kCGWindowOwnerPID": Int32(7), "kCGWindowLayer": 0, "kCGWindowBounds": ["X": 10, "Y": 20, "Width": 300, "Height": 200]].merging(more) { $1 } }
        var lost = w(3); lost["kCGWindowBounds"] = nil
        let l = Pane.read([w(1, ["kCGWindowAlpha": 0.5]), w(2), lost, w(4, ["kCGWindowBounds": ["X": 1]]), [:]])
        XCTAssertEqual(l, [Pane(id: 1, pid: 7, layer: 0, frame: CGRect(x: 10, y: 20, width: 300, height: 200), alpha: 0.5), Pane(id: 2, pid: 7, layer: 0, frame: CGRect(x: 10, y: 20, width: 300, height: 200), alpha: 1)])
    }
    func testAFocusTimerWithoutDetailsIsNotRunning() { for t in [#"{"data":{"focus":{}}}"#, #"{"data":{"focus":{"running":true}}}"#, #"{"data":{"focus":{"endsAt":2000000}}}"#] { XCTAssertFalse(MensolaFocus.parse(Data(t.utf8)).active(at: Date(timeIntervalSince1970: 1)), t) } }
}
