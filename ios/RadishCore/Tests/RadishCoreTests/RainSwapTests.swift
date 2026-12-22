// 下雨換室內（RainSwap.swift）：哪些站會換、換成的都在室內、不重複。
import XCTest

@testable import RadishCore

private func rainStop(_ id: String) throws -> Stop {
    let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.id == id }, "資料包裡沒有 \(id)")
    return planToStop(p, "測試")
}

final class RainSwapTests: XCTestCase {
    /// 2027-04-13（二）出發五天，只有第 3 天有站：上午石村湖、下午首爾林、晚上弘大
    private func state() throws -> AppState {
        var d: AppState = AppState()
        d.settings = defaultSettings()
        var t: Trip = generate(
            TripDraft(city: "seoul", base: .C, start: "2027-04-13", days: 5, arrive: .am, leave: .pm, people: 2),
            defaultSettings())
        for i in t.slots.indices { t.slots[i].items = [] }
        for (id, part) in [("p29", Part.am), ("p25", Part.pm), ("p21", Part.eve)] {
            let si: Int = try XCTUnwrap(slotAt(t, 3, part))
            t.slots[si].items = [try rainStop(id)]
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
}
