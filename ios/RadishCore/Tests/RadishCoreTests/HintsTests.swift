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
            var it: Stop = try hintStop("p0")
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

    /// 住明洞去延南洞那邊的上水站要多轉一次、多十幾分，路線在弘大入口下車，就不寫上水站的出口和電梯
    func test路線在別的站下車_不寫另一站的出口() throws {
        var it: Stop = try hintStop("p21")
        var d: AppState = hintState("2027-04-13")
        d.settings.walk = .less
        try hintPut(&d, 2, .pm, it)
        let t: Trip = try XCTUnwrap(d.trip)
        XCTAssertEqual(arriveStation(t, d.settings, "p21")?.name, "弘大入口站")
        XCTAssertEqual(hintIds(d, it), [])
        it.status = .pulled
        XCTAssertEqual(hintIds(d, it), ["exit"], "去過的站沒有寫路線，出口照留")
        XCTAssertEqual(hintIds(hintState("2027-04-13"), try hintStop("p21")), ["exit"], "不在這趟裡")
    }

    func test路線照核對過的出口下車() throws {
        var d: AppState = hintState("2027-04-13")
        let it: Stop = try hintStop("p19")
        try hintPut(&d, 2, .pm, it)
        XCTAssertEqual(arriveStation(try XCTUnwrap(d.trip), d.settings, "p19")?.name, "望遠站", "明洞到望遠市場")
        XCTAssertEqual(hintIds(d, it), ["exit"])
    }

    /// 不講出口的那句提醒要留著
    func test出口拿掉了_提醒的那句還在() throws {
        var d: AppState = hintState("2027-04-13")
        var t: Trip = try XCTUnwrap(d.trip)
        t.base = .D
        d.trip = t
        let it: Stop = try hintStop("p11")
        try hintPut(&d, 2, .pm, it)
        let first: StopHint = try XCTUnwrap(stopHints(d, it).first)
        XCTAssertEqual(first.text, "別叫計程車直接上塔")
        XCTAssertEqual(first.label, "先知道")
    }

    /* ---------- 末班 ---------- */

    /// 住弘大，第 2 天（2027-04-14 週三）晚上在梨泰院
    private func itaewonTrip() throws -> Trip {
        var d: AppState = hintState("2027-04-13")
        try hintPut(&d, 2, .eve, try hintStop("p46"))
        var t: Trip = try XCTUnwrap(d.trip)
        t.base = .D
        return t
    }

    func test末班_十八點起_今晚有排站才講() throws {
        let st: Settings = defaultSettings()
        XCTAssertNil(nightHint(try XCTUnwrap(hintState("2027-04-13").trip), st, 2, hour: 20), "今晚沒有排站")
        let t: Trip = try itaewonTrip()
        XCTAssertNil(nightHint(t, st, 2, hour: 17))
        let hint: NightHint = try XCTUnwrap(nightHint(t, st, 2, hour: 18))
        XCTAssertFalse(hint.lines.isEmpty)
        XCTAssertTrue(hint.lines.allSatisfy { (x: NightLine) -> Bool in !x.name.contains("機場") }, "平常晚上不講機場線")
        var none: SeoulChecked = file
        none.night = nil
        XCTAssertNil(nightHint(t, st, 2, hour: 18, minute: 0, none), "沒有資料就沒有這一行")
    }

    /// 「蠶室、江南回弘大」只有住弘大的看得到。其他幾條大家都用得到，照列
    func test末班_只列跟住處對得上的() throws {
        let st: Settings = defaultSettings()
        let toHongdae: String = "蠶室、江南回弘大"
        XCTAssertTrue((file.night ?? []).contains { (x: NightLine) -> Bool in x.name == toHongdae }, "資料改名了")
        func names(_ t: Trip) throws -> [String] {
            return try XCTUnwrap(nightHint(t, st, 2, hour: 20)).lines.map { (x: NightLine) -> String in x.name }
        }
        var t: Trip = try itaewonTrip()
        XCTAssertEqual(try names(t), ["地鐵", toHongdae, "貓頭鷹公車", "螢火蟲公車"], "住弘大")
        let rest: [String] = ["地鐵", "貓頭鷹公車", "螢火蟲公車"]
        t.base = .C
        XCTAssertEqual(try names(t), rest, "住明洞")
        t.base = nil
        XCTAssertEqual(try names(t), rest, "沒填住處")
        // 查到位置的照位置看，不照選的那一帶
        t.base = .C
        t.staySpot = StaySpot(name: "測試旅館", kr: "", lat: 37.5563, lng: 126.9236)
        XCTAssertTrue(try names(t).contains(toHongdae), "旅館在弘大")
        t.base = .D
        t.staySpot = StaySpot(name: "測試旅館", kr: "", lat: 37.5636, lng: 126.985)
        XCTAssertEqual(try names(t), rest, "旅館在明洞")
    }

    func test末班_今日頁和一站頁同一句() throws {
        let st: Settings = defaultSettings()
        let t: Trip = try itaewonTrip()
        let hint: NightHint = try XCTUnwrap(nightHint(t, st, 2, hour: 20))
        XCTAssertEqual(hint.tops, ["回去的末班大概 23:39 從梨泰院站開（平日班表），出發前再查一次。"])
        let home: StopWay = try XCTUnwrap(stopWays(t, st, try XCTUnwrap(dayStops(t, 2).last)).last)
        XCTAssertTrue(home.home)
        XCTAssertEqual(home.tips.first, hint.tops.first)
    }

    func test末班_算不出來才用通則() throws {
        let t: Trip = try itaewonTrip()
        var st: Settings = defaultSettings()
        st.move = .taxi
        XCTAssertEqual(nightHint(t, st, 2, hour: 20)?.tops, [NIGHT_TEXT])
    }

    func test末班_過了午夜還在_收班後才不見() throws {
        let st: Settings = defaultSettings()
        let t: Trip = try itaewonTrip()
        let before: NightHint = try XCTUnwrap(nightHint(t, st, 2, hour: 23, minute: 38))
        XCTAssertEqual(before.tops.count, 1)
        let after: NightHint = try XCTUnwrap(nightHint(t, st, 2, hour: 23, minute: 39))
        XCTAssertEqual(after.tops, before.tops + [NIGHT_GONE])
        // 過了午夜手機算第 3 天，講的還是第 2 天晚上那一句
        for hour in 0...2 {
            XCTAssertEqual(nightHint(t, st, 3, hour: hour, minute: 30), after, "\(hour) 點")
        }
        XCTAssertNil(nightHint(t, st, 3, hour: 3))
        XCTAssertNil(nightHint(t, st, 1, hour: 1), "第 1 天凌晨沒有前一晚")
    }

    func test晚上到講進市區_晚上走講去機場() throws {
        let st: Settings = defaultSettings()
        let t: Trip = try XCTUnwrap(hintState("2027-04-13", .eve, .eve).trip)
        let landing: String = try XCTUnwrap(nightHint(t, st, 1, hour: 21)?.tops.first)
        XCTAssertTrue(landing.contains("只到數位媒體城，到不了弘大和首爾站"), landing)
        XCTAssertTrue(landing.hasSuffix("（二手資料）。"), landing)
        let leaving: NightHint = try XCTUnwrap(nightHint(t, st, 3, hour: 19))
        let line: String = try XCTUnwrap(leaving.tops.first)
        XCTAssertTrue(line.contains("到不了機場"), line)
        XCTAssertTrue(line.hasSuffix("（二手資料）。"), line)
        XCTAssertFalse(leaving.lines.contains { (x: NightLine) -> Bool in x.name.contains("進市區") })
    }

    /// 晚上才到的那天整天在路上，排不進站，只有機場線那一行。
    /// 例外是第 1 天晚上去過一站，才到行程設定把到達改成晚上：去過的站會留著（reslotEnds），
    /// 回住處的末班接在後面，機場線只到數位媒體城那句還在
    func test晚上到又有去過的站_機場線那句不會被蓋掉() throws {
        let plain: Trip = try XCTUnwrap(hintState("2027-04-13", .eve, .pm).trip)
        XCTAssertNil(slotAt(plain, 1, .eve))
        XCTAssertEqual(nightHint(plain, defaultSettings(), 1, hour: 20)?.tops.count, 1)

        var d: AppState = hintState("2027-04-13", .pm, .pm)
        var been: Stop = try hintStop("p46")
        been.status = .pulled
        try hintPut(&d, 1, .eve, been)
        var t: Trip = try XCTUnwrap(d.trip)
        var seeds: [Seed] = []
        let now: TripNow = TripNow(day: 1, part: .eve, clock: "20:00")
        XCTAssertEqual(reslotEnds(&t, &seeds, arrive: .eve, leave: .pm, now: now), [])
        XCTAssertEqual(t.arrive, .eve)
        let tops: [String] = try XCTUnwrap(nightHint(t, d.settings, 1, hour: 20)).tops
        XCTAssertEqual(tops.count, 2)
        XCTAssertTrue(tops[0].contains("只到數位媒體城"), tops[0])
        XCTAssertTrue(tops[1].hasPrefix("回去的末班大概"), tops[1])
    }

    /// 末班那句寫了從哪站回去，不能跟著行程檔傳出去
    func test末班不會出現在傳給旅伴的檔() throws {
        let t: Trip = try itaewonTrip()
        for stay in [false, true] {
            let p: SharePlan = sharePlan(t, defaultSettings(), made: "2026-12-23", withStay: stay)
            let text: String = sharePlanHtml(p) + bigPrintHtml(p).joined()
            XCTAssertFalse(text.contains("末班"), "withStay \(stay)")
        }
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
