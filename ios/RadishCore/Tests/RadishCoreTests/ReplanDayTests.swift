// 鎖住某一站、只重排一天（ReplanDay.swift）：誰能動、誰不能動那張表，加上不重複、不排休館日、一次復原。
// 重排用固定亂數，跑好幾個種子，看的是規則有沒有守住，不看排出哪一站。SwiftUI 版才有。
import XCTest

@testable import RadishCore

/// 固定亂數：同一個種子每次都一樣
private func seeded(_ seed: UInt64) -> () -> Double {
    var x: UInt64 = seed
    return { () -> Double in
        x = x &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(x >> 11) / 9_007_199_254_740_992.0
    }
}

private func lockStop(_ id: String, locked: Bool = false) throws -> Stop {
    let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.id == id }, "資料包裡沒有 \(id)")
    var it: Stop = planToStop(p, "測試")
    it.lock = locked ? true : nil
    return it
}

/// 某一天某個時段換成這幾站。先從整趟拿掉同代號的，免得出現兩次
private func lockPut(_ t: inout Trip, _ day: Int, _ part: Part, _ items: [Stop]) throws {
    let ids: Set<String> = Set<String>(items.map { (it: Stop) -> String in it.id })
    for i in t.slots.indices {
        t.slots[i].items.removeAll { (it: Stop) -> Bool in ids.contains(it.id) }
    }
    let si: Int = try XCTUnwrap(slotAt(t, day, part))
    t.slots[si].items = items
    t.slots[si].rest = items.isEmpty
}

private func lockSlots(_ t: Trip, except day: Int) -> [Slot] {
    return t.slots.filter { (s: Slot) -> Bool in s.day != day }
}

private func lockIds(_ t: Trip) -> [String] {
    return allItems(t).map { (x: Found) -> String in x.it.id }
}

final class ReplanDayTests: XCTestCase {
    /// 2027-04-13（二）出發五天，第 1 天上午到、第 5 天下午走
    private func state() -> AppState {
        var d: AppState = AppState()
        d.settings = defaultSettings()
        d.trip = generate(
            TripDraft(city: "seoul", base: .C, start: "2027-04-13", days: 5, arrive: .am, leave: .pm, people: 2),
            defaultSettings())
        return d
    }

    /// 第 3 天：上午一站鎖住；下午自己加的、標訂好的；晚上一站能動、一站拔起來了
    private func mixed() throws -> AppState {
        var d: AppState = state()
        var t: Trip = try XCTUnwrap(d.trip)
        var own: Stop = placedStop("巷口那家", kr: "", lat: 37.56, lng: 126.98, c: .cafe)
        own.id = "mine-1"
        var pulled: Stop = try lockStop("p29")
        pulled.status = .pulled
        pulled.say = "風很大"
        try lockPut(&t, 3, .am, [lockStop("p44", locked: true)])
        try lockPut(&t, 3, .pm, [own, lockStop("p10")])
        try lockPut(&t, 3, .eve, [lockStop("p9"), pulled])
        d.trip = t
        d.checks[bookKey("p10")] = true
        return d
    }

    /* ---------- 重排這一天 ---------- */

    func test每一天都能重排_別天沒變_不重複_不排到不開的() throws {
        let start: AppState = state()
        let old: Trip = try XCTUnwrap(start.trip)
        let had: Set<String> = usedIds(old)
        for day in 1...5 {
            for seed in 1...6 {
                var d: AppState = start
                let tag: String = "第 \(day) 天、種子 \(seed)"
                let said: String = try XCTUnwrap(replanDay(&d, day, nil, rnd: seeded(UInt64(seed))))
                let next: Trip = try XCTUnwrap(d.trip)
                if day > 1 && day < 5 {
                    XCTAssertTrue(said.hasPrefix("第 \(day) 天重排好了"), "\(tag)：\(said)")
                    XCTAssertFalse(dayStops(next, day).isEmpty, tag)
                }
                XCTAssertEqual(lockSlots(next, except: day), lockSlots(old, except: day), tag)
                var same: Trip = next
                same.slots = old.slots
                XCTAssertEqual(same, old, "\(tag)：站以外的都不能動")
                let ids: [String] = lockIds(next)
                XCTAssertEqual(ids.count, Set<String>(ids).count, "\(tag)：有站排了兩次")
                XCTAssertLessThanOrEqual(bigCount(next, day), 2, tag)
                for x in dayStops(next, day) where !had.contains(x.it.id) {
                    XCTAssertNil(closedOnTripDay(next.start, day, x.it.id, closedByFacts), "\(tag) \(x.it.n)")
                    XCTAssertNil(
                        closedAtTripPart(next.start, day, x.s.part, x.it.id, partClosedByFacts), "\(tag) \(x.it.n)")
                    if day == 1 || day == 5 { XCTAssertFalse(isBig(x.it), "\(tag)：頭尾兩天只排小地方") }
                }
            }
        }
    }

