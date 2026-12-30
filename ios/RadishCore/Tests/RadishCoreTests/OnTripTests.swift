// 旅途中當下的幾個動作（OnTrip.swift，2026-12-30 客群模擬第三輪）：過了時段還沒去的站一次移走或收起來、
// 用講的可以搬走它們、附近的起點、附近找到的換掉下一站、別天也去、旅途中的三張說法卡。
import XCTest

@testable import RadishCore

private func liveStop(_ id: String, _ n: String, mine: Bool = false, pulled: Bool = false) -> Stop {
    return Stop(
        id: id, n: n, kr: "", a: nil, s: .S, c: .sight, lat: 35.1, lng: 129.1,
        status: pulled ? .pulled : .kept, swaps: 0, why: mine ? "你自己加的" : "測試", mine: mine ? true : nil,
        ai: mine ? nil : true)
}

/// 三天，每天三段都開。第 2 天：上午甲、乙，下午丙，晚上空的。第 3 天上午丁
private func liveTrip() -> Trip {
    var slots: [Slot] = []
    for day in 1...3 {
        for part in PARTS { slots.append(Slot(day: day, part: part, items: [])) }
    }
    var t: Trip = Trip(start: "2027-03-18", days: 3, arrive: .am, leave: .eve, people: 2, slots: slots)
    t.slots[3].items = [liveStop("a", "甲"), liveStop("b", "乙", mine: true)]
    t.slots[4].items = [liveStop("c", "丙")]
    t.slots[6].items = [liveStop("d", "丁")]
    return t
}

private func liveState(_ t: Trip) -> AppState {
    var d: AppState = AppState()
    d.trip = t
    return d
}

private func names(_ t: Trip, _ day: Int, _ part: Part) -> [String] {
    guard let si = slotAt(t, day, part) else { return [] }
    return t.slots[si].items.map { (it: Stop) -> String in it.n }
}

final class OnTripTests: XCTestCase {
    private let pm: TripNow = TripNow(day: 2, part: .pm, clock: "13:00")

    /* ---------- 過了時段、還沒去的站 ---------- */

    func test都移到下一段_放在最前面_去過的後面() throws {
        var t: Trip = liveTrip()
        t.slots[4].items.insert(liveStop("p", "去過的", pulled: true), at: 0)
        var d: AppState = liveState(t)
        XCTAssertEqual(pastMoveTarget(t, pm), .pm)
        XCTAssertEqual(pastMoveAll(&d, pm), "2 站移到今天下午了。")
        let after: Trip = try XCTUnwrap(d.trip)
        XCTAssertEqual(names(after, 2, .am), [])
        XCTAssertEqual(names(after, 2, .pm), ["去過的", "甲", "乙", "丙"])
        XCTAssertTrue(pastStops(after, pm).isEmpty)
        XCTAssertEqual(names(after, 3, .am), ["丁"], "別天不動")
    }

    func test都移到下一段_下午在路上或沒空就放晚上_不在旅途中沒有() throws {
        var t: Trip = liveTrip()
        t.busy = [TripBusy(day: 2, part: .pm)]
        XCTAssertEqual(pastMoveTarget(t, pm), .eve)
        var d: AppState = liveState(t)
        XCTAssertEqual(pastMoveAll(&d, pm), "2 站移到今天晚上了。")
        XCTAssertEqual(names(try XCTUnwrap(d.trip), 2, .eve), ["甲", "乙"])
        XCTAssertNil(pastMoveTarget(liveTrip(), nil))
        XCTAssertNil(pastMoveTarget(liveTrip(), TripNow(day: 2, part: .am, clock: "09:00")), "上午還沒過，沒有要移的")
        var same: AppState = liveState(liveTrip())
        XCTAssertNil(pastMoveAll(&same, nil))
        XCTAssertEqual(same.trip, liveTrip())
    }

