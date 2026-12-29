// 客群模擬驗收第二批找到的新問題（2026-12-29）：留白是誰說的、出發地的預設、開一趟復原後懷孕還在、
// 凌晨回哪一間、人到了收掉入境、旅途中剩下全是留白。
import XCTest

@testable import RadishCore

final class PersonaR3Tests: XCTestCase {
    override func tearDown() {
        HomeFrom.phone = "TW"
        HomeFrom.picked = nil
        super.tearDown()
    }

    private func stop(_ id: String) -> Stop {
        return Stop(
            id: id, n: id, kr: "", a: nil, s: .S, c: .sight, lat: 35.68, lng: 139.76, status: .kept, swaps: 0, why: "",
            ai: true)
    }

    private func draft(_ days: Int = 4) -> TripDraft {
        var d: TripDraft = TripDraft(start: "2027-04-20", days: days, arrive: .am, leave: .eve, people: 2)
        d.city = "tokyo"
        d.cityInfo = CityInfo(key: "tokyo", name: "東京", country: "日本", lat: 35.68, lng: 139.76, cc: "JP")
        return d
    }

    /// 東京，每天上午各一站
    private func tokyo() throws -> Trip {
        var t: Trip = blankTrip(draft())
        for day in 2...4 { t.slots[try at(t, day, .am)].items = [stop("s\(day)")] }
        return t
    }

    private func at(_ t: Trip, _ day: Int, _ part: Part) throws -> Int {
        return try XCTUnwrap(slotAt(t, day, part))
    }

    private func rests(_ t: Trip, _ now: TripNow? = nil) -> String {
        return tripRestText(t, now)
    }

    /* ---------- 1. 他說要留白的，跟剛好空著的 ---------- */

    func test移走和拿掉之後空出來的_重排可以補() throws {
        var t: Trip = try tokyo()
        XCTAssertNil(moveItem(&t, "s2", 2, .eve))
        XCTAssertTrue(t.slots[try at(t, 2, .am)].rest)
        XCTAssertEqual(rests(t), "", "移走的")
        var d: AppState = AppState()
        d.trip = t
        XCTAssertNotNil(dropStop(&d, "s3", nil))
        let after: Trip = try XCTUnwrap(d.trip)
        XCTAssertEqual(rests(after), "", "這站不去的")
        XCTAssertFalse(tripHabitText(after, defaultSettings(), whole: true).contains("留白"))
        let day: WholeDay = WholeDay(
            day: 3,
            parts: [
                .am: WholePart(stops: [
                    WholeStop(id: nil, n: "公園", local: "", c: .sight, s: .S, lat: 35.68, lng: 139.76, go: "", tip: "", why: "")
                ])
            ])
        let out: WholePlanOut = WholePlanOut(reply: "", warn: [], days: [day], left: [])
        guard case .ok(let made, _) = buildWholeTrip(out, after, defaultSettings()) else { return XCTFail("沒有排成") }
        XCTAssertEqual(made.slots[try at(made, 3, .am)].items.count, 1)
    }

    func test用講的留白_重排照樣留著_連同一次拿掉站也算() throws {
        var t: Trip = try tokyo()
        var seeds: [Seed] = []
        let ops: [Any] = [
            ["op": "rest", "day": 2, "part": "am", "on": true] as [String: Any], ["op": "remove", "id": "s2"] as [String: Any],
        ]
        _ = applyOps(&t, &seeds, ops)
        XCTAssertEqual(t.slots[try at(t, 2, .am)].restSaid, true)
        XCTAssertEqual(rests(t), "第 2 天上午")
        XCTAssertTrue(tripHabitText(t, defaultSettings(), whole: true).contains("第 2 天上午他要留白"))
        // 整天對調，跟著走
        XCTAssertNil(swapDays(&t, 2, 3))
        XCTAssertEqual(rests(t), "第 3 天上午")
        // 自己又放一站進去、再拿走：不算他要留白了
        XCTAssertNil(moveItem(&t, "s4", 3, .am))
        XCTAssertNil(moveItem(&t, "s4", 4, .am))
        XCTAssertEqual(rests(t), "")
        // 取消留白
        _ = applyOps(&t, &seeds, [["op": "rest", "day": 3, "part": "pm", "on": true] as [String: Any]])
        _ = applyOps(&t, &seeds, [["op": "rest", "day": 3, "part": "pm", "on": false] as [String: Any]])
        XCTAssertEqual(rests(t), "")
    }

