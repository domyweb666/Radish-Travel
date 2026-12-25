// 下雨換室內（RainSwap.swift）：哪些站會換（戶外的，和名單上的宮殿、老街）、換成的都在室內、不重複。
import XCTest

@testable import RadishCore

private func rainStop(_ id: String) throws -> Stop {
    let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.id == id }, "資料包裡沒有 \(id)")
    return planToStop(p, "測試")
}

final class RainSwapTests: XCTestCase {
    /// 平常那一組：上午石村湖、下午首爾林、晚上弘大
    private let usualStops: [(String, Part)] = [("p29", Part.am), ("p25", Part.pm), ("p21", Part.eve)]

    /// 2027-04-13（二）出發五天，只有第 3 天（週四）有站。沒給就是平常那一組；同一個時段給兩站，照給的順序排
    private func state(_ stops: [(String, Part)]? = nil) throws -> AppState {
        var d: AppState = AppState()
        d.settings = defaultSettings()
        var t: Trip = generate(
            TripDraft(city: "seoul", base: .C, start: "2027-04-13", days: 5, arrive: .am, leave: .pm, people: 2),
            defaultSettings())
        for i in t.slots.indices { t.slots[i].items = [] }
        for (id, part) in stops ?? usualStops {
            let si: Int = try XCTUnwrap(slotAt(t, 3, part))
            t.slots[si].items.append(try rainStop(id))
        }
        d.trip = t
        return d
    }

    private func change(_ d: inout AppState, _ id: String, _ edit: (inout Stop) -> Void) throws {
        var t: Trip = try XCTUnwrap(d.trip)
        let x: Found = try XCTUnwrap(findItem(t, id))
        edit(&t.slots[x.si].items[x.ii])
        d.trip = t
    }

    private func outs(_ d: AppState, _ now: TripNow? = nil) -> [String] {
        return rainPlan(d, 3, now).map { (p: RainPick) -> String in p.outId }
    }

    func test戶外的換成室內_不重複_別的站沒動() throws {
        var d: AppState = try state()
        let picks: [RainPick] = rainPlan(d, 3, nil)
        XCTAssertEqual(picks.map { (p: RainPick) -> String in p.outId }, ["p29", "p25"])
        for p in picks {
            XCTAssertTrue(rainIndoor(p.place), p.place.n)
            XCTAssertFalse(outdoor(p.place), p.place.n)
            XCTAssertNotEqual(p.place.b, true, "要先訂的當天訂不到：\(p.place.n)")
        }
        XCTAssertEqual(applyRain(&d, 3, picks), "第 3 天換了 2 站，換上的都在室內")
        let t: Trip = try XCTUnwrap(d.trip)
        let ids: [String] = allItems(t).map { (x: Found) -> String in x.it.id }
        XCTAssertEqual(ids.count, 3)
        XCTAssertEqual(Set<String>(ids).count, 3, "\(ids)")
        XCTAssertEqual(ids.last, "p21")
        XCTAssertEqual(closedNotes(t, caution: { (_: String, _: String) -> String? in nil }), [], "換上的那個時段都有開")
        XCTAssertTrue(rainStops(d, 3, nil).isEmpty, "換完就沒有戶外的了")
    }

    func test鎖住_訂好_自己加的_去過的都不換() throws {
        var locked: AppState = try state()
        try change(&locked, "p29") { (it: inout Stop) -> Void in it.lock = true }
        XCTAssertEqual(outs(locked), ["p25"])
        var booked: AppState = try state()
        booked.checks[bookKey("p25")] = true
        XCTAssertEqual(outs(booked), ["p29"])
        var own: AppState = try state()
        try change(&own, "p29") { (it: inout Stop) -> Void in it.mine = true }
        XCTAssertEqual(outs(own), ["p25"])
        var done: AppState = try state()
        try change(&done, "p29") { (it: inout Stop) -> Void in it.status = .pulled }
        XCTAssertEqual(outs(done), ["p25"])
    }

    func test過了的時段不換_沒有戶外站就沒有() throws {
        let d: AppState = try state()
        XCTAssertEqual(outs(d, TripNow(day: 3, part: .pm, clock: "14:00")), ["p25"])
        XCTAssertEqual(rainPlan(d, 2, nil), [])
        XCTAssertTrue(rainStops(d, 2, nil).isEmpty)
    }