    func test鎖住_訂好_自己加_拔起來的都在原位() throws {
        let start: AppState = try mixed()
        let old: Trip = try XCTUnwrap(start.trip)
        XCTAssertEqual(dayHeld(old, 3, start.checks), ["p44", "mine-1", "p10", "p29"])
        for seed in 1...12 {
            var d: AppState = start
            let said: String = try XCTUnwrap(replanDay(&d, 3, nil, rnd: seeded(UInt64(seed))))
            let next: Trip = try XCTUnwrap(d.trip)
            for id in ["p44", "mine-1", "p10", "p29"] {
                let was: Found = try XCTUnwrap(findItem(old, id))
                let now: Found = try XCTUnwrap(findItem(next, id), "\(id) 不見了（種子 \(seed)）")
                XCTAssertEqual(now.si, was.si, id)
                XCTAssertEqual(now.it, was.it, "\(id) 的資料不能變")
            }
            let own: Int = try XCTUnwrap(findItem(next, "mine-1")?.ii)
            let booked: Int = try XCTUnwrap(findItem(next, "p10")?.ii)
            XCTAssertLessThan(own, booked, "原本的順序要留著")
            XCTAssertLessThanOrEqual(bigCount(next, 3), 2)
            XCTAssertTrue(said.hasPrefix("第 3 天"), said)
        }
    }

    func test自己從資料包加的_附近排進來的_有照片的也不動() throws {
        var t: Trip = try XCTUnwrap(state().trip)
        for i in t.slots.indices where t.slots[i].day == 3 { t.slots[i].items = [] }
        let used: Set<String> = usedIds(t)
        let free: [Place] = PLACES.filter { (p: Place) -> Bool in !used.contains(p.id) }
        var seeds: [Seed] = []
        _ = addKnown(&t, &seeds, free[0], 3, part: .am)
        XCTAssertNil(addNearby(&t, free[1], 3, .pm))
        var photo: Stop = planToStop(free[2], "測試")
        photo.photos = ["a.jpg"]
        let si: Int = try XCTUnwrap(slotAt(t, 3, .eve))
        t.slots[si].items = [photo, planToStop(free[3], "測試")]
        XCTAssertEqual(dayHeld(t, 3, [:]), [free[0].id, free[1].id, free[2].id])
    }

    func test旅途中_過了的時段不動_過了的天不排() throws {
        let now: TripNow = TripNow(day: 3, part: .pm, clock: "13:00")
        let start: AppState = state()
        let old: Trip = try XCTUnwrap(start.trip)
        let am: Int = try XCTUnwrap(slotAt(old, 3, .am))
        for seed in 1...6 {
            var d: AppState = start
            _ = replanDay(&d, 3, now, rnd: seeded(UInt64(seed)))
            XCTAssertEqual(d.trip?.slots[am], old.slots[am], "上午已經過了")
            var past: AppState = start
            _ = replanDay(&past, 2, now, rnd: seeded(UInt64(seed)))
            XCTAssertEqual(past.trip, old)
        }
        XCTAssertFalse(canReplanDay(old, 2, now))
        XCTAssertTrue(canReplanDay(old, 3, now))
        XCTAssertTrue(canReplanDay(old, 4, now))
    }

    func test下次再來裡的不排_沒有別的可以換就不動() throws {
        var d: AppState = state()
        let old: Trip? = d.trip
        d.seeds = PLACES.map { (p: Place) -> Seed in
            return Seed(id: "s-\(p.id)", n: p.n, a: "", why: "", stop: planToStop(p, "測試"), from: nil)
        }
        XCTAssertEqual(replanDay(&d, 3, nil, rnd: seeded(1)), "附近沒有別的可以換了，第 3 天沒有動。")
        XCTAssertEqual(d.trip, old)
    }

