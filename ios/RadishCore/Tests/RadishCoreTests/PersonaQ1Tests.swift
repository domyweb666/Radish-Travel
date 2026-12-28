// 第二輪客群模擬 Q1：不掉資料、重排、改天數、同時段換先後（2026-12-29）
import XCTest

@testable import RadishCore

final class PersonaQ1Tests: XCTestCase {
    private func stop(_ id: String, _ n: String, _ c: Cat = .sight, ai: Bool? = true) -> Stop {
        return Stop(
            id: id, n: n, kr: "", a: nil, s: .S, c: c, lat: 35.68, lng: 139.76, status: .kept, swaps: 0, why: "", ai: ai)
    }

    /// 東京 4 天：第 1 天下午到、第 4 天下午走
    private func tokyo(_ days: Int = 4) -> Trip {
        var d: TripDraft = TripDraft(start: "2027-04-20", days: days, arrive: .am, leave: .eve, people: 2)
        d.city = "tokyo"
        d.cityInfo = CityInfo(key: "tokyo", name: "東京", country: "日本", lat: 35.68, lng: 139.76, cc: "JP")
        return blankTrip(d)
    }

    private func put(_ t: inout Trip, _ day: Int, _ part: Part, _ items: [Stop]) throws {
        let si: Int = try XCTUnwrap(slotAt(t, day, part))
        t.slots[si].items = items
        t.slots[si].rest = false
    }

    private func ids(_ t: Trip, _ day: Int, _ part: Part) -> [String] {
        guard let si = slotAt(t, day, part) else { return [] }
        return t.slots[si].items.map { (it: Stop) -> String in it.id }
    }

    private func whole(_ n: String) -> WholeStop {
        return WholeStop(id: nil, n: n, local: "", c: .sight, s: .S, lat: 35.68, lng: 139.76, go: "", tip: "", why: "")
    }

    func test寫過東西的站重排都釘住_AI標要先訂的不算() throws {
        var t: Trip = tokyo()
        var a: Stop = stop("a", "甲")
        a.memo = "靠窗"
        var b: Stop = stop("b", "乙")
        b.clock = "17:00"
        var c: Stop = stop("c", "丙")
        markNeed(&c, true)
        var d: Stop = stop("d", "丁")
        d.mustBook = true
        try put(&t, 2, .am, [a, b, c, d])
        XCTAssertEqual(dayHeld(t, 2, [:]), ["a", "b", "c"])
        XCTAssertTrue(needsBook(d))
    }

    func test收進去過的地方帶著備註和時間() throws {
        var t: Trip = tokyo()
        var a: Stop = stop("a", "甲")
        a.memo = "靠窗"
        a.clock = "17:00"
        a.bookAt = "18:30"
        a.status = .pulled
        try put(&t, 2, .am, [a])
        let item: BasketItem = try XCTUnwrap(visitedOf(t).first)
        XCTAssertEqual([item.memo, item.clock, item.bookAt], ["靠窗", "17:00", "18:30"])
        let old: Data = Data("{\"n\":\"甲\",\"s\":\"S\",\"c\":\"eat\"}".utf8)
        XCTAssertNil(try JSONDecoder().decode(BasketItem.self, from: old).memo)
    }

    func test同一個地方不同時段都留_留白照舊留白() throws {
        var t: Trip = tokyo()
        let si: Int = try XCTUnwrap(slotAt(t, 3, .am))
        t.slots[si].rest = true
        let day2: WholeDay = WholeDay(
            day: 2, parts: [.pm: WholePart(stops: [whole("巨蛋（排周邊）")]), .eve: WholePart(stops: [whole("巨蛋（看演唱會）")])])
        let day3: WholeDay = WholeDay(day: 3, parts: [.am: WholePart(stops: [whole("公園")])])
        let out: WholePlanOut = WholePlanOut(reply: "", warn: [], days: [day2, day3], left: [])
        guard case .ok(let made, let notes) = buildWholeTrip(out, t, defaultSettings()) else {
            return XCTFail("沒有排成")
        }
        XCTAssertEqual(ids(made, 2, .pm).count, 1)
        XCTAssertEqual(ids(made, 2, .eve).count, 1)
        XCTAssertEqual(usedIds(made).count, 2)
        XCTAssertTrue(ids(made, 3, .am).isEmpty)
        XCTAssertTrue(notes.cut.contains { (s: String) -> Bool in s.contains("你要留白") })
    }

    func test同時段換先後_鎖住和沒變的不算改了() throws {
        var t: Trip = tokyo()
        try put(&t, 2, .am, [stop("a", "甲"), stop("b", "乙"), stop("c", "丙")])
        var seeds: [Seed] = []
        let swap: [Any] = [["op": "order", "day": 2, "part": "am", "ids": ["b", "a"]] as [String: Any]]
        var made: Trip = t
        XCTAssertEqual(applyOps(&made, &seeds, swap).changes.count, 1)
        XCTAssertEqual(ids(made, 2, .am), ["b", "a", "c"])
        // 已經是這個順序、移到本來就在的時段：不能說改了
        XCTAssertTrue(applyOps(&made, &seeds, swap).changes.isEmpty)
        let same: [Any] = [["op": "move", "id": "a", "day": 2, "part": "am"] as [String: Any]]
        XCTAssertTrue(applyOps(&made, &seeds, same).changes.isEmpty)
        let si: Int = try XCTUnwrap(slotAt(t, 2, .am))
        t.slots[si].items[0].lock = true
        XCTAssertTrue(applyOps(&t, &seeds, swap).changes.isEmpty)
        XCTAssertEqual(ids(t, 2, .am), ["a", "b", "c"])
    }