    /// 景福宮不是 outdoor()（排行程算天氣那個），但整段在露天走，列在名單上，下雨一樣換
    func test景福宮會換_換上的在室內_別的站沒動() throws {
        var d: AppState = try state([("p0", Part.am), ("p31", Part.pm), ("p21", Part.eve)])
        let palace: Stop = try rainStop("p0")
        XCTAssertFalse(outdoor(palace), "outdoor() 沒有改，景福宮還是不算")
        XCTAssertEqual(rainStops(d, 3, nil).map { (x: Found) -> String in x.it.id }, ["p0"])
        let picks: [RainPick] = rainPlan(d, 3, nil)
        XCTAssertEqual(picks.map { (p: RainPick) -> String in p.outId }, ["p0"])
        let place: Place = try XCTUnwrap(picks.first).place
        XCTAssertTrue(rainIndoor(place), place.n)
        XCTAssertEqual(place.s, StopSize.L, "主要景點換主要景點：\(place.n)")
        XCTAssertNotEqual(place.b, true, "要先訂的當天訂不到：\(place.n)")
        XCTAssertEqual(applyRain(&d, 3, picks), "第 3 天換了 1 站，換上的都在室內")
        let ids: [String] = allItems(try XCTUnwrap(d.trip)).map { (x: Found) -> String in x.it.id }
        XCTAssertEqual(ids, [place.id, "p31", "p21"])
        XCTAssertTrue(rainStops(d, 3, nil).isEmpty, "換完就沒有會換的了")
    }

    /// 名單上四個：景福宮、北村韓屋村、昌德宮與後苑、仁寺洞街。換成哪裡看那天附近有什麼，這裡只看換上的對不對
    func test宮殿和老街都算會換的_換上的在室內不重複() throws {
        let d: AppState = try state([("p0", Part.am), ("p2", Part.am), ("p6", Part.pm), ("p8", Part.pm)])
        XCTAssertEqual(rainStops(d, 3, nil).map { (x: Found) -> String in x.it.id }, ["p0", "p2", "p6", "p8"])
        let picks: [RainPick] = rainPlan(d, 3, nil)
        XCTAssertFalse(picks.isEmpty)
        let t: Trip = try XCTUnwrap(d.trip)
        for p in picks {
            XCTAssertTrue(rainIndoor(p.place), p.place.n)
            XCTAssertNotEqual(p.place.b, true, "要先訂的當天訂不到：\(p.place.n)")
            let old: Found = try XCTUnwrap(findItem(t, p.outId))
            XCTAssertEqual(p.place.s, old.it.s, "大小要一樣：\(p.outName) 換 \(p.place.n)")
        }
        let into: [String] = picks.map { (p: RainPick) -> String in p.place.id }
        XCTAssertEqual(Set<String>(into).count, into.count, "兩站換成同一個地方：\(into)")
    }

    func test景福宮訂好_鎖住就不換() throws {
        let stops: [(String, Part)] = [("p0", Part.am), ("p25", Part.pm)]
        let plain: AppState = try state(stops)
        XCTAssertEqual(outs(plain), ["p0", "p25"])
        var booked: AppState = try state(stops)
        booked.checks[bookKey("p0")] = true
        XCTAssertEqual(outs(booked), ["p25"])
        var locked: AppState = try state(stops)
        try change(&locked, "p0") { (it: inout Stop) -> Void in it.lock = true }
        XCTAssertEqual(outs(locked), ["p25"])
        var only: AppState = try state([("p0", Part.am)])
        only.checks[bookKey("p0")] = true
        XCTAssertTrue(rainStops(only, 3, nil).isEmpty)
        XCTAssertEqual(rainPlan(only, 3, nil), [])
    }

    /// 美術館在室內、明洞逛街沒有列在名單上（露天商圈還沒定）、弘大的夜晚也不是：都不換
    func test名單外的站不換() throws {
        let d: AppState = try state([("p1", Part.am), ("p10", Part.pm), ("p21", Part.eve)])
        XCTAssertTrue(rainStops(d, 3, nil).isEmpty)
        XCTAssertEqual(rainPlan(d, 3, nil), [])
        for id in ["p1", "p10", "p21"] {
            let it: Stop = try rainStop(id)
            XCTAssertFalse(rainOut(it), id)
        }
    }

    func test找不到就不動() throws {
        var d: AppState = try state()
        let old: Trip? = d.trip
        let none: [RainPick] = rainPlan(d, 3, nil, closed: { (_: String, _: String) -> String? in "測試不開" })
        XCTAssertEqual(none, [])
        XCTAssertEqual(applyRain(&d, 3, none), RAIN_NONE)
        XCTAssertEqual(d.trip, old)
    }

    /// 清單照代號寫的，資料包改了代號要跟著改
    func test室內清單的代號都還在() {
        let hit: [Place] = PLACES.filter { (p: Place) -> Bool in rainIndoor(p) }
        XCTAssertEqual(hit.count, 14, "\(hit.map { (p: Place) -> String in p.id })")
    }

    /// 露天名單也是照代號寫的。outdoor() 本來就認的不算在這四個裡面
    func test露天名單的代號都還在() {
        let hit: [Place] = PLACES.filter { (p: Place) -> Bool in !outdoor(p) && rainOut(planToStop(p, "測試")) }
        XCTAssertEqual(
            hit.map { (p: Place) -> String in p.id }, ["p0", "p2", "p6", "p8"],
            "\(hit.map { (p: Place) -> String in p.n })")
    }
}
