// 請 AI 給候選四種共用的規則（AskIdeas.swift），和 AI 換站時不動的站（ReplanDay.swift 的 dayHeldAI）
import XCTest

@testable import RadishCore

private func seoulTrip() -> Trip {
    // 2027-05-04 週二出發，第 2 天是週三
    var t: Trip = generate(
        TripDraft(city: "seoul", base: .C, start: "2027-05-04", days: 5, arrive: .am, leave: .pm, people: 2),
        defaultSettings())
    t.id = "seoul-1"
    for i in t.slots.indices { t.slots[i].items = [] }
    return t
}

private func tokyoTrip() throws -> Trip {
    let city: CityInfo = try XCTUnwrap(newCity("東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671))
    var draft: TripDraft = TripDraft(start: "2027-04-13", days: 3, arrive: .am, leave: .eve, people: 2)
    draft.setCity(city)
    var t: Trip = generate(draft, defaultSettings())
    t.id = "own-1"
    return t
}

private func spot(_ n: String, _ kr: String, _ lat: Double, _ lng: Double, _ c: String = "sight") -> [String: Any] {
    return ["n": n, "kr": kr, "c": c, "s": "S", "tip": "去之前查一下", "lat": lat, "lng": lng]
}

private func add(_ key: String, _ v: Any) -> [String: Any] {
    return ["op": "add", "day": 1, "part": "am", key: v]
}

final class AskIdeasTests: XCTestCase {
    private let open: ClosedCheck = { (_: String, _: String) -> String? in nil }
    private let openPart: PartCheck = { (_: String, _: String, _: Part) -> String? in nil }

    private func seoulRule(_ op: String = "add") throws -> AskIdeaRule {
        let palace: Place = try XCTUnwrap(PLACES.first { (p: Place) -> Bool in p.id == "p0" })
        return AskIdeaRule(op: op, from: GeoPt(palace), km: 30)
    }

    /* ---------- 挑候選 ---------- */

    func test代號和同名的都換成資料包那一筆() throws {
        let t: Trip = seoulTrip()
        let p2: Place = try XCTUnwrap(placeOf("p2", t))
        let p10: Place = try XCTUnwrap(placeOf("p10", t))
        let ops: [Any] = [
            add("id", "p2"), add("id", "沒有這個代號"),
            // 名字一樣，AI 自己寫的位置和須知不用
            add("place", spot(p10.n, "", 37.1, 127.1)),
            // 前面給過代號的，再用名字給一次算重複
            add("place", spot(p2.n, p2.kr, p2.lat, p2.lng)),
            add("place", spot("測試用的小店", "테스트 가게", 37.57, 126.98)),
        ]
        let got: [SwapIdea] = askIdeas(ops, t, try seoulRule(), closed: open, parts: openPart)
        XCTAssertEqual(got.map { (i: SwapIdea) -> String? in i.packId }, ["p2", "p10", nil])
        XCTAssertEqual(got[1].place.lat, p10.lat)
        XCTAssertNotEqual(got[1].place.tip, "去之前查一下")
        XCTAssertNotNil(askPackLine(got[0], t))
        XCTAssertNil(askPackLine(got[2], t))
        XCTAssertEqual(askIdeaTag(got[2]), ASK_IDEA_TAG)
        XCTAssertNotEqual(askIdeaTag(got[0]), ASK_IDEA_TAG)
    }

    func test行程裡有的_以後不排的_給過的不列() throws {
        var t: Trip = seoulTrip()
        let si: Int = try XCTUnwrap(slotAt(t, 2, .am))
        t.slots[si].items = [planToStop(try XCTUnwrap(placeOf("p2", t)), "測試")]
        let p10: Place = try XCTUnwrap(placeOf("p10", t))
        let p6: Place = try XCTUnwrap(placeOf("p6", t))
        var rule: AskIdeaRule = try seoulRule()
        rule.seen = [p6.n]
        var st: Settings = defaultSettings()
        st.learned.append(Learned(id: "no", kind: .place, key: "p10", n: p10.n, source: "測試"))
        let ops: [Any] = [add("id", "p2"), add("id", "p6"), add("id", "p10")]
        XCTAssertEqual(askIdeas(ops, t, rule, closed: open, parts: openPart).map { $0.packId }, ["p10"])
        rule.settings = st
        XCTAssertTrue(askIdeas(ops, t, rule, closed: open, parts: openPart).isEmpty)
    }

    func test那天不開_那個時段不開的不列_不知道哪天就不查() throws {
        let t: Trip = seoulTrip()
        let shut: ClosedCheck = { (id: String, iso: String) -> String? in
            return id == "p2" && iso == "2027-05-05" ? "休館" : nil
        }
        let late: PartCheck = { (id: String, _: String, part: Part) -> String? in
            return id == "p6" && part == .am ? "還沒開" : nil
        }
        let ops: [Any] = [add("id", "p2"), add("id", "p6"), add("id", "p10")]
        var rule: AskIdeaRule = try seoulRule()
        func ids() -> [String?] {
            return askIdeas(ops, t, rule, closed: shut, parts: late).map { (i: SwapIdea) -> String? in i.packId }
        }
        XCTAssertEqual(ids(), ["p2", "p6", "p10"])
        rule.day = 2
        XCTAssertEqual(ids(), ["p6", "p10"])
        rule.part = .am
        XCTAssertEqual(ids(), ["p10"])
        rule.day = 3
        XCTAssertEqual(ids(), ["p2", "p10"])
    }

    /// 真的資料：景福宮週二休。第 1 天是週二
    func test真的休館日() throws {
        let t: Trip = seoulTrip()
        var rule: AskIdeaRule = try seoulRule()
        rule.day = 1
        XCTAssertTrue(askIdeas([add("id", "p0")], t, rule).isEmpty)
        rule.day = 2
        XCTAssertEqual(askIdeas([add("id", "p0")], t, rule).count, 1)
    }

    func test別的城市不收代號_不收首爾的地點() throws {
        let t: Trip = try tokyoTrip()
        let palace: Place = try XCTUnwrap(PLACES.first { (p: Place) -> Bool in p.id == "p0" })
        let rule: AskIdeaRule = AskIdeaRule(op: "add", from: GeoPt(lat: 35.7148, lng: 139.7967), km: 5)
        let ops: [Any] = [
            add("id", "p2"), add("place", spot(palace.n, palace.kr, 35.71, 139.79)),
            add("place", spot("今戶神社", "今戸神社", 35.72, 139.80)),
        ]
        let got: [SwapIdea] = askIdeas(ops, t, rule)
        XCTAssertEqual(got.map { (i: SwapIdea) -> String in i.place.n }, ["今戶神社"])
        XCTAssertNil(got.first?.packId)
    }

    func test只收要的那種op_最多幾個_另外的條件會遞補() throws {
        let t: Trip = try tokyoTrip()
        var rule: AskIdeaRule = AskIdeaRule(op: "replace", stopId: "s1", from: GeoPt(lat: 35.7148, lng: 139.7967), km: 5)
        rule.max = 1
        rule.keep = { (i: SwapIdea) -> Bool in i.place.c != Cat.nature.rawValue }
        let ops: [Any] = [
            add("place", spot("甲館", "甲館", 35.71, 139.79)),
            ["op": "replace", "id": "s2", "with": spot("乙館", "乙館", 35.71, 139.79)] as [String: Any],
            ["op": "replace", "id": "s1", "with": spot("丙園", "丙園", 35.71, 139.79, "nature")] as [String: Any],
            ["op": "replace", "id": "s1", "with": spot("丁館", "丁館", 35.71, 139.79)] as [String: Any],
            ["op": "replace", "id": "s1", "with": spot("戊館", "戊館", 35.71, 139.79)] as [String: Any],
        ]
        XCTAssertEqual(askIdeas(ops, t, rule).map { (i: SwapIdea) -> String in i.place.n }, ["丁館"])
    }

    func test起點沒有座標_不擋遠的_不寫多遠() throws {
        let t: Trip = try tokyoTrip()
        let rule: AskIdeaRule = AskIdeaRule(op: "add", from: GeoPt(lat: nil, lng: nil), km: 5)
        let got: [SwapIdea] = askIdeas([add("place", spot("橫濱紅磚倉庫", "横浜赤レンガ倉庫", 35.4526, 139.6430))], t, rule)
        XCTAssertEqual(got.count, 1)
        XCTAssertNil(got.first?.away)
    }

    /* ---------- 挑了之後 ---------- */

    func test寫回哪一種op() throws {
        let t: Trip = seoulTrip()
        let ops: [Any] = [add("id", "p2"), add("place", spot("測試用的小店", "테스트 가게", 37.57, 126.98))]
        let got: [SwapIdea] = askIdeas(ops, t, try seoulRule(), closed: open, parts: openPart)
        XCTAssertEqual(got.count, 2)
        XCTAssertEqual(askReplaceOp(got[0], "p0")["with"] as? String, "p2")
        XCTAssertEqual((askReplaceOp(got[1], "p0")["with"] as? [String: Any])?["n"] as? String, "測試用的小店")
        XCTAssertEqual(askAddOp(got[0], 2, .pm)["id"] as? String, "p2")
        // 加得進去，而且加完認得出已經有了
        var next: Trip = t
        var seeds: [Seed] = []
        XCTAssertFalse(askHas(next, got[0]))
        let done: (changes: [String], notes: [String]) = applyOps(
            &next, &seeds, [askAddOp(got[0], 2, .pm), askAddOp(got[1], 2, .pm)], nil, true)
        XCTAssertEqual(done.changes.count, 2, "\(done.notes)")
        XCTAssertTrue(askHas(next, got[0]))
        XCTAssertTrue(askHas(next, got[1]))
    }

    /* ---------- 訊息 ---------- */

    func test給過的名字_放不下先丟最舊的() {
        XCTAssertEqual(askSeenText(["甲", "乙"], room: 100), "這幾個給過了，不要再給：甲、乙。")
        XCTAssertEqual(askSeenText(["甲", "乙"], room: "這幾個給過了，不要再給：乙。".utf16.count), "這幾個給過了，不要再給：乙。")
        XCTAssertEqual(askSeenText(["甲"], room: 3), "")
        XCTAssertEqual(askSeenText([], room: 100), "")
        XCTAssertEqual(askName(String(repeating: "長", count: 90)).utf16.count, 40)
        XCTAssertEqual(askName(" 一行\n兩行 ").contains("\n"), false)
    }

    /* ---------- 行程有沒有變 ---------- */

    func test句數自己變不算改過_其他都算() {
        var d: AppState = AppState()
        let before: Trip = seoulTrip()
        d.trip = before
        let am: TripNow = TripNow(day: 2, part: .am, clock: "09:00")
        XCTAssertTrue(askStill(d, before, [:], nil, nil))
        countAI(&d, "seoul-1")
        XCTAssertNotEqual(d.trip, before)
        XCTAssertTrue(askStill(d, before, [:], nil, nil))
        XCTAssertTrue(askStill(d, before, [:], am, TripNow(day: 2, part: .am, clock: "09:05")))
        XCTAssertFalse(askStill(d, before, [:], am, TripNow(day: 2, part: .pm, clock: "12:00")))
        XCTAssertFalse(askStill(d, before, ["book-p6": true], nil, nil))
        d.trip?.people = 3
        XCTAssertFalse(askStill(d, before, [:], nil, nil))
        d.trip = nil
        XCTAssertFalse(askStill(d, before, [:], nil, nil))
    }

    /* ---------- 不動的站 ---------- */

    func testAI換站時_每個城市自己加的自己挑的都留() throws {
        var t: Trip = try tokyoTrip()
        var seeds: [Seed] = []
        _ = addPlaced(&t, &seeds, "自己加的", kr: "", lat: 35.7148, lng: 139.7967, c: .sight, 2, part: .am)
        let si: Int = try XCTUnwrap(slotAt(t, 2, .pm))
        func aiStop(_ id: String, _ n: String) -> Stop {
            return Stop(
                id: id, n: n, kr: "", a: nil, s: .S, c: .sight, lat: nil, lng: nil, tip: nil, status: .kept, swaps: 0,
                why: "AI 提的", ai: true)
        }
        var swapped: Stop = aiStop("ai-swap", "換過的")
        swapped.swaps = 1
        var back: Stop = aiStop("ai-back", "排回來的")
        back.back = true
        var locked: Stop = aiStop("ai-lock", "鎖住的")
        locked.lock = true
        t.slots[si].items = [
            aiStop("ai-free", "AI 排的"), swapped, back, locked, aiStop("ai-time", "晴空塔 10:00"),
            aiStop("ai-book", "訂好的"),
        ]
        let mine: String = try XCTUnwrap(allItems(t).first { (x: Found) -> Bool in x.it.n == "自己加的" }).it.id
        let checks: [String: Bool] = [bookKey("ai-book"): true]
        XCTAssertEqual(
            dayHeldAI(t, 2, checks), [mine, "ai-swap", "ai-back", "ai-lock", "ai-time", "ai-book"])
        XCTAssertFalse(dayHeldAI(t, 2, checks).contains("ai-free"))
        // 手機規則照舊：別的城市自己加的可以換順序
        XCTAssertEqual(dayHeld(t, 2, checks), ["ai-lock", "ai-time", "ai-book"])
        XCTAssertTrue(dayHeldAI(t, 1, checks).isEmpty)
    }

    func test首爾留的跟手機規則一樣() throws {
        var t: Trip = seoulTrip()
        let si: Int = try XCTUnwrap(slotAt(t, 2, .am))
        var picked: Stop = planToStop(try XCTUnwrap(placeOf("p2", t)), "測試")
        picked.swaps = 1
        t.slots[si].items = [planToStop(try XCTUnwrap(placeOf("p0", t)), "測試"), picked]
        XCTAssertEqual(dayHeldAI(t, 2, [:]), ["p2"])
        XCTAssertEqual(dayHeldAI(t, 2, [:]), dayHeld(t, 2, [:]))
    }

    /* ---------- 畫面上的字 ---------- */

    func test叫不到的原因() {
        for off in [AskOff.noAI, .notServed, .offline, .quota] {
            XCTAssertFalse(askOffText(off).isEmpty)
        }
        XCTAssertNil(askCostText(nil))
        XCTAssertEqual(askCostText(12), "會用掉一句，AI 有回答才算。這趟還能問 AI 12 句。")
    }
}