    func test這幾站不去了_收進下次再來_順序照行程() throws {
        var d: AppState = liveState(liveTrip())
        XCTAssertEqual(pastDropAll(&d, pm), "2 站放到下次再來了。")
        let after: Trip = try XCTUnwrap(d.trip)
        XCTAssertEqual(names(after, 2, .am), [])
        XCTAssertEqual(names(after, 2, .pm), ["丙"])
        XCTAssertEqual(d.seeds.map { (s: Seed) -> String in s.n }, ["甲", "乙"])
        XCTAssertEqual(d.seeds.first?.stop?.id, "a")
        var none: AppState = liveState(liveTrip())
        XCTAssertNil(pastDropAll(&none, TripNow(day: 2, part: .am, clock: "09:00")))
        XCTAssertTrue(none.seeds.isEmpty)
    }

    func test用講的_過了時段還沒去的可以搬走拿掉_去過的和搬進過了的時段照舊擋() throws {
        var t: Trip = liveTrip()
        t.slots[3].items.append(liveStop("p", "去過的", pulled: true))
        var seeds: [Seed] = []
        let ops: [Any] = [
            ["op": "move", "id": "a", "day": 2, "part": "pm"],
            ["op": "remove", "id": "b"],
            ["op": "move", "id": "p", "day": 2, "part": "pm"],
            ["op": "move", "id": "c", "day": 2, "part": "am"],
        ]
        let done: (changes: [String], notes: [String]) = applyOps(&t, &seeds, ops, pm, true)
        XCTAssertEqual(names(t, 2, .am), ["去過的"])
        XCTAssertEqual(names(t, 2, .pm), ["丙", "甲"])
        XCTAssertEqual(seeds.map { (s: Seed) -> String in s.n }, ["乙"])
        XCTAssertTrue(done.notes.contains { (n: String) -> Bool in n.contains("已經去過了") }, "\(done.notes)")
        XCTAssertTrue(done.notes.contains { (n: String) -> Bool in n.contains("已經過了") }, "\(done.notes)")
    }

    /* ---------- 附近的起點 ---------- */

    func test附近的起點_今天用下一站卡那一站_時段過了還沒去的不算() {
        let t: Trip = liveTrip()
        let st: Settings = defaultSettings()
        XCTAssertEqual(nearbyOrigin(t, st, 2).stopId, "a", "沒給現在：照舊是第一個還沒去的")
        XCTAssertEqual(nearbyOrigin(t, st, 2, pm).stopId, "c")
        XCTAssertEqual(nearbyOrigin(t, st, 2, pm).part, .pm)
        XCTAssertEqual(nearbyOrigin(t, st, 3, pm).stopId, "d", "看的不是今天，照舊")
        // 剩下的時段都沒有站：退回原本的算法
        XCTAssertEqual(nearbyOrigin(t, st, 2, TripNow(day: 2, part: .eve, clock: "19:00")).stopId, "a")
    }

    /* ---------- 附近找到的換掉下一站 ---------- */

    func test換掉下一站_自己放的收進下次再來_AI加的不收() throws {
        let place: Place = try XCTUnwrap(PLACES.first)
        var d: AppState = liveState(liveTrip())
        var out: (ok: Bool, said: String) = nearbySwapPlace(&d, "b", place)
        XCTAssertTrue(out.ok, out.said)
        XCTAssertEqual(out.said, "「乙」換成「\(place.n)」了。")
        XCTAssertEqual(names(try XCTUnwrap(d.trip), 2, .am), ["甲", place.n], "換在原本的位置")
        XCTAssertEqual(d.seeds.map { (s: Seed) -> String in s.n }, ["乙"])
        XCTAssertEqual(d.seeds.first?.why, LIVE_SWAP_WHY)
        XCTAssertEqual(d.seeds.first?.stop?.id, "b")
        // 同一個地方不排兩次
        let before: AppState = d
        out = nearbySwapPlace(&d, "a", place)
        XCTAssertFalse(out.ok)
        XCTAssertEqual(d, before)

        var ai: AppState = liveState(liveTrip())
        XCTAssertTrue(nearbySwapPlace(&ai, "a", place).ok)
        XCTAssertTrue(ai.seeds.isEmpty, "AI 加的被換掉不用收")
        XCTAssertTrue(liveOwnStop(liveStop("m", "自己的", mine: true)))
        XCTAssertFalse(liveOwnStop(liveStop("x", "AI 的")))
    }