    func test改天數只動尾巴() throws {
        var t: Trip = tokyo()
        try put(&t, 2, .am, [stop("a", "甲")])
        try put(&t, 4, .am, [stop("z", "尾")])
        var seeds: [Seed] = []
        var longer: Trip = t
        XCTAssertEqual(resizeDays(&longer, &seeds, days: 6, arrive: .am, leave: .eve), [])
        XCTAssertEqual(longer.slots.count, 18)
        XCTAssertEqual(ids(longer, 4, .am), ["z"])
        XCTAssertNotNil(slotAt(longer, 4, .eve), "原本要走的那天，晚上打開")
        var shorter: Trip = t
        XCTAssertEqual(resizeDays(&shorter, &seeds, days: 3, arrive: .am, leave: .eve), ["尾"])
        XCTAssertEqual(ids(shorter, 2, .am), ["a"])
        XCTAssertEqual(seeds.first?.n, "尾")
        // 第 2 天去過了，不能改成 1 天
        let si: Int = try XCTUnwrap(slotAt(t, 2, .am))
        t.slots[si].items[0].status = .pulled
        XCTAssertNil(resizeDays(&t, &seeds, days: 1, arrive: .am, leave: .eve))
        XCTAssertEqual(t.days, 4)
    }

    func test飯店裡的餐廳不是住處_名字還是藏起來() throws {
        var t: Trip = tokyo()
        t.stayName = "淺草豪景飯店"
        try put(&t, 2, .eve, [stop("a", "淺草豪景飯店 武藏自助餐廳", .eat), stop("b", "某某飯店")])
        let items: [Stop] = allItems(t).map { (x: Found) -> Stop in x.it }
        XCTAssertFalse(stopIsStay(t, items[0]))
        XCTAssertTrue(stopIsStay(t, items[1]))
        let hidden: Trip = tripHidingStay(t, defaultSettings())
        XCTAssertFalse(allItems(hidden).contains { (x: Found) -> Bool in x.it.n.contains("豪景") })
    }

    func test永登浦不寫成弘大() {
        var t: Trip = generate(TripDraft(start: "2027-03-13", days: 3, arrive: .am, leave: .eve, people: 2), defaultSettings())
        t.staySpot = StaySpot(name: "某旅宿", kr: "", lat: 37.5156, lng: 126.9076)
        t.base = nearestBase(37.5156, 126.9076)
        XCTAssertNil(tripArea(t, defaultSettings()))
        XCTAssertEqual(homeNameAt(defaultSettings(), t, 2, .start), "住的地方")
        XCTAssertTrue(tripHabitText(t, defaultSettings()).contains("緯度 37.52"))
    }

    func test第一天從住的那一帶_換成先到住的地方() {
        for go in ["從住的那一帶搭計程車約10分鐘（估）", "從民宿走路約 5 分鐘（估）", "從那一帶搭捷運約 12 分鐘（估）"] {
            let text: String = homeGoText(go, day: 1)
            XCTAssertTrue(text.hasPrefix("先到住的地方"), text)
            XCTAssertFalse(text.contains("從"), text)
        }
    }

    func test太長的句子在標點收尾() {
        XCTAssertEqual(wholeCut("先訂位，再出發。別遲到了喔", 8), "先訂位，再出發。")
        XCTAssertEqual(wholeCut("一二三四五六七八九十", 5), "一二三四…")
        XCTAssertEqual(stopBareName("某某巨蛋（看演唱會）"), "某某巨蛋")
    }

    func test讀得到要先訂() throws {
        let raw: String = "{\"days\":[{\"day\":1,\"pm\":{\"stops\":[{\"n\":\"甲\",\"book\":true},{\"n\":\"乙\"}]}}]}"
        let stops: [WholeStop] = try XCTUnwrap(readWholePlan(raw)?.days.first?.parts[.pm]?.stops)
        XCTAssertEqual(stops.map { (s: WholeStop) -> Bool in s.book }, [true, false])
    }

    func test輕鬆一天一個主要景點() {
        var t: Trip = tokyo()
        XCTAssertEqual(tripBigMax(t), 2)
        t.tweaks = [.easy]
        XCTAssertEqual(tripBigMax(t), 1)
    }

    /// 第 2 天是 1/1，國立中央博物館休：要排在別天
    func test下次再來那站第一個整天休館_排到別天() throws {
        let d: TripDraft = TripDraft(start: "2026-12-31", days: 5, arrive: .pm, leave: .pm, people: 2)
        let t: Trip = generate(d, defaultSettings(), want: ["p44"])
        let x: Found = try XCTUnwrap(findItem(t, "p44"))
        XCTAssertNotEqual(x.s.day, 2)
    }
}
