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
        var start: AppState = state()
        var old: Trip = try XCTUnwrap(start.trip)
        let am: Int = try XCTUnwrap(slotAt(old, 3, .am))
        // 上午的站都去過了。還沒去的會往後移，在下面那一條測
        for ii in old.slots[am].items.indices { old.slots[am].items[ii].status = .pulled }
        start.trip = old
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

    /// 睡過頭那天：上午一站去過、一站鎖住、一站還沒去；下午、晚上空著。現在是下午
    func test旅途中_過了的時段還沒去的往後移_去過的鎖住的留在原位() throws {
        let now: TripNow = TripNow(day: 3, part: .pm, clock: "13:00")
        var start: AppState = state()
        var t: Trip = try XCTUnwrap(start.trip)
        for i in t.slots.indices where t.slots[i].day == 3 { t.slots[i].items = [] }
        let used: Set<String> = usedIds(t).union(["p29", "p44"])
        // 小地方、不是吃的、那天下午有開：一定放得進下午
        let pick: Place = try XCTUnwrap(
            PLACES.first { (p: Place) -> Bool in
                return !used.contains(p.id) && p.s == .S && p.c != .eat
                    && closedAtTripPart(t.start, 3, .pm, p.id, partClosedByFacts) == nil
            })
        var gone: Stop = try lockStop("p29")
        gone.status = .pulled
        try lockPut(&t, 3, .am, [gone, lockStop("p44", locked: true), planToStop(pick, "測試")])
        start.trip = t
        for seed in 1...6 {
            var d: AppState = start
            let said: String = try XCTUnwrap(replanDay(&d, 3, now, rnd: seeded(UInt64(seed))))
            let next: Trip = try XCTUnwrap(d.trip)
            let am: Int = try XCTUnwrap(slotAt(next, 3, .am))
            let left: [String] = next.slots[am].items.map { (it: Stop) -> String in it.id }
            XCTAssertEqual(left, ["p29", "p44"], "去過的、鎖住的留在上午（種子 \(seed)）")
            let moved: Found = try XCTUnwrap(findItem(next, pick.id), "還沒去的那一站不能不見（種子 \(seed)）")
            XCTAssertEqual(moved.s.day, 3)
            XCTAssertEqual(moved.s.part, .pm, "移到還沒過的第一段")
            XCTAssertEqual(moved.ii, 0, "排在那一段最前面")
            XCTAssertTrue(said.hasPrefix("第 3 天"), said)
            XCTAssertTrue(said.contains("還沒去的 1 站移到後面的時段"), said)
            XCTAssertEqual(lockSlots(next, except: 3), lockSlots(t, except: 3))
            let ids: [String] = lockIds(next)
            XCTAssertEqual(ids.count, Set<String>(ids).count, "有站排了兩次（種子 \(seed)）")
        }
        // 都去過了就沒有要移的
        var visited: AppState = start
        var all: Trip = t
        let am: Int = try XCTUnwrap(slotAt(all, 3, .am))
        for ii in all.slots[am].items.indices { all.slots[am].items[ii].status = .pulled }
        visited.trip = all
        _ = replanDay(&visited, 3, now, rnd: seeded(1))
        XCTAssertEqual(visited.trip?.slots[am], all.slots[am])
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
        XCTAssertEqual(said, "照新的設定重排了。2 站留在原位，其他重新排過。")
        XCTAssertEqual(findItem(try XCTUnwrap(d.trip), "p9")?.s.day, 2)
    }

    func test天數改短_整站進下次再來_照片備份帶得到_排回來還原() throws {
        var d: AppState = state()
        var t: Trip = try XCTUnwrap(d.trip)
        var it: Stop = try lockStop("p9", locked: true)
        it.photos = ["a.jpg"]
        it.say = "綠豆煎餅"
        it.link = "https://example.com/place"
        try lockPut(&t, 5, .am, [it])
        t.pool = ["望遠市場"]
        d.trip = t
        d.checks[bookKey("p9")] = true
        let before: AppState = d
        var draft: TripDraft = draftOf(t)
        draft.days = 3
        let next: Trip = replanTrip(t, draft, d.settings, checks: d.checks)
        let said: ReplanSaid = settleReplan(&d, t, next)
        XCTAssertEqual(said.kept, "")
        XCTAssertEqual(
            said.lost,
            "「廣藏市場」原本那天沒有了，放進下次再來。「廣藏市場」不在原本那天了，「訂好了」的勾拿掉了，訂位記得改。")
        XCTAssertNil(findItem(next, "p9"))
        XCTAssertEqual(d.trip?.pool, ["望遠市場"], "順路清單只留得住名字，不放那裡")
        XCTAssertNil(d.checks[bookKey("p9")])
        XCTAssertEqual(d.seeds.count, 1)
        XCTAssertEqual(d.seeds.first?.from, SeedFrom(day: 5, part: .am))
        XCTAssertTrue(photoRefs(d).contains("a.jpg"), "清照片、做備份都看這個")

        let saved: AppState = try XCTUnwrap(AppState.hydrate(try JSONEncoder().encode(d)))
        XCTAssertEqual(saved.seeds, d.seeds)
        var back: Trip = try XCTUnwrap(saved.trip)
        var seeds: [Seed] = saved.seeds
        _ = restoreSeed(&back, &seeds, try XCTUnwrap(seeds.first).id)
        let got: Stop = try XCTUnwrap(findItem(back, "p9")).it
        XCTAssertTrue(seeds.isEmpty)
        it.back = true
        XCTAssertEqual(got, it, "照片、那一句、位置、連結、鎖都要還原")

        _ = applyUndo(&d, undoSnap(before, swap: false))
        XCTAssertEqual(d.trip?.slots, before.trip?.slots)
        XCTAssertTrue(d.seeds.isEmpty)
        XCTAssertEqual(d.checks, before.checks, "復原一次，勾也要回來")
    }

    func test整趟重排_訂好_自己加_有照片_寫過的都在原位() throws {
        var start: AppState = state()
        var t: Trip = try XCTUnwrap(start.trip)
        var own: Stop = placedStop("巷口那家", kr: "", lat: 37.56, lng: 126.98, c: .cafe)
        own.id = "mine-1"
        var photo: Stop = try lockStop("p44")
        photo.photos = ["a.jpg"]
        var said: Stop = try lockStop("p9")
        said.say = "好吃"
        try lockPut(&t, 3, .am, [photo])
        try lockPut(&t, 3, .pm, [own, lockStop("p10")])
        try lockPut(&t, 3, .eve, [said])
        start.trip = t
        start.checks[bookKey("p10")] = true
        let ids: [String] = ["p44", "mine-1", "p10", "p9"]

        var once: AppState = start
        var again: AppState = start
        let line: String = try XCTUnwrap(replanCurrent(&once))
        XCTAssertEqual(line, "照新的設定重排了。4 站留在原位，其他重新排過。")
        _ = replanCurrent(&again)
        XCTAssertEqual(once.trip, again.trip, "同樣的條件排出同樣的結果")

        var d: AppState = start
        for _ in 0..<10 {
            _ = reshuffleCurrent(&d)
            for now in [try XCTUnwrap(d.trip), try XCTUnwrap(once.trip)] {
                for id in ids {
                    let x: Found = try XCTUnwrap(findItem(now, id), "\(id) 不見了")
                    XCTAssertEqual(x.s.day, 3, id)
                    XCTAssertEqual(x.s.part, findItem(t, id)?.s.part, id)
                    XCTAssertEqual(x.it, findItem(t, id)?.it, "\(id) 的資料不能變")
                }
                XCTAssertEqual(lockIds(now).count, Set<String>(lockIds(now)).count)
            }
        }
        XCTAssertEqual(d.checks, start.checks, "日期沒變，勾留著")
        XCTAssertTrue(d.seeds.isEmpty)
    }

    func test日期變了_訂好的站留著_勾拿掉_復原打回來() throws {
        var d: AppState = state()
        var t: Trip = try XCTUnwrap(d.trip)
        try lockPut(&t, 3, .pm, [lockStop("p10")])
        d.trip = t
        d.checks[bookKey("p10")] = true
        d.checks["c1"] = true
        let before: AppState = d
        var draft: TripDraft = draftOf(t)
        draft.start = addDays(t.start, 1)
        let next: Trip = replanTrip(t, draft, d.settings, checks: d.checks)
        let said: ReplanSaid = settleReplan(&d, t, next)
        let name: String = try XCTUnwrap(findItem(t, "p10")).it.n
        XCTAssertEqual(findItem(next, "p10")?.s.day, 3)
        XCTAssertEqual(said.kept, "1 站留在原位，其他重新排過。")
        XCTAssertEqual(said.lost, "「\(name)」不在原本那天了，「訂好了」的勾拿掉了，訂位記得改。")
        XCTAssertEqual(d.checks, ["c1": true])
        _ = applyUndo(&d, undoSnap(before, swap: false))
        XCTAssertEqual(d.checks, before.checks)
    }

    func test只改日期不重排_日期變了的勾拿掉_沒變的留著_復原打回來() throws {
        var d: AppState = state()
        var t: Trip = try XCTUnwrap(d.trip)
        try lockPut(&t, 1, .pm, [lockStop("p9")])
        try lockPut(&t, 3, .pm, [lockStop("p10")])
        d.trip = t
        d.checks = [bookKey("p9"): true, bookKey("p10"): true, "c1": true]
        let before: AppState = d

        // 只改到的時間：第 1 天下午變成在路上，那一站放到下次再來，別站的日期沒變
        var late: Trip = t
        XCTAssertTrue(reslotEnds(&late, &d.seeds, arrive: .pm, leave: t.leave).contains("廣藏市場"))
        XCTAssertEqual(dropMovedBooks(&d, t, late), "「廣藏市場」不在原本那天了，「訂好了」的勾拿掉了，訂位記得改。")
        d.trip = late
        XCTAssertEqual(d.checks, [bookKey("p10"): true, "c1": true])
        _ = applyUndo(&d, undoSnap(before, swap: false))
        XCTAssertEqual(d.checks, before.checks)

        // 改出發日：每一站的日期都變了
        var moved: Trip = t
        moved.start = addDays(t.start, 1)
        XCTAssertEqual(
            dropMovedBooks(&d, t, moved), "「廣藏市場」、「明洞逛街」不在原本那天了，「訂好了」的勾拿掉了，訂位記得改。")
        d.trip = moved
        XCTAssertEqual(d.checks, ["c1": true])
        _ = applyUndo(&d, undoSnap(before, swap: false))
        XCTAssertEqual(d.checks, before.checks)
        XCTAssertEqual(dropMovedBooks(&d, t, t), "", "日期沒變，勾留著")
        XCTAssertEqual(d.checks, before.checks)
    }

    func test換一個選的_下次再來排回來的_算自己挑的() throws {
        var t: Trip = try XCTUnwrap(state().trip)
        for i in t.slots.indices { t.slots[i].items = [] }
        let list: [Place] = Array(PLACES.prefix(3))
        try lockPut(&t, 3, .am, [planToStop(list[0], "測試"), planToStop(list[1], "測試")])
        XCTAssertEqual(tripHeld(t, [:]), [])
        XCTAssertNil(replaceWith(&t, list[0].id, list[2]))
        XCTAssertEqual(tripHeld(t, [:]), [list[2].id])
        var seeds: [Seed] = []
        XCTAssertNotNil(seedOut(&t, &seeds, list[1].id, "測試"))
        let seedId: String = try XCTUnwrap(seeds.first).id
        _ = restoreSeed(&t, &seeds, seedId)
        XCTAssertEqual(tripHeld(t, [:]), [list[1].id, list[2].id])
    }

    func test舊檔的下次再來_沒有記號_讀進來補上() throws {
        let seed: Seed = Seed(id: "s1", n: "廣藏市場", a: "", why: "測試", stop: try lockStop("p9"), from: nil)
        let json: Any = try JSONSerialization.jsonObject(with: try JSONEncoder().encode(seed))
        var raw: [String: Any] = try XCTUnwrap(json as? [String: Any])
        var stop: [String: Any] = try XCTUnwrap(raw["stop"] as? [String: Any])
        XCTAssertNotNil(stop.removeValue(forKey: "back"))
        raw["stop"] = stop
        let old: Seed = try JSONDecoder().decode(Seed.self, from: try JSONSerialization.data(withJSONObject: raw))
        XCTAssertEqual(old, seed)
        let bare: Seed = try JSONDecoder().decode(
            Seed.self, from: Data(#"{"id":"s2","n":"某家店","a":"","why":"測試"}"#.utf8))
        XCTAssertNil(bare.stop)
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
        XCTAssertEqual(lightenPick(t, 1, [:])?.id, "p0")
        XCTAssertNotNil(stopFix(t, "p0", nil))
        t.slots[0].items[0].lock = true
        XCTAssertEqual(lightenPick(t, 1, [:])?.id, "p1")
        XCTAssertNil(stopFix(t, "p0", nil))
        let ops: [Any] = localBrain("第 1 天輕鬆一點", t).ops
        XCTAssertEqual((ops.first as? [String: Any])?["id"] as? String, "p1")
        t.slots[0].items[1].lock = true
        XCTAssertNil(lightenPick(t, 1, [:]))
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

    /* ---------- 換之前先列出會換掉誰 ---------- */

    func test重排這一天_列出來的就是真的不見的() throws {
        let start: AppState = try mixed()
        let old: Trip = try XCTUnwrap(start.trip)
        let held: Set<String> = dayHeld(old, 3, start.checks)
        var listed: Int = 0
        for seed in 1...12 {
            var after: AppState = start
            _ = replanDay(&after, 3, nil, rnd: seeded(UInt64(seed)))
            let next: Trip = try XCTUnwrap(after.trip)
            let gone: [String] = replanGone(start, after).map { (x: Found) -> String in x.it.id }
            let lost: [String] = lockIds(old).filter { (id: String) -> Bool in findItem(next, id) == nil }
            XCTAssertEqual(gone, lost, "種子 \(seed)")
            XCTAssertTrue(held.isDisjoint(with: gone), "不動的站不該列進來")
            listed += gone.count
        }
        XCTAssertGreaterThan(listed, 0, "跑了 12 個種子都沒有換掉站，等於沒測到")
        XCTAssertTrue(replanGone(start, start).isEmpty)
    }

    func test天數改短_不見的列出來_收進下次再來的不列() throws {
        var d: AppState = state()
        var t: Trip = try XCTUnwrap(d.trip)
        try lockPut(&t, 5, .am, [lockStop("p9", locked: true)])
        d.trip = t
        var draft: TripDraft = draftOf(t)
        draft.days = 3
        let next: Trip = replanTrip(t, draft, d.settings, checks: d.checks)
        var after: AppState = d
        _ = settleReplan(&after, t, next)
        let gone: [Found] = replanGone(d, after)
        XCTAssertFalse(gone.isEmpty, "五天改三天，一定有站放不下")
        XCTAssertEqual(after.seeds.count, 1)
        for x in gone {
            XCTAssertNotEqual(x.it.id, "p9", "收進下次再來的由提示條講，不要列兩次")
            XCTAssertNil(findItem(next, x.it.id), x.it.n)
        }
    }

    func test拿掉和換上分開寫_是零的不寫() {
        XCTAssertEqual(replanCountText(gone: 11, fresh: 12), "拿掉 11 站、換上 12 站")
        XCTAssertEqual(replanCountText(gone: 2, fresh: 0), "拿掉 2 站")
        XCTAssertEqual(replanCountText(gone: 0, fresh: 3), "換上 3 站")
        XCTAssertEqual(replanCountText(gone: 0, fresh: 0), "")
    }

    /// 先列出來的標題和換完那一句同一組數字，也跟前後的站數對得起來
    func test整趟換一版_前後講的站數一樣() throws {
        let start: AppState = state()
        let old: Trip = try XCTUnwrap(start.trip)
        for _ in 0..<8 {
            let plan: WholeReplan = wholeReplan(start, shuffled: true)
            let next: Trip = try XCTUnwrap(plan.made.trip)
            let title: String = replanCountText(gone: plan.gone.count, fresh: plan.fresh.count)
            if !title.isEmpty {
                XCTAssertTrue((plan.said ?? "").hasPrefix(title + "，條件一樣。"), "\(title)／\(plan.said ?? "")")
            }
            let kept: Int = plan.made.seeds.count - start.seeds.count
            XCTAssertEqual(allItems(old).count - plan.gone.count - kept + plan.fresh.count, allItems(next).count)
        }
    }

    func test整趟換一版_換上去的就是列的那一份() throws {
        let start: AppState = state()
        let old: Trip = try XCTUnwrap(start.trip)
        for shuffled in [true, false] {
            let plan: WholeReplan = wholeReplan(start, shuffled: shuffled)
            var d: AppState = start
            XCTAssertTrue(wholeReplanStill(d, plan))
            putWholeReplan(&d, plan)
            XCTAssertEqual(d.trip, plan.made.trip)
            let next: Trip = try XCTUnwrap(d.trip)
            for x in plan.gone {
                XCTAssertNotNil(findItem(old, x.it.id))
                XCTAssertNil(findItem(next, x.it.id), x.it.n)
            }
            _ = applyUndo(&d, undoSnap(start, swap: false))
            XCTAssertEqual(d.trip?.slots, old.slots)
        }
        var changed: AppState = start
        changed.trip?.people = 3
        XCTAssertFalse(wholeReplanStill(changed, wholeReplan(start, shuffled: true)))
    }

    func test列出來之後行程_勾_時段變了_那一版就不能用() throws {
        let d: AppState = state()
        let trip: Trip = try XCTUnwrap(d.trip)
        let now: TripNow = TripNow(day: 3, part: .am, clock: "10:00")
        let ready: ReplanReady = ReplanReady(
            before: trip, checks: d.checks, at: now, next: trip, gone: [], said: nil)
        XCTAssertTrue(replanStill(d, ready, TripNow(day: 3, part: .am, clock: "10:05")), "只過了幾分鐘照樣能用")
        XCTAssertFalse(replanStill(d, ready, TripNow(day: 3, part: .pm, clock: "12:00")))
        XCTAssertFalse(replanStill(d, ready, nil))
        var booked: AppState = d
        booked.checks[bookKey("p10")] = true
        XCTAssertFalse(replanStill(booked, ready, now))
        var changed: AppState = d
        changed.trip?.people = 3
        XCTAssertFalse(replanStill(changed, ready, now))
    }

    /// 換上誰：新的一版有、原本沒有的，都在那一天
    func test重排這一天_換上的也列得出來() throws {
        let start: AppState = state()
        let old: Trip = try XCTUnwrap(start.trip)
        for seed in 1...6 {
            var d: AppState = start
            _ = replanDay(&d, 3, nil, rnd: seeded(UInt64(seed)))
            let next: Trip = try XCTUnwrap(d.trip)
            let fresh: [Found] = replanFresh(old, next)
            XCTAssertEqual(Set(fresh.map { (x: Found) -> String in x.it.id }), usedIds(next).subtracting(usedIds(old)))
            XCTAssertTrue(fresh.allSatisfy { (x: Found) -> Bool in x.s.day == 3 })
        }
    }
}
