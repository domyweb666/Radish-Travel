// 小提醒什麼時候出現（Hints.swift），和 seoul-checked.json 裡出口、電梯、末班、退稅、連假那幾欄的格式。
import XCTest

@testable import RadishCore

private func hintStop(_ id: String) throws -> Stop {
    let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.id == id }, "資料包裡沒有 \(id)")
    return planToStop(p, "測試")
}

/// 三天的空行程
private func hintState(_ start: String, _ arrive: Part = .am, _ leave: Part = .pm) -> AppState {
    var d: AppState = AppState()
    d.settings = defaultSettings()
    var t: Trip = generate(
        TripDraft(city: "seoul", base: .C, start: start, days: 3, arrive: arrive, leave: leave, people: 2),
        defaultSettings())
    for i in t.slots.indices { t.slots[i].items = [] }
    d.trip = t
    return d
}

private func hintPut(_ d: inout AppState, _ day: Int, _ part: Part, _ it: Stop) throws {
    var t: Trip = try XCTUnwrap(d.trip)
    let si: Int = try XCTUnwrap(slotAt(t, day, part))
    t.slots[si].items.append(it)
    d.trip = t
}

private func hintIds(_ d: AppState, _ it: Stop) -> [String] {
    return stopHints(d, it).map { (h: StopHint) -> String in h.id }
}

final class HintsTests: XCTestCase {
    private let file: SeoulChecked = SeoulChecked.shared

    /* ---------- 一站頁 ---------- */

    func test出口一直在_電梯只在需要的時候() throws {
        let it: Stop = try hintStop("p0")
        var d: AppState = hintState("2027-04-13")
        try hintPut(&d, 2, .am, it)
        XCTAssertEqual(hintIds(d, it), ["exit"], "一般天不講電梯")

        d.trip?.tweaks = [.elder]
        XCTAssertEqual(hintIds(d, it), ["exit", "lift"], "有長輩")
        d.trip?.tweaks = nil
        d.settings.walk = .less
        XCTAssertEqual(hintIds(d, it), ["exit", "lift"], "走少一點")
        d.settings.walk = .normal
        d.settings.body = [.stairs]
        XCTAssertEqual(hintIds(d, it), ["exit", "lift"], "避開階梯")
    }

    func test第一天最後一天講電梯_去過了只留出口() throws {
        for (day, part) in [(1, Part.pm), (3, Part.am)] {
            var it: Stop = try hintStop("p9")
            var d: AppState = hintState("2027-04-13")
            try hintPut(&d, day, part, it)
            XCTAssertEqual(hintIds(d, it), ["exit", "lift"], "第 \(day) 天")
            it.status = .pulled
            XCTAssertEqual(hintIds(d, it), ["exit"], "第 \(day) 天")
        }
    }

    func test取號還沒去才講_欄位是nil就沒有列() throws {
        var it: Stop = try hintStop("p0")
        let d: AppState = hintState("2027-04-13")
        var f: PlaceFact = PlaceFact(status: .official, checked: "2026-12-23", src: [])
        XCTAssertEqual(stopHints(d, it, fact: { (_: String) -> PlaceFact? in f }), [])
        XCTAssertEqual(stopHints(d, it, fact: { (_: String) -> PlaceFact? in nil }), [])
        f.queue = "門口機台拿號碼"
        XCTAssertEqual(stopHints(d, it, fact: { (_: String) -> PlaceFact? in f }).map { (h: StopHint) -> String in h.id }, ["queue"])
        it.status = .pulled
        XCTAssertEqual(stopHints(d, it, fact: { (_: String) -> PlaceFact? in f }), [])
    }

    /* ---------- 末班 ---------- */

    func test末班_十八點起_今晚有排站才講() throws {
        var d: AppState = hintState("2027-04-13")
        XCTAssertNil(nightHint(try XCTUnwrap(d.trip), 2, hour: 20), "今晚沒有排站")
        try hintPut(&d, 2, .eve, try hintStop("p9"))
        let t: Trip = try XCTUnwrap(d.trip)
        XCTAssertNil(nightHint(t, 2, hour: 17))
        let hint: NightHint = try XCTUnwrap(nightHint(t, 2, hour: 18))
        XCTAssertEqual(hint.line, NIGHT_TEXT)
        XCTAssertFalse(hint.lines.isEmpty)
        XCTAssertTrue(hint.lines.allSatisfy { (x: NightLine) -> Bool in !x.name.contains("機場") }, "平常晚上不講機場線")
        var none: SeoulChecked = file
        none.night = nil
        XCTAssertNil(nightHint(t, 2, hour: 18, none), "沒有資料就沒有這一行")
    }