    /* ---------- 別天也去 ---------- */

    func test別天也去_一次放好幾天同一個時段_不能放的跳過() throws {
        var t: Trip = liveTrip()
        t.slots[0].off = true
        let rows: [CopyDayRow] = copyDayRows(t, "a", nil)
        XCTAssertEqual(
            rows,
            [
                CopyDayRow(day: 1, open: false, note: "在路上"),
                CopyDayRow(day: 2, open: false, note: "現在在這"),
                CopyDayRow(day: 3, open: true, note: "丁"),
            ])
        t.slots[0].off = nil
        var src: Stop = t.slots[3].items[0]
        src.say = "好玩"
        src.lock = true
        src.clock = "09:00"
        src.memo = "租板在二樓"
        src.mustBook = true
        t.slots[3].items[0] = src
        var d: AppState = liveState(t)
        XCTAssertEqual(copyStopToDays(&d, "a", [3, 1, 2, 9], nil), "「甲」也放到第 1 天、第 3 天上午了。")
        let after: Trip = try XCTUnwrap(d.trip)
        XCTAssertEqual(names(after, 1, .am), ["甲"])
        XCTAssertEqual(names(after, 2, .am), ["甲", "乙"], "原本那天不多放")
        XCTAssertEqual(names(after, 3, .am), ["丁", "甲"])
        let copy: Stop = try XCTUnwrap(after.slots[0].items.first)
        XCTAssertNotEqual(copy.id, "a")
        XCTAssertNotEqual(copy.id, after.slots[6].items[1].id, "每一份都是另外一站")
        XCTAssertEqual(copy.why, COPY_WHY)
        XCTAssertEqual(copy.ai, true, "AI 加的照舊寫 AI 加的")
        XCTAssertNil(copy.say)
        XCTAssertNil(copy.lock)
        XCTAssertNil(copy.clock)
        XCTAssertEqual(copy.memo, "租板在二樓")
        XCTAssertEqual(copy.mustBook, true)
        XCTAssertTrue(liveOwnStop(copy), "重排認得是他自己放的")
        // 已經有同一站的那天、過了的時段不能再放
        XCTAssertNil(copyStopToDays(&d, "a", [1, 3], nil))
        let late: [CopyDayRow] = copyDayRows(liveTrip(), "d", pm)
        XCTAssertEqual(late.map { (r: CopyDayRow) -> Bool in r.open }, [false, false, false])
        XCTAssertEqual(late.map { (r: CopyDayRow) -> String in r.note }, ["已經過了", "已經過了", "現在在這"])
    }

    /* ---------- 旅途中的三張說法卡 ---------- */

    func test旅途中看今天_三張換成下雨晚出門下一站沒開_出發前和別天照舊() {
        let t: Trip = liveTrip()
        let live: [String] = aiSayCards(t, pm, day: 2).map { (c: SayCard) -> String in c.say }
        XCTAssertEqual(live, [SAY_LIVE_RAIN, SAY_LIVE_LATE, SAY_LIVE_SHUT])
        // 今天沒有下一站了：第三張換成問今天要注意什麼
        let eve: [String] = aiSayCards(t, TripNow(day: 2, part: .eve, clock: "19:00"), day: 2)
            .map { (c: SayCard) -> String in c.say }
        XCTAssertEqual(eve, [SAY_LIVE_RAIN, SAY_LIVE_LATE, "今天要注意什麼"])
        let other: [String] = aiSayCards(t, pm, day: 3).map { (c: SayCard) -> String in c.say }
        XCTAssertFalse(other.contains(SAY_LIVE_RAIN))
        XCTAssertTrue(other.contains("多排一間咖啡廳"))
        XCTAssertTrue(aiSayCards(t, nil, day: 2).map { (c: SayCard) -> String in c.say }.contains("多排一間咖啡廳"))
    }
}
