// 重排一天請 AI 換個排法（DayAsk.swift）：送出去的那句、收回來怎麼排、哪些不能動
import XCTest

@testable import RadishCore

private func tokyo(_ days: Int = 3) throws -> Trip {
    let city: CityInfo = try XCTUnwrap(newCity("東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671))
    // 2027-04-13 週二，第 2 天週三
    var draft: TripDraft = TripDraft(start: "2027-04-13", days: days, arrive: .am, leave: .eve, people: 2)
    draft.setCity(city)
    var t: Trip = blankTrip(draft)
    t.id = "tokyo-1"
    return t
}

private func seoul() -> Trip {
    // 2027-05-03 週一，第 2 天週二，景福宮（p0）休
    var t: Trip = blankTrip(TripDraft(base: .C, start: "2027-05-03", days: 4, arrive: .am, leave: .pm, people: 2))
    t.id = "seoul-1"
    return t
}

private func aiStop(_ id: String, _ n: String, _ kr: String = "", _ s: StopSize = .S, _ c: Cat = .sight) -> Stop {
    return Stop(id: id, n: n, kr: kr, s: s, c: c, lat: 35.70, lng: 139.77, ai: true)
}

private func put(_ t: inout Trip, _ day: Int, _ part: Part, _ items: [Stop]) throws {
    let si: Int = try XCTUnwrap(slotAt(t, day, part))
    t.slots[si].items = items
}

private func pack(_ id: String) throws -> Stop {
    return planToStop(try XCTUnwrap(PLACES.first { (p: Place) -> Bool in p.id == id }), "測試")
}

private func move(_ id: String, _ part: String, _ day: Int = 2) -> [String: Any] {
    return ["op": "move", "id": id, "day": day, "part": part]
}

private func add(
    _ n: String, _ part: String, kr: String = "", day: Int = 2, s: String = "S", lat: Double = 35.71,
    lng: Double = 139.78
) -> [String: Any] {
    let place: [String: Any] = ["n": n, "kr": kr, "c": "sight", "s": s, "tip": "先查一下", "lat": lat, "lng": lng]
    return ["op": "add", "day": day, "part": part, "place": place]
}

final class DayAskTests: XCTestCase {
    private let st: Settings = defaultSettings()

    /// 第 2 天：上午甲、乙，下午丙（鎖住），晚上丁。第 1 天晚上有戊
    private func plain() throws -> Trip {
        var t: Trip = try tokyo()
        var locked: Stop = aiStop("ai-c", "丙", "丙館")
        locked.lock = true
        try put(&t, 1, .eve, [aiStop("ai-e", "戊", "戊館")])
        try put(&t, 2, .am, [aiStop("ai-a", "甲", "甲館"), aiStop("ai-b", "乙", "乙館")])
        try put(&t, 2, .pm, [locked])
        try put(&t, 2, .eve, [aiStop("ai-d", "丁", "丁館")])
        return t
    }

    private func ask(_ t: Trip, _ now: TripNow? = nil, _ checks: [String: Bool] = [:]) -> DayAsk {
        return dayAskOf(t, 2, checks, now, st)
    }

    private func line(_ t: Trip, _ part: Part, _ day: Int = 2) -> [String] {
        guard let si = slotAt(t, day, part) else { return [] }
        return t.slots[si].items.map { (it: Stop) -> String in it.n }
    }

    private func build(_ ops: [Any], _ t: Trip, _ now: TripNow? = nil) -> DayAskPlan? {
        return dayAskBuild(ops, t, ask(t, now), st)
    }

    /* ---------- 送出去的 ---------- */

    func test哪些不動_還能放幾站() throws {
        var t: Trip = try plain()
        var a: DayAsk = ask(t)
        XCTAssertEqual(a.free, ["ai-a", "ai-b", "ai-d"])
        XCTAssertEqual(a.heldShown, ["ai-c"])
        XCTAssertEqual(a.room, [.am: 3, .pm: 2, .eve: 3])
        XCTAssertEqual(a.week, "週三")
        // 下午了：上午沒有位子；上午還沒去的站可以搬到後面，去過的不動
        a = ask(t, TripNow(day: 2, part: .pm, clock: "13:00"))
        XCTAssertEqual(a.heldShown, ["ai-c"])
        XCTAssertEqual(a.free, ["ai-a", "ai-b", "ai-d"])
        XCTAssertEqual(a.late, ["ai-a", "ai-b"])
        XCTAssertEqual(a.room, [.pm: 2, .eve: 3])
        var went: Trip = t
        let amAt: Int = try XCTUnwrap(slotAt(went, 2, .am))
        went.slots[amAt].items[0].status = .pulled
        a = ask(went, TripNow(day: 2, part: .pm, clock: "13:00"))
        XCTAssertTrue(a.held.contains("ai-a"), "去過的不動")
        XCTAssertEqual(a.late, ["ai-b"])
        // 訂好的不動；自己加的每個城市都不動；留白又沒有站的時段不排
        var own: Stop = aiStop("m-1", "朋友家")
        own.mine = true
        own.ai = nil
        try put(&t, 2, .am, [own])
        let si: Int = try XCTUnwrap(slotAt(t, 2, .eve))
        t.slots[si].items = []
        t.slots[si].rest = true
        a = ask(t)
        XCTAssertEqual(a.free, [])
        XCTAssertEqual(a.room, [.am: 2, .pm: 2])
        XCTAssertEqual(ask(try plain(), nil, [bookKey("ai-a"): true]).free, ["ai-b", "ai-d"])
    }

    func test訊息_短代號_沒有重排兩個字_不動的標鎖住() throws {
        let t: Trip = try plain()
        let a: DayAsk = ask(t)
        let sent: Trip = dayAskTrip(t, a)
        let codes: AskCodes = AskCodes(sent)
        let text: String = dayAskText(a, codes)
        XCTAssertTrue(text.contains("不動的站：[\(codes.code("ai-c"))]，"), text)
        XCTAssertTrue(text.contains("可以動的站：[\(codes.code("ai-a"))]、"), text)
        XCTAssertTrue(text.contains("上午 am 最多 3 站、下午 pm 最多 2 站、晚上 eve 最多 3 站"), text)
        XCTAssertTrue(text.contains("那天是週三，週三固定休館"), text)
        XCTAssertTrue(text.contains("換個排法"))
        XCTAssertFalse(text.contains("重排"))
        XCTAssertFalse(text.contains("candidates"))
        XCTAssertFalse(text.contains("ai-"))
        var own: Stop = aiStop("m-1", "朋友家")
        own.mine = true
        var withOwn: Trip = t
        try put(&withOwn, 2, .am, [own])
        let marked: Trip = dayAskTrip(withOwn, ask(withOwn))
        XCTAssertEqual(findItem(marked, "m-1")?.it.lock, true)
        XCTAssertNil(findItem(marked, "ai-d")?.it.lock)
        XCTAssertTrue(dayAskText(ask(seoul()), AskCodes(seoul())).contains("<candidates> 裡有的寫 id"))
    }

    func test訊息塞滿也在上限內() throws {
        var t: Trip = try tokyo(14)
        for part in PARTS {
            var items: [Stop] = []
            for i in 0..<5 {
                var it: Stop = aiStop("aimjk3x7qmy\(part.rawValue)\(i)", "站\(part.rawValue)\(i)")
                if i < 2 { it.lock = true }
                items.append(it)
            }
            try put(&t, 13, part, items)
        }
        let a: DayAsk = dayAskOf(t, 13, [:], nil, st)
        XCTAssertEqual(a.total, 3)
        let text: String = dayAskText(a, AskCodes(dayAskTrip(t, a)))
        XCTAssertLessThanOrEqual(text.utf16.count, ASK_MSG_MAX)
        let full: DayAsk = DayAsk(
            day: 14, held: a.held, heldShown: a.heldShown, free: a.free, room: [.am: 3, .pm: 3, .eve: 3], pack: true,
            week: "週二")
        XCTAssertLessThanOrEqual(dayAskText(full, AskCodes(t)).utf16.count, ASK_MSG_MAX)
    }

    func test一個位子都沒有_不用問() throws {
        var t: Trip = try tokyo()
        for part in PARTS {
            let items: [Stop] = (0..<3).map { (i: Int) -> Stop in
                var it: Stop = aiStop("ai-\(part.rawValue)\(i)", "站\(part.rawValue)\(i)")
                it.lock = true
                return it
            }
            try put(&t, 2, part, items)
        }
        XCTAssertEqual(ask(t).total, 0)
    }

    /* ---------- 收回來的 ---------- */

    func test只動那一天_沒寫到的拿掉_不動的照原位() throws {
        let t: Trip = try plain()
        let ops: [Any] = [
            move("ai-a", "eve"), add("新一", "am"), add("新二", "pm"), add("別天的", "am", day: 1),
            ["op": "remove", "id": "ai-c"] as [String: Any], ["op": "rest", "day": 2, "part": "am", "on": true] as [String: Any],
            move("ai-c", "am"), move("ai-e", "am"),
        ]
        let plan: DayAskPlan = try XCTUnwrap(build(ops, t))
        XCTAssertEqual(line(plan.next, .am), ["新一"])
        XCTAssertEqual(line(plan.next, .pm), ["丙", "新二"])
        XCTAssertEqual(line(plan.next, .eve), ["甲"])
        XCTAssertEqual(plan.gone.map { $0.it.id }, ["ai-b", "ai-d"])
        XCTAssertEqual(plan.fresh.map { $0.it.n }, ["新一", "新二"])
        XCTAssertEqual(plan.moved, [ReplanMove(id: "ai-a", n: "甲", from: .am, to: .eve)])
        // 站的內容、別天、這趟其他的都沒變
        XCTAssertEqual(findItem(plan.next, "ai-c")?.it, findItem(t, "ai-c")?.it)
        XCTAssertEqual(findItem(plan.next, "ai-a")?.it, findItem(t, "ai-a")?.it)
        var same: Trip = plan.next
        for i in same.slots.indices where same.slots[i].day == 2 { same.slots[i] = t.slots[i] }
        XCTAssertEqual(same, t)
        XCTAssertNil(plan.fresh.first?.it.seen)
        XCTAssertEqual(plan.fresh.first?.it.ai, true)
    }

    func test旅途中_過了的時段不排新的_還沒去的站可以搬到後面() throws {
        let t: Trip = try plain()
        let now: TripNow = TripNow(day: 2, part: .pm, clock: "13:00")
        let plan: DayAskPlan = try XCTUnwrap(build([add("新一", "am"), move("ai-a", "pm"), add("新二", "eve")], t, now))
        // 甲搬到下午；乙 AI 沒寫到，留在上午，不拿掉；新的不排進過了的上午
        XCTAssertEqual(line(plan.next, .am), ["乙"])
        XCTAssertEqual(line(plan.next, .pm), ["丙", "甲"])
        XCTAssertEqual(line(plan.next, .eve), ["新二"])
        XCTAssertEqual(plan.gone.map { (x: Found) -> String in x.it.n }, ["丁"])
        XCTAssertEqual(plan.moved.map { (m: ReplanMove) -> String in m.id }, ["ai-a"])
        XCTAssertTrue(dayAskText(ask(t, now), AskCodes(dayAskTrip(t, ask(t, now)))).contains("排的時段已經過了、還沒去"))
        XCTAssertFalse(dayAskText(ask(t), AskCodes(dayAskTrip(t, ask(t)))).contains("已經過了"))
    }

    func test旅途中_去過的站留在過了的時段() throws {
        var t: Trip = try plain()
        let amAt: Int = try XCTUnwrap(slotAt(t, 2, .am))
        t.slots[amAt].items[0].status = .pulled
        let now: TripNow = TripNow(day: 2, part: .pm, clock: "13:00")
        let plan: DayAskPlan = try XCTUnwrap(build([move("ai-a", "pm"), move("ai-b", "eve"), move("ai-d", "eve")], t, now))
        XCTAssertEqual(line(plan.next, .am), ["甲"])
        XCTAssertEqual(line(plan.next, .pm), ["丙"])
        XCTAssertEqual(line(plan.next, .eve), ["乙", "丁"])
    }

    func test只有move_直接照新順序_一樣就當沒有() throws {
        let t: Trip = try plain()
        let plan: DayAskPlan = try XCTUnwrap(build([move("ai-b", "am"), move("ai-a", "am"), move("ai-d", "eve")], t))
        XCTAssertEqual(line(plan.next, .am), ["乙", "甲"])
        XCTAssertTrue(plan.gone.isEmpty && plan.fresh.isEmpty && plan.moved.isEmpty)
        XCTAssertNil(build([move("ai-a", "am"), move("ai-b", "am"), move("ai-d", "eve")], t))
        XCTAssertNil(build([], t))
        XCTAssertNil(build([move("沒有這站", "am"), add("別天的", "am", day: 3)], t), "一站都沒收到，不能把這天清空")
    }

    func test加的其實是可以動的站_當成留下來_看當地名稱() throws {
        let t: Trip = try plain()
        let plan: DayAskPlan = try XCTUnwrap(
            build([add("翻錯的名字", "pm", kr: "甲館"), add("又翻錯", "am", kr: "戊館"), add("新一", "am")], t))
        XCTAssertEqual(line(plan.next, .pm), ["丙", "甲"])
        XCTAssertEqual(line(plan.next, .am), ["新一"], "第 1 天有的不能再加")
        XCTAssertEqual(findItem(plan.next, "ai-a")?.it.n, "甲")
    }

    func test一段上限_最多六個新的_主要景點最多兩個() throws {
        let t: Trip = try tokyo()
        let ops: [Any] = (1...9).map { (i: Int) -> Any in add("新\(i)", "am", s: "L") }
        let plan: DayAskPlan = try XCTUnwrap(build(ops, t))
        XCTAssertEqual(plan.fresh.count, DAY_NEW_MAX)
        for part in PARTS { XCTAssertLessThanOrEqual(line(plan.next, part).count, WHOLE_PART_MAX) }
        XCTAssertEqual(bigCount(plan.next, 2), WHOLE_BIG_MAX)
    }

    func test位置是編的_站留著_位置拿掉() throws {
        let plan: DayAskPlan = try XCTUnwrap(build([add("新一", "am", lat: 10, lng: 10)], try tokyo()))
        XCTAssertEqual(line(plan.next, .am), ["新一"])
        XCTAssertNil(plan.fresh.first?.it.lat)
    }

    func test不動的站_名字有時刻的照時刻() throws {
        var t: Trip = try tokyo()
        try put(&t, 2, .eve, [aiStop("ai-x", "乙店 20:00"), aiStop("ai-y", "SKY 18:30"), aiStop("ai-z", "丁")])
        let plan: DayAskPlan = try XCTUnwrap(build([add("新一", "eve")], t))
        XCTAssertEqual(line(plan.next, .eve), ["SKY 18:30", "乙店 20:00", "新一"])
        XCTAssertEqual(dayNameClock("SKY 18:30"), 1110)
        XCTAssertNil(dayNameClock("109 百貨"))
    }

    /* ---------- 資料包：休館 ---------- */

    func test首爾_寫代號_那天休館的拿掉寫原因() throws {
        let t: Trip = seoul()
        let ops: [Any] = [
            ["op": "add", "day": 2, "part": "am", "id": "p0"] as [String: Any],
            ["op": "add", "day": 2, "part": "pm", "id": "p10"] as [String: Any],
        ]
        let plan: DayAskPlan = try XCTUnwrap(build(ops, t))
        XCTAssertEqual(plan.fresh.map { $0.it.id }, ["p10"])
        XCTAssertEqual(plan.cut.count, 1)
        XCTAssertTrue(plan.cut[0].contains("景福宮") && plan.cut[0].contains("不開"), plan.cut[0])
        XCTAssertNil(build([ops[0]], t))
    }

    func test整趟也查休館() throws {
        let palace: WholeStop = WholeStop(
            id: "p0", n: "景福宮", local: "", c: .sight, s: .L, lat: nil, lng: nil, go: "", tip: "", why: "")
        func out(_ day: Int) -> WholePlanOut {
            let one: WholeDay = WholeDay(day: day, parts: [.am: WholePart(off: false, stops: [palace])])
            return WholePlanOut(reply: "", warn: [], days: [one], left: [])
        }
        XCTAssertEqual(buildWholeTrip(out(2), seoul(), st), WholeBuilt.fail(.empty))
        guard case .ok(let trip, _) = buildWholeTrip(out(3), seoul(), st) else { return XCTFail("週三有開") }
        XCTAssertNotNil(findItem(trip, "p0"))
    }

    /* ---------- 字 ---------- */

    func test畫面上的字() throws {
        let plan: DayAskPlan = try XCTUnwrap(build([move("ai-a", "am"), add("新一", "am")], try plain()))
        XCTAssertEqual(dayAskSaid(2, plan), "第 2 天重排好了，換上 1 站、拿掉 2 站")
        XCTAssertEqual(dayAskTitle(2, gone: 0, fresh: 2), "第 2 天會多 2 站")
        XCTAssertEqual(dayPhoneSaid("沒有動。", pack: false), "沒有動。手機自己排的，沒有問 AI，只換順序")
        var sick: Settings = st
        XCTAssertNil(dayAskEatNote(sick, plan.fresh))
        sick.allergy = ["花生"]
        XCTAssertNil(dayAskEatNote(sick, plan.fresh), "沒有動到吃的")
        let si: Int = try XCTUnwrap(slotAt(plan.next, 2, .am))
        let eat: Found = Found(it: aiStop("ai-q", "拉麵", "", .S, .eat), s: plan.next.slots[si], si: si, ii: 0)
        XCTAssertTrue(dayAskEatNote(sick, [eat])?.contains("花生") == true)
    }
}