    func test晚上到講進市區_晚上走講去機場() throws {
        let t: Trip = try XCTUnwrap(hintState("2027-04-13", .eve, .eve).trip)
        let landing: NightHint = try XCTUnwrap(nightHint(t, 1, hour: 21))
        XCTAssertTrue(landing.line.contains("只到數位媒體城，到不了弘大和首爾站"), landing.line)
        let leaving: NightHint = try XCTUnwrap(nightHint(t, 3, hour: 19))
        XCTAssertTrue(leaving.line.contains("到不了機場"), leaving.line)
        XCTAssertFalse(leaving.lines.contains { (x: NightLine) -> Bool in x.name.contains("進市區") })
    }

    /* ---------- 春節、中秋 ---------- */

    func test中秋那天有_隔一週沒有_回來之後不講() throws {
        // 第 2 天是 2027-09-15
        let t: Trip = try XCTUnwrap(hintState("2027-09-14").trip)
        XCTAssertEqual(festivalLine(t, 2, nil), "這天是中秋連假，很多小店休息，先查再去。")
        XCTAssertNil(festivalLine(t, 2, Phase.done))
        XCTAssertNil(festivalLine(t, 1, Phase.trip(day: 2)), "已經過去的天")
        let later: Trip = try XCTUnwrap(hintState("2027-09-21").trip)
        for day in 1...3 { XCTAssertNil(festivalLine(later, day, nil)) }
    }

    func test補假也算_連假裡推的和補休那天都講是推的() throws {
        XCTAssertEqual(festivalOn("2027-02-09")?.lunar, "seollal3", "2/9 是補假")
        XCTAssertNil(festivalOn("2027-02-10"))
        XCTAssertNil(festivalOn("2027-02-05"))
        // 第 1 天 2/8、第 2 天 2/9、第 3 天 2/10
        var d: AppState = hintState("2027-02-08")
        try hintPut(&d, 2, .am, try hintStop("p0"))
        let open: String = try XCTUnwrap(festivalLine(try XCTUnwrap(d.trip), 2, nil))
        XCTAssertTrue(open.contains("照公休規則推的，去之前再看公告"), open)
        XCTAssertNil(festivalLine(try XCTUnwrap(d.trip), 3, nil), "那天沒有補休的站")

        var e: AppState = hintState("2027-02-08")
        try hintPut(&e, 3, .am, try hintStop("p0"))
        let shut: String = try XCTUnwrap(festivalLine(try XCTUnwrap(e.trip), 3, nil))
        XCTAssertTrue(shut.contains("「景福宮」"), shut)
        XCTAssertTrue(shut.contains("照公休規則推的，去之前再看公告"), shut)
    }

    /* ---------- 資料 ---------- */

    func test真的資料_出口電梯的格式() throws {
        var exits: Int = 0
        for (id, f) in file.facts {
            for text in [f.exit, f.lift, f.queue] {
                guard let text else { continue }
                XCTAssertFalse(text.isEmpty, id)
                XCTAssertFalse(text.hasSuffix("。"), "\(id) \(text)")
                XCTAssertTrue(text.count <= 60, "\(id) \(text)")
            }
            if let exit = f.exit {
                exits += 1
                XCTAssertTrue(exit.contains("站"), "\(id) \(exit)")
                XCTAssertFalse((f.tip ?? "").contains("號出口"), "\(id) 須知還留著出口：\(f.tip ?? "")")
            }
        }
        XCTAssertGreaterThan(exits, 50)
        let tower: PlaceFact = try XCTUnwrap(factOf("p11"))
        XCTAssertTrue((tower.exit ?? "").contains("別叫計程車直接上塔"), tower.exit ?? "")
        XCTAssertEqual(factOf("p16a")?.closedOn, ["seollal3", "chuseok3"], "兩個來源不一致，先不改")
    }

    func test真的資料_末班退稅連假都有() {
        XCTAssertEqual(file.checked, "2026-12-23")
        XCTAssertEqual(file.refund?.count, 3)
        let names: [String] = (file.night ?? []).map { (x: NightLine) -> String in x.name }
        XCTAssertFalse(names.isEmpty)
        XCTAssertEqual(Set<String>(names).count, names.count, "畫面照名字認列，不能重複")
        for tip in file.festival ?? [] { XCTAssertNotNil(file.lunar[tip.lunar], tip.lunar) }
        XCTAssertEqual(file.festival?.count, 2)
    }
}