    func test固定亂數結果一樣_一次就復原() throws {
        let start: AppState = try mixed()
        var a: AppState = start
        var b: AppState = start
        XCTAssertEqual(replanDay(&a, 3, nil, rnd: seeded(7)), replanDay(&b, 3, nil, rnd: seeded(7)))
        XCTAssertEqual(a.trip, b.trip)
        _ = applyUndo(&a, undoSnap(start, swap: false))
        XCTAssertEqual(a.trip?.slots, start.trip?.slots)
    }

    /* ---------- 整趟重排 ---------- */

    func test換一版20次_鎖住的都在原本那天那個時段() throws {
        var d: AppState = state()
        var t: Trip = try XCTUnwrap(d.trip)
        try lockPut(&t, 2, .pm, [lockStop("p9", locked: true)])
        try lockPut(&t, 4, .am, [lockStop("p44", locked: true)])
        d.trip = t
        for _ in 0..<20 {
            _ = reshuffleCurrent(&d)
            let now: Trip = try XCTUnwrap(d.trip)
            XCTAssertEqual(findItem(now, "p9")?.s.day, 2)
            XCTAssertEqual(findItem(now, "p9")?.s.part, .pm)
            XCTAssertEqual(findItem(now, "p44")?.s.day, 4)
            XCTAssertEqual(findItem(now, "p44")?.s.part, .am)
            XCTAssertEqual(findItem(now, "p44")?.it.lock, true)
            let ids: [String] = lockIds(now)
            XCTAssertEqual(ids.count, Set<String>(ids).count)
            for day in 1...5 { XCTAssertLessThanOrEqual(bigCount(now, day), 2) }
        }
        let said: String = try XCTUnwrap(replanCurrent(&d))
        XCTAssertTrue(said.hasSuffix("你說不要動的 2 站還在原位。"), said)
        XCTAssertEqual(findItem(try XCTUnwrap(d.trip), "p9")?.s.day, 2)
    }

    func test天數改短_鎖住的進順路清單_講出來() throws {
        var t: Trip = try XCTUnwrap(state().trip)
        try lockPut(&t, 5, .am, [lockStop("p9", locked: true)])
        t.pool = ["望遠市場"]
        var draft: TripDraft = draftOf(t)
        draft.days = 3
        let next: Trip = replanTrip(t, draft, defaultSettings())
        XCTAssertNil(findItem(next, "p9"))
        XCTAssertEqual(next.pool, ["望遠市場", "廣藏市場"])
        XCTAssertEqual(lockedLost(t, next), "「廣藏市場」原本在第 5 天，現在沒有那天了，先放進順路有空再去。")
        XCTAssertEqual(lockedAfter(t, next), lockedLost(t, next))
    }

    /* ---------- AI、路線建議、今天排輕一點 ---------- */

    func testAI的五種改法都擋_按了套用也一樣() throws {
        let t: Trip = try XCTUnwrap(mixed().trip)
        let used: Set<String> = usedIds(t)
        let other: Place = try XCTUnwrap(PLACES.first { (p: Place) -> Bool in !used.contains(p.id) })
        let ops: [Op] = [
            Op.move(id: "p44", day: 4, part: .am),
            Op.remove(id: "p44"),
            Op.replace(id: "p44", with: .id(other.id)),
            Op.swapParts(day: 3, a: .am, b: .pm),
        ]
        for op in ops {
            var next: Trip = t
            var seeds: [Seed] = []
            let r: (changes: [String], notes: [String]) = applyOps(&next, &seeds, [op] as [Any], nil, true)
            XCTAssertEqual(next, t, "\(op)")
            XCTAssertEqual(r.changes, [])
            XCTAssertEqual(r.notes, ["「國立中央博物館」你說過不要動，沒有動它"], "\(op)")
        }
        // 整天對調：那天不能有拔起來的站，不然先被那條擋掉
        var plain: Trip = try XCTUnwrap(state().trip)
        try lockPut(&plain, 3, .am, [lockStop("p44", locked: true)])
        var after: Trip = plain
        var seeds: [Seed] = []
        let swap: [Any] = [Op.swapDays(a: 3, b: 4)]
        let r: (changes: [String], notes: [String]) = applyOps(&after, &seeds, swap, nil, true)
        XCTAssertEqual(after, plain)
        XCTAssertEqual(r.notes, ["「國立中央博物館」你說過不要動，沒有動它"])
        XCTAssertTrue(aiPrompt("你好", plain, defaultSettings(), []).contains("不要動這幾站：[p44] 國立中央博物館"))
        XCTAssertFalse(aiPrompt("你好", try XCTUnwrap(state().trip), defaultSettings(), []).contains("不要動這幾站"))
    }