    func test沒空取消之後可以補_首爾也是() throws {
        for city in ["tokyo", "seoul"] {
            var d: TripDraft = draft()
            if city == "seoul" {
                d.city = nil
                d.cityInfo = nil
            }
            d.busy = [TripBusy(day: 2, part: .pm)]
            var t: Trip = city == "seoul" ? generate(d, defaultSettings()) : blankTrip(d)
            XCTAssertTrue(t.slots[try at(t, 2, .pm)].rest, city)
            _ = setBusy(&t, nil)
            XCTAssertFalse(t.slots[try at(t, 2, .pm)].restKept, city)
            XCTAssertEqual(rests(t), "", city)
        }
    }

    func test他說過要留白的_標沒空再取消還是留白() throws {
        var t: Trip = try tokyo()
        let si: Int = try at(t, 2, .pm)
        t.slots[si].rest = true
        t.slots[si].restSaid = true
        _ = setBusy(&t, [TripBusy(day: 2, part: .pm)])
        _ = setBusy(&t, nil)
        XCTAssertEqual(rests(t), "第 2 天下午")
    }

    func test舊檔分不出來的_當成他要留白() throws {
        let old: Data = Data("{\"day\":2,\"part\":\"am\",\"rest\":true,\"items\":[]}".utf8)
        let slot: Slot = try JSONDecoder().decode(Slot.self, from: old)
        XCTAssertNil(slot.restSaid)
        XCTAssertTrue(slot.restKept)
        var fresh: Slot = Slot(day: 2, part: .am, off: nil, rest: false, items: [])
        fresh.leftEmpty()
        let back: Slot = try JSONDecoder().decode(Slot.self, from: JSONEncoder().encode(fresh))
        XCTAssertEqual(back.restSaid, false)
        XCTAssertFalse(back.restKept)
    }

    func test手機整趟重排_他說要留白的還是空的() throws {
        var d: TripDraft = draft()
        d.city = nil
        d.cityInfo = nil
        var t: Trip = generate(d, defaultSettings())
        let si: Int = try at(t, 2, .pm)
        t.slots[si].items = []
        t.slots[si].rest = true
        t.slots[si].restSaid = true
        let next: Trip = replanTrip(t, draftOf(t), defaultSettings())
        XCTAssertEqual(next.slots[try at(next, 2, .pm)].items, [])
        XCTAssertEqual(next.slots[try at(next, 2, .pm)].restSaid, true)
        XCTAssertFalse(allItems(next).isEmpty)
    }

    /* ---------- 7. 旅途中，剩下的全是留白 ---------- */

    func test旅途中剩下全是留白_送出去跟收回來同一個算法() throws {
        var t: Trip = try tokyo()
        for part in PARTS {
            guard let si = slotAt(t, 4, part) else { continue }
            t.slots[si].items = []
            t.slots[si].rest = true
            t.slots[si].restSaid = true
        }
        let clock: ChatClock = ChatClock(phase: .trip(day: 4), hour: 9, minute: 0)
        func off(_ c: ChatClock?) throws -> [Bool] {
            let slots: [[String: Any]] = try XCTUnwrap(
                serverPlanInput(t, defaultSettings(), clock: c)["slots"] as? [[String: Any]])
            return slots.filter { (o: [String: Any]) -> Bool in o["day"] as? Int == 4 && o["part"] as? String != "eve" }
                .map { (o: [String: Any]) -> Bool in o["off"] as? Bool == true }
        }
        XCTAssertEqual(try off(clock), [false, false], "剩下的都留白就都不算")
        XCTAssertEqual(try off(nil), [true, true], "出發前別天還能排，照樣留白")
    }

    func test旅途中留白的時段過了_再送一次還是同一包() throws {
        var t: Trip = try tokyo()
        t.id = "k1"
        let si: Int = try at(t, 2, .am)
        t.slots[si].items = []
        t.slots[si].rest = true
        t.slots[si].restSaid = true
        func mark(_ hour: Int, _ minute: Int) throws -> String {
            let clock: ChatClock = ChatClock(phase: .trip(day: 2), hour: hour, minute: minute)
            return serverPlanMark(
                try JSONSerialization.data(withJSONObject: serverPlanInput(t, defaultSettings(), clock: clock)))
        }
        XCTAssertEqual(try mark(8, 0), try mark(16, 0), "上午過了，留白那格送的不能變，不然會多算一次")
    }

    func test先用手機排一版_他說要留白的還是空的() throws {
        var d: TripDraft = draft()
        d.city = nil
        d.cityInfo = nil
        var s: AppState = AppState()
        var t: Trip = blankTrip(d)
        let si: Int = try at(t, 2, .pm)
        t.slots[si].rest = true
        t.slots[si].restSaid = true
        s.trip = t
        XCTAssertNotNil(phonePlan(&s))
        let next: Trip = try XCTUnwrap(s.trip)
        XCTAssertEqual(next.slots[try at(next, 2, .pm)].items, [])
        XCTAssertEqual(next.slots[try at(next, 2, .pm)].restSaid, true)
        XCTAssertFalse(allItems(next).isEmpty)
    }

