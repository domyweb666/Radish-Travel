// 「下次再來」接到下一趟（WantedStops.swift、generate 的 want）
import XCTest

@testable import RadishCore

final class WantedStopsTests: XCTestCase {
    private let open: ClosedCheck = { (_: String, _: String) -> String? in nil }

    private func draft(_ days: Int = 5) -> TripDraft {
        return TripDraft(city: "seoul", base: .C, start: "2027-04-13", days: days, arrive: .am, leave: .pm, people: 2)
    }

    private func plan(_ want: Set<String>, days: Int = 5, _ st: Settings = defaultSettings(), visited: [String: Int] = [:])
        -> Trip
    {
        return generate(draft(days), st, closed: open, visited: visited, want: want)
    }

    private func stop(_ id: String) throws -> Stop {
        let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.id == id })
        return planToStop(p, "測試")
    }

    private func seed(_ id: String, why: String = "這趟排不進去") throws -> Seed {
        let it: Stop = try stop(id)
        return Seed(id: "s-" + id, n: it.n, a: areaOf(it), why: why, stop: it)
    }

    private func ids(_ t: Trip) -> [String] {
        return allItems(t).map { (x: Found) -> String in x.it.id }
    }

    /* ---------- 排法 ---------- */

    func test平常沒排到的單獨一站_放進下次再來就排得到() {
        let base: Set<String> = Set<String>(ids(plan([])))
        // 平常的一天會排到的種類：白天的小地方和主要景點，不含吃的和晚上
        let day: [Place] = PLACES.filter { (p: Place) -> Bool in
            return p.a != .J && p.c != .eat && p.c != .night && !base.contains(p.id)
        }
        XCTAssertFalse(day.isEmpty)
        for p in day {
            let t: Trip = plan([p.id])
            let hit: Found? = findItem(t, p.id)
            XCTAssertNotNil(hit, "\(p.n) 沒有排進去")
            XCTAssertEqual(hit?.it.why, WANT_WHY)
        }
    }

    func test近郊_晚餐_晚上的也排得到() {
        for id in ["p49", "p51", "p42", "p46", "p43", "p48"] {
            XCTAssertNotNil(findItem(plan([id]), id), "\(id) 沒有排進去")
        }
        // 四天、慢慢來的，平常不排近郊
        var slow: Settings = defaultSettings()
        slow.pace = .slow
        XCTAssertNotNil(findItem(plan(["p51"], days: 4, slow), "p51"))
    }

    func test不破壞原本的規矩() {
        let want: Set<String> = ["p0", "p1", "p6", "p27", "p44", "p45", "p49", "p50", "p11", "p14", "p42"]
        let t: Trip = plan(want)
        XCTAssertEqual(ids(t).count, Set<String>(ids(t)).count, "同一站排了兩次")
        for day in 1...5 {
            let big: Int = dayStops(t, day).filter { (x: Found) -> Bool in isBig(x.it) }.count
            XCTAssertLessThanOrEqual(big, day == 1 || day == 5 ? 0 : 2, "第 \(day) 天的主要景點太多")
        }
    }

    func test休館和以後不排的不硬塞() {
        let shut: ClosedCheck = { (id: String, _: String) -> String? in id == "p44" ? "休館" : nil }
        XCTAssertNil(findItem(generate(draft(), defaultSettings(), closed: shut, want: ["p44"]), "p44"))
        var st: Settings = defaultSettings()
        st.learned = [Learned(id: "l", kind: .place, key: "p44", n: "國立中央博物館", source: "測試")]
        XCTAssertNil(findItem(plan(["p44"], st), "p44"))
    }

    func test沒有想去的_排出來跟以前一樣() {
        XCTAssertEqual(ids(plan([])), ids(generate(draft(), defaultSettings(), closed: open)))
    }

    /* ---------- 哪些要先排、排完怎麼收 ---------- */

    func test只算資料包裡沒去過的() throws {
        var d: AppState = AppState()
        d.seeds = [try seed("p44"), try seed("p0"), Seed(id: "x", n: "巷口那家", a: "自己加的", why: "你說有空再去")]
        d.baskets = [
            Basket(
                id: "b", title: "上次", cover: nil,
                items: [BasketItem(id: "p0", n: "景福宮", s: .L, c: .sight)], start: "2026-01-01", days: 3)
        ]
        XCTAssertEqual(wantedIds(d, sameTrip: false), ["p44"])
    }

    func test回去改條件_剛說不想去的不排回來() throws {
        var d: AppState = AppState()
        d.seeds = [try seed("p44"), try seed("p23", why: WANT_WHY)]
        XCTAssertEqual(wantedIds(d, sameTrip: true), ["p23"])
        XCTAssertEqual(wantedIds(d, sameTrip: false), ["p44", "p23"])
    }

    func test排進去的從清單拿掉_照片和那一句跟著_沒排到的留著() throws {
        var d: AppState = AppState()
        var kept: Seed = try seed("p44")
        kept.stop?.say = "要去"
        kept.stop?.photos = ["a.jpg"]
        d.seeds = [kept, try seed("p0")]
        var t: Trip = plan(["p44"])
        for i in t.slots.indices { t.slots[i].items.removeAll { (it: Stop) -> Bool in it.id == "p0" } }
        let said: String = settleWanted(&d, &t, ["p44", "p0"])
        XCTAssertEqual(said, "「下次再來」的「國立中央博物館」排進去了，其他的還留著。")
        XCTAssertEqual(d.seeds.map { (s: Seed) -> String in s.n }, ["景福宮"])
        XCTAssertEqual(wantedIds(d, sameTrip: true), ["p0"], "改了天數再排，要再試一次")
        let hit: Stop = try XCTUnwrap(findItem(t, "p44")?.it)
        XCTAssertEqual(hit.say, "要去")
        XCTAssertEqual(hit.photos, ["a.jpg"])
        XCTAssertEqual(hit.back, true, "換一版不能把它換掉")
        XCTAssertTrue(tripHeld(t, [:]).contains("p44"))
    }

    func test一站都排不進去要講() throws {
        var d: AppState = AppState()
        d.seeds = [try seed("p44")]
        var t: Trip = plan([])
        for i in t.slots.indices { t.slots[i].items = [] }
        XCTAssertEqual(settleWanted(&d, &t, ["p44"]), "「下次再來」的這趟排不進去，還留著。")
        XCTAssertEqual(d.seeds.count, 1)
        XCTAssertEqual(settleWanted(&d, &t, []), "")
    }

    func test不要這一版_退回下次再來_再排又排進去() throws {
        var d: AppState = AppState()
        d.seeds = [try seed("p44")]
        var t: Trip = plan(["p44"])
        _ = settleWanted(&d, &t, ["p44"])
        d.trip = t
        XCTAssertTrue(d.seeds.isEmpty)
        dropPlan(&d, kept: true)
        XCTAssertEqual(d.seeds.map { (s: Seed) -> String? in s.stop?.id }, ["p44"])
        XCTAssertEqual(wantedIds(d, sameTrip: true), ["p44"])
    }

    func test同一組的另一間不會先佔走() {
        for id in PLACES.filter({ (p: Place) -> Bool in placeGroup(p.id) == "p4" || placeGroup(p.id) == "p26" }).map({ $0.id }) {
            XCTAssertNotNil(findItem(plan([id]), id), "\(id) 沒有排進去")
        }
    }

    func test換掉的放回下次再來() throws {
        var d: AppState = AppState()
        var old: Stop = try stop("p44")
        returnSwapped(&d, old)
        XCTAssertTrue(d.seeds.isEmpty, "不是從下次再來來的，照舊")
        old.back = true
        old.photos = ["a.jpg"]
        returnSwapped(&d, old)
        returnSwapped(&d, old)
        XCTAssertEqual(d.seeds.count, 1)
        XCTAssertEqual(d.seeds.first?.stop?.photos, ["a.jpg"])
        XCTAssertTrue(wantedIds(d, sameTrip: true).isEmpty)
    }

    /* ---------- 排了沒去的 ---------- */

    private func archived() throws -> AppState {
        var d: AppState = AppState()
        var t: Trip = plan([])
        let first: String = try XCTUnwrap(ids(t).first)
        for i in t.slots.indices {
            for j in t.slots[i].items.indices {
                if t.slots[i].items[j].id == first {
                    t.slots[i].items[j].status = .pulled
                } else {
                    t.slots[i].items[j].photos = ["p.jpg"]
                }
            }
        }
        d.trip = t
        _ = archiveTrip(&d)
        return d
    }

    func test留到下次再來_下一趟先排_按兩次不重複() throws {
        var d: AppState = try archived()
        let b: Basket = try XCTUnwrap(d.baskets.first)
        let left: [Stop] = leftToKeep(d, b)
        XCTAssertEqual(left.count, basketLeft(b).count)
        XCTAssertNil(leftKeptLine(d, b))
        XCTAssertEqual(keepLeft(&d, b.id), "\(left.count) 站留到下次再來了。")
        XCTAssertEqual(d.seeds.count, left.count)
        XCTAssertTrue(d.seeds.allSatisfy { (s: Seed) -> Bool in s.stop?.photos == nil }, "照片留在收起來的那一趟")
        XCTAssertTrue(leftToKeep(d, b).isEmpty)
        XCTAssertNil(keepLeft(&d, b.id))
        XCTAssertEqual(leftKeptLine(d, b), "沒去的 \(left.count) 站在「下次再來」，下次開一趟會先排。")
        XCTAssertEqual(wantedIds(d, sameTrip: false), Set<String>(left.map { (it: Stop) -> String in it.id }))
    }

    func test以後不排的_別趟排了的不問() throws {
        var d: AppState = try archived()
        let b: Basket = try XCTUnwrap(d.baskets.first)
        let left: [Stop] = leftToKeep(d, b)
        d.settings.learned = [Learned(id: "l", kind: .place, key: left[0].id, n: left[0].n, source: "測試")]
        var other: Trip = plan([])
        for i in other.slots.indices { other.slots[i].items = [] }
        other.slots[0].items = [left[1]]
        d.trip = other
        let now: [String] = leftToKeep(d, b).map { (it: Stop) -> String in it.id }
        XCTAssertFalse(now.contains(left[0].id))
        XCTAssertFalse(now.contains(left[1].id))
        XCTAssertEqual(now.count, left.count - 2)
    }

    /* ---------- 每個城市：送給 AI、排好之後收 ---------- */

    private let tokyo: CityInfo = CityInfo(
        key: "tokyo", name: "東京", country: "日本", lat: 35.68, lng: 139.76, cc: "JP", zone: "Asia/Tokyo")

    private func tokyoTrip() -> Trip {
        var d: TripDraft = draft(2)
        d.setCity(tokyo)
        return blankTrip(d)
    }

    private func spot(_ id: String, _ n: String, ai: Bool, lat: Double? = nil, lng: Double? = nil) throws -> Stop {
        var it: Stop = try stop("p44")
        it.id = id
        it.n = n
        it.kr = ""
        it.a = nil
        it.lat = lat
        it.lng = lng
        it.ai = ai ? true : nil
        it.mine = ai ? nil : true
        return it
    }

    func test換掉自己加的和點名要的_收進下次再來_AI加的不收() throws {
        var t: Trip = tokyoTrip()
        t.wish = "一定要去甘川洞文化村，想吃海鮮"
        var d: AppState = AppState()
        d.trip = t
        let ai: Stop = try spot("ai1", "歷史館", ai: true)
        let named: Stop = try spot("ai2", "甘川洞文化村（彩色階梯）", ai: true)
        let mine: Stop = try spot("m1", "朋友家", ai: false)
        XCTAssertFalse(wishNames(t, ai))
        XCTAssertTrue(wishNames(t, named))
        XCTAssertFalse(wishNames(nil, named))

        // 「換一個」、下雨換室內
        returnSwapped(&d, ai)
        XCTAssertTrue(d.seeds.isEmpty, "AI 加的被換掉不收")
        returnSwapped(&d, named, why: RAIN_SWAPPED_WHY)
        XCTAssertEqual(d.seeds.first?.why, RAIN_SWAPPED_WHY)
        XCTAssertEqual(d.seeds.first?.city, t.cityNow.key)
        returnSwapped(&d, mine)
        returnSwapped(&d, mine)
        XCTAssertEqual(d.seeds.map { (x: Seed) -> String in x.n }, ["朋友家", "甘川洞文化村（彩色階梯）"])
        XCTAssertEqual(d.seeds.first?.why, SWAPPED_WHY)
        XCTAssertEqual(d.seeds.first?.stop?.mine, true)

        // 聊天請 AI 換
        var trip: Trip = t
        var seeds: [Seed] = []
        let si: Int = try XCTUnwrap(trip.slots.firstIndex { (x: Slot) -> Bool in x.off != true })
        trip.slots[si].items = [mine, ai, named]
        func with(_ n: String) -> [String: Any] {
            return ["n": n, "kr": "", "c": "sight", "s": "S", "tip": "去之前查一下", "lat": 35.68, "lng": 139.76]
        }
        let ops: [Any] = [
            ["op": "replace", "id": "m1", "with": with("室內市場")] as [String: Any],
            ["op": "replace", "id": "ai1", "with": with("水族館")] as [String: Any],
            ["op": "replace", "id": "ai2", "with": with("美術館")] as [String: Any],
        ]
        let done: (changes: [String], notes: [String]) = applyOps(&trip, &seeds, ops, nil, true)
        XCTAssertEqual(done.changes.count, 3, "\(done)")
        XCTAssertEqual(seeds.map { (x: Seed) -> String in x.n }.sorted(), ["朋友家", "甘川洞文化村（彩色階梯）"])
        XCTAssertTrue(seeds.allSatisfy { (x: Seed) -> Bool in x.why == TALK_SWAPPED_WHY })
        XCTAssertEqual(seeds.first?.from?.day, trip.slots[si].day)
        XCTAssertNil(findItem(trip, "m1"))
    }

    func test先排哪幾筆_只算這個城市的_同名一筆_去過的不算() throws {
        var d: AppState = AppState()
        d.seeds = [
            Seed(id: "a", n: "淺草寺", a: "自己加的", why: "想去", city: "tokyo"),
            Seed(id: "b", n: "淺草寺", a: "自己加的", why: "想去", city: "tokyo"),
            Seed(id: "c", n: "清水寺", a: "自己加的", why: "想去", city: "kyoto"),
            Seed(id: "d", n: "晴空塔", a: "自己加的", why: "想去", city: "tokyo"),
        ]
        let t: Trip = tokyoTrip()
        XCTAssertEqual(wantedSeeds(d, t, sameTrip: false).map { (x: Seed) -> String in x.id }, ["a", "d"])
        XCTAssertTrue(wantedSeeds(d, t, sameTrip: true).isEmpty, "回去改條件只算上一版從下次再來排的")
        d.baskets = [
            Basket(
                id: "x", title: "上次", cover: nil, items: [BasketItem(id: nil, n: "晴空塔", s: .L, c: .sight)],
                start: "2026-01-01", days: 3, trip: t)
        ]
        XCTAssertEqual(wantedSeeds(d, t, sameTrip: false).map { (x: Seed) -> String in x.id }, ["a"])
    }

    func testAI排進去的_照片和位置接回來_從下次再來拿掉_沒排的留著_復原都回來() throws {
        var mine: Stop = try spot("mine1", "淺草寺", ai: false, lat: 35.7148, lng: 139.7967)
        mine.photos = ["one.jpg"]
        mine.say = "想看燈籠"
        var d: AppState = AppState()
        d.seeds = [
            Seed(id: "a", n: "淺草寺", a: "自己加的", why: "想去", stop: mine, city: "tokyo"),
            Seed(id: "d", n: "晴空塔", a: "自己加的", why: "想去", city: "tokyo"),
        ]
        var old: Trip = tokyoTrip()
        old.wants = ["a", "d"]
        d.trip = old
        syncAIUsed(&d)
        old = try XCTUnwrap(d.trip)
        let before: AppState = d
        let snap: UndoSnap = undoSnap(d, swap: false)

        var next: Trip = old
        let si: Int = try XCTUnwrap(next.slots.firstIndex { (x: Slot) -> Bool in x.off != true })
        next.slots[si].items = [try spot("ai1", "淺草寺", ai: true, lat: 35.0, lng: 139.0)]
        _ = settleReplan(&d, old, next, byAI: true)
        var trip: Trip = try XCTUnwrap(d.trip)
        let said: String = settleBasket(&d, &trip, old.wants ?? [])
        d.trip = trip

        let hit: Stop = try XCTUnwrap(allItems(trip).first).it
        XCTAssertEqual(hit.id, "mine1")
        XCTAssertEqual(hit.photos, ["one.jpg"])
        XCTAssertEqual(hit.say, "想看燈籠")
        XCTAssertEqual(hit.lat, 35.7148)
        XCTAssertEqual(hit.back, true)
        XCTAssertEqual(d.seeds.map { (x: Seed) -> String in x.id }, ["d"])
        XCTAssertTrue(said.contains("「淺草寺」"), said)
        XCTAssertTrue(said.contains("其他的還留著"), said)

        applyUndo(&d, snap)
        XCTAssertEqual(d.seeds, before.seeds)
        XCTAssertEqual(d.trip?.wants, ["a", "d"])
        XCTAssertTrue(allItems(try XCTUnwrap(d.trip)).isEmpty)
    }

    /* ---------- 先用手機排一版 ---------- */

    func test手機排一版_這趟寫的都留著_先排的進去() throws {
        var d: AppState = AppState()
        d.seeds = [try seed("p44")]
        var t: Trip = blankTrip(draft())
        t.wish = "想逛街"
        t.who = [.kids]
        t.wants = ["s-p44"]
        d.trip = t
        let said: String = try XCTUnwrap(phonePlan(&d))
        let made: Trip = try XCTUnwrap(d.trip)
        XCTAssertNotNil(findItem(made, "p44"))
        XCTAssertTrue(d.seeds.isEmpty)
        XCTAssertFalse(said.isEmpty)
        XCTAssertEqual(made.wish, "想逛街")
        XCTAssertEqual(made.who, [.kids])
        XCTAssertEqual(made.planBy, .app)
        XCTAssertNil(phonePlan(&d), "已經有站就不能蓋掉")
    }

    func test手機排一版_沒資料的城市不排() {
        var d: AppState = AppState()
        d.trip = tokyoTrip()
        let before: AppState = d
        XCTAssertNil(phonePlan(&d))
        XCTAssertEqual(d, before)
    }
}