    func test路線建議不提鎖住的站() throws {
        let slots: [Slot] = [
            Slot(day: 1, part: .am, items: [try lockStop("p0")]),
            Slot(day: 1, part: .pm, items: [try lockStop("p24", locked: true)]),
            Slot(day: 1, part: .eve, items: [try lockStop("p10")]),
        ]
        let t: Trip = Trip(start: "2026-12-16", days: 1, arrive: .am, leave: .eve, people: 2, slots: slots)
        let st: Settings = defaultSettings()
        if case .plan(let p) = routePhone(t, st, 1, nil) {
            XCTAssertFalse(p.moves.contains { (m: RouteMove) -> Bool in m.id == "p24" }, "\(p.moves)")
        }
        guard case .broken = routeTry(t, st, 1, [Op.move(id: "p24", day: 1, part: .eve)], nil, by: .ai) else {
            return XCTFail("AI 要動鎖住的站，要擋掉")
        }
        XCTAssertTrue(routePrompt(t, st, 1).contains(",不要動)"))
    }

    func test排輕一點_修法_都跳過鎖住的() throws {
        // 2027-04-13 是週二，景福宮休館
        let slots: [Slot] = [
            Slot(day: 1, part: .pm, items: [try lockStop("p0"), try lockStop("p1")]),
            Slot(day: 1, part: .eve, rest: true, items: []),
            Slot(day: 2, part: .am, rest: true, items: []),
        ]
        var t: Trip = Trip(start: "2027-04-13", days: 2, arrive: .am, leave: .eve, people: 2, slots: slots)
        XCTAssertEqual(lightenPick(t, 1)?.id, "p0")
        XCTAssertNotNil(stopFix(t, "p0", nil))
        t.slots[0].items[0].lock = true
        XCTAssertEqual(lightenPick(t, 1)?.id, "p1")
        XCTAssertNil(stopFix(t, "p0", nil))
        let ops: [Any] = localBrain("第 1 天輕鬆一點", t).ops
        XCTAssertEqual((ops.first as? [String: Any])?["id"] as? String, "p1")
        t.slots[0].items[1].lock = true
        XCTAssertNil(lightenPick(t, 1))
        XCTAssertTrue(localBrain("第 1 天輕鬆一點", t).ops.isEmpty)
    }

    /* ---------- 使用者自己動 ---------- */

    func test自己移了鎖還在_換成別的站就沒有鎖_開關關得掉() throws {
        var d: AppState = try mixed()
        var t: Trip = try XCTUnwrap(d.trip)
        XCTAssertNil(moveItem(&t, "p44", 4, .pm))
        XCTAssertEqual(findItem(t, "p44")?.it.lock, true)
        let used: Set<String> = usedIds(t)
        let other: Place = try XCTUnwrap(PLACES.first { (p: Place) -> Bool in !used.contains(p.id) })
        XCTAssertNil(replaceWith(&t, "p44", other))
        XCTAssertNil(findItem(t, other.id)?.it.lock)

        XCTAssertNotNil(setStopLock(&d, "p44", false))
        XCTAssertNil(d.trip.flatMap { (x: Trip) -> Found? in findItem(x, "p44") }?.it.lock)
        XCTAssertNotNil(setStopLock(&d, "p44", true))
        XCTAssertEqual(d.trip.flatMap { (x: Trip) -> Found? in findItem(x, "p44") }?.it.lock, true)
        XCTAssertNil(setStopLock(&d, "沒有這站", true))
    }
}