    func test沒資料的城市_留白又標沒空_重排後取消沒空還是留白() throws {
        var t: Trip = try tokyo()
        let si: Int = try at(t, 2, .pm)
        t.slots[si].rest = true
        t.slots[si].restSaid = true
        _ = setBusy(&t, [TripBusy(day: 2, part: .pm)])
        var next: Trip = replanTrip(t, draftOf(t), defaultSettings())
        _ = setBusy(&next, nil)
        XCTAssertEqual(next.slots[try at(next, 2, .pm)].restSaid, true)
        XCTAssertEqual(rests(next), "第 2 天下午")
    }

    /* ---------- 4. 開一趟後復原，懷孕還在 ---------- */

    func test開一趟復原_懷孕放回來() throws {
        var before: AppState = AppState()
        before.nextTweaks = [.pregnant]
        var d: AppState = before
        var t: Trip = blankTrip(draft())
        t.id = "new"
        takeNextTweaks(&d, &t)
        d.trip = t
        XCTAssertNil(d.nextTweaks)
        applyUndo(&d, undoSnap(before, swap: true))
        XCTAssertNil(d.trip)
        XCTAssertEqual(d.nextTweaks, [.pregnant])
        // 本來就沒有的，復原不會多出來
        var plain: AppState = AppState()
        let none: UndoSnap = undoSnap(plain, swap: true)
        plain.trip = t
        applyUndo(&plain, none)
        XCTAssertNil(plain.nextTweaks)
    }

    /* ---------- 5. 出發地的預設 ---------- */

    func test出發地_手機地區只認港澳星馬_自己選的優先() {
        for cc in ["HK", "MO", "MY", "SG", "hk"] {
            HomeFrom.phone = cc
            XCTAssertEqual(HomeFrom.now, cc.uppercased())
        }
        for cc in ["JP", "US", "CN", "TW", ""] {
            HomeFrom.phone = cc
            XCTAssertTrue(HomeFrom.taiwan, cc)
        }
        HomeFrom.phone = "HK"
        HomeFrom.picked = "TW"
        XCTAssertTrue(HomeFrom.taiwan)
        HomeFrom.phone = "TW"
        HomeFrom.picked = "US"
        XCTAssertEqual(HomeFrom.now, "US")
    }

    /* ---------- 8、9. 人到了、凌晨回哪一間 ---------- */

    func test人到了才收掉入境() throws {
        var t: Trip = blankTrip(draft())
        t.slots[try at(t, 1, .pm)].items = [stop("a")]
        XCTAssertFalse(entryOver(t, .plan(daysToGo: 3)))
        XCTAssertFalse(entryOver(t, nil))
        XCTAssertFalse(entryOver(t, .trip(day: 1)))
        XCTAssertTrue(entryOver(t, .trip(day: 2)))
        XCTAssertTrue(entryOver(t, .done))
        t.slots[try at(t, 1, .pm)].items[0].status = .pulled
        XCTAssertTrue(entryOver(t, .trip(day: 1)))
    }

    func test換住處那天_凌晨四點前回昨晚那間() {
        var t: Trip = blankTrip(draft())
        t.stayName = "舊旅館"
        t.stays = [TripStay(from: 3, name: "新旅館", spot: nil)]
        /// 今日頁和這趟頁的寫法：phaseNow 算第幾天，回那一天晚上住的
        func home(_ today: String, _ hour: Int) -> String? {
            guard case .trip(let day) = phaseNow(t.start, t.days, today, nil, hour: hour) else { return nil }
            return homePlace(t, day, .end)?.name
        }
        // 4/20 出發，4/22 是第 3 天，那晚換到新旅館
        XCTAssertEqual(home("2027-04-22", 3), "舊旅館")
        XCTAssertEqual(home("2027-04-22", LAST_NIGHT_UNTIL), "新旅館")
        XCTAssertEqual(home("2027-04-22", 20), "新旅館")
        XCTAssertEqual(home("2027-04-21", 1), "舊旅館")
    }

    /* ---------- 1-6. 只有晚上開 ---------- */

    func test給AI的休館_寫哪個時段每天都不開() {
        let t: Trip = blankTrip(draft())
        let open: ClosedCheck = { (_: String, _: String) -> String? in nil }
        let night: PartCheck = { (_: String, _: String, p: Part) -> String? in p == .eve ? nil : "晚上才開" }
        let never: PartCheck = { (_: String, _: String, _: Part) -> String? in nil }
        XCTAssertEqual(closedTag(t, "沒有這個代號", closed: open, parts: night), ",上午、下午不開")
        XCTAssertEqual(closedTag(t, "沒有這個代號", closed: open, parts: never), "")
    }
}
