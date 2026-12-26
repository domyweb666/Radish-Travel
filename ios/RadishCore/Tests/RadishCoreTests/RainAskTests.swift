// 「下雨，換成室內的」請 AI 換，東京和首爾：列哪幾站、送出去的那句、AI 回的怎麼挑、換上去（RainAsk.swift）
import XCTest

@testable import RadishCore

private func op(_ id: String, _ with: Any) -> [String: Any] {
    return ["op": "replace", "id": id, "with": with]
}

private func place(
    _ n: String, _ kr: String, _ c: String = "art", _ lat: Double = 35.7188, _ lng: Double = 139.7765
) -> [String: Any] {
    return ["n": n, "kr": kr, "c": c, "s": "S", "tip": "去之前查一下", "lat": lat, "lng": lng]
}

private func found(_ op: [String: Any]) -> AskVetOp {
    return AskVetOp(op: op, look: .found)
}

private func names(_ picks: [RainAskPick]) -> [String] {
    return picks.map { (p: RainAskPick) -> String in p.idea.place.n }
}

final class RainAskTests: XCTestCase {
    /// 第 2 天（週三）上午淺草寺、下午上野公園（都是 AI 排的），晚上自己加的居酒屋街
    private func tokyo() throws -> AppState {
        let city: CityInfo = try XCTUnwrap(newCity("東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671))
        var draft: TripDraft = TripDraft(start: "2027-04-13", days: 3, arrive: .am, leave: .eve, people: 2)
        draft.setCity(city)
        var d: AppState = AppState()
        var t: Trip = generate(draft, d.settings)
        t.id = "own-1"
        var seeds: [Seed] = []
        _ = addPlaced(&t, &seeds, "淺草寺", kr: "浅草寺", lat: 35.7148, lng: 139.7967, c: .sight, 2, part: .am)
        _ = addPlaced(&t, &seeds, "上野公園", kr: "上野恩賜公園", lat: 35.7156, lng: 139.7745, c: .nature, 2, part: .pm)
        _ = addPlaced(&t, &seeds, "朋友家", kr: "", lat: 35.70, lng: 139.77, c: .sight, 2, part: .eve)
        for x in allItems(t) where x.it.n != "朋友家" {
            t.slots[x.si].items[x.ii].mine = nil
            t.slots[x.si].items[x.ii].ai = true
            t.slots[x.si].items[x.ii].why = "AI 提的，還沒核對過"
        }
        d.trip = t
        return d
    }

    /// 2027-04-13（二）出發，第 3 天（週四）上午石村湖、下午首爾林、晚上弘大
    private func seoul(_ ids: [(String, Part)] = [("p29", .am), ("p25", .pm), ("p21", .eve)]) throws -> AppState {
        var d: AppState = AppState()
        var t: Trip = generate(
            TripDraft(city: "seoul", base: .C, start: "2027-04-13", days: 5, arrive: .am, leave: .pm, people: 2),
            d.settings)
        t.id = "seoul-1"
        for i in t.slots.indices { t.slots[i].items = [] }
        for (id, part) in ids {
            let si: Int = try XCTUnwrap(slotAt(t, 3, part))
            t.slots[si].items.append(planToStop(try XCTUnwrap(placeOf(id, t)), "測試"))
        }
        d.trip = t
        return d
    }

    private func ids(_ d: AppState, _ day: Int = 2, _ now: TripNow? = nil) -> [String] {
        return rainAskable(d, day, now).map { (x: Found) -> String in x.it.id }
    }

    private func change(_ d: inout AppState, _ id: String, _ edit: (inout Stop) -> Void) throws {
        var t: Trip = try XCTUnwrap(d.trip)
        let x: Found = try XCTUnwrap(findItem(t, id))
        edit(&t.slots[x.si].items[x.ii])
        d.trip = t
    }

    func test列哪幾站_不動的不列() throws {
        let d: AppState = try tokyo()
        let all: [String] = ids(d)
        XCTAssertEqual(all.count, 2, "自己加的不列")
        XCTAssertEqual(ids(d, 2, TripNow(day: 2, part: .pm, clock: "14:00")), [all[1]], "過了的時段不列")
        XCTAssertEqual(ids(d, 1), [])
        var booked: AppState = d
        booked.checks[bookKey(all[0])] = true
        XCTAssertEqual(ids(booked), [all[1]])
        let sent: Trip = try XCTUnwrap(rainAskTrip(booked, 2))
        XCTAssertEqual(findItem(sent, all[0])?.it.lock, true, "訂好的要標鎖住，AI 才知道")
        XCTAssertNil(findItem(sent, all[1])?.it.lock)
        var eat: AppState = d
        try change(&eat, all[0]) { (it: inout Stop) -> Void in it.c = .eat }
        XCTAssertEqual(ids(eat), [all[1]], "吃的不換")
        for id in all { booked.checks[bookKey(id)] = true }
        XCTAssertEqual(ids(booked), [])
        XCTAssertTrue(rainAskStuck(booked, 2).contains("換不動"))
        XCTAssertEqual(rainAskStuck(d, 1), RAIN_NO_OUTDOOR)
    }

    func test首爾知道在室內的不列() throws {
        XCTAssertEqual(ids(try seoul(), 3), ["p29", "p25", "p21"])
        XCTAssertEqual(ids(try seoul([("p1", .am), ("p31", .pm)]), 3), [])
    }

    func test送出去的那句() throws {
        let d: AppState = try tokyo()
        let t: Trip = try XCTUnwrap(d.trip)
        let codes: AskCodes = AskCodes(try XCTUnwrap(rainAskTrip(d, 2)))
        let msg: String = rainAskText(t, 2, ids(d), codes)
        XCTAssertTrue(msg.hasPrefix("第 2 天會下雨，我想把戶外的站換成室內的。只看這幾站：[s1]、[s2]，別的站不要動。\n"), msg)
        XCTAssertTrue(msg.contains("那天是週三，週三固定休館的不要排。"))
        XCTAssertFalse(msg.contains("<candidates>"))
        XCTAssertFalse(msg.contains("淺草寺"), "只寫代號")
        XCTAssertFalse(msg.contains("給過了"))
        let s: AppState = try seoul()
        let st: Trip = try XCTUnwrap(s.trip)
        let pack: String = rainAskText(st, 3, ids(s, 3), AskCodes(st))
        XCTAssertTrue(pack.contains("[p29]、[p25]、[p21]"))
        XCTAssertTrue(pack.contains("<candidates> 裡有的寫 id"))
        var blank: Trip = t
        blank.start = ""
        XCTAssertFalse(rainAskText(blank, 2, ids(d), codes).contains("那天是"))
    }

    func test訊息再長也在上限內() throws {
        let s: AppState = try seoul()
        let t: Trip = try XCTUnwrap(s.trip)
        let many: [String] = (0..<RAIN_ASK_MAX).map { (i: Int) -> String in "aimjk3x7qm\(i)" }
        let seen: [String] = (0..<40).map { (i: Int) -> String in String(repeating: "長", count: 38) + "\(i)" }
        let msg: String = rainAskText(t, 14, many, AskCodes(t), seen: seen)
        XCTAssertLessThanOrEqual(msg.utf16.count, ASK_MSG_MAX)
        XCTAssertTrue(msg.contains("不要再給："))
        XCTAssertTrue(msg.hasSuffix("tip 和 reply 都不要寫到代號、座標、ops。"))
    }

    func test只收列出去的_一站一個() throws {
        let one: [String: Any] = op("a", place("東京國立博物館", "東京国立博物館"))
        let ops: [Any] = [
            ["op": "remove", "id": "a"], NSNull(), op("z", "p1"), one, op("a", "p2"), op("b", "p3"),
        ]
        let got: [Any] = rainAskOps(ops, ["a", "b"])
        XCTAssertEqual(got.count, 2)
        XCTAssertNotNil((got[0] as? [String: Any])?["with"] as? [String: Any])
        XCTAssertEqual((got[1] as? [String: Any])?["with"] as? String, "p3")
    }

    func test東京_公園和太遠和重複和查不到的不收() throws {
        let d: AppState = try tokyo()
        let all: [String] = ids(d)
        func pick(_ v: AskVetOp) -> [String] {
            return names(rainAskPicks([v], d, 2, all))
        }
        XCTAssertEqual(pick(found(op(all[0], place("東京國立博物館", "東京国立博物館")))), ["東京國立博物館"])
        XCTAssertEqual(pick(found(op(all[0], place("隅田公園", "隅田公園", "nature")))), [])
        XCTAssertEqual(pick(found(op(all[0], place("橫濱美術館", "横浜美術館", "art", 35.4572, 139.6308)))), [])
        // 中文名翻錯，當地名稱是行程裡的
        XCTAssertEqual(pick(found(op(all[0], place("翻錯的名字", "上野恩賜公園", "art")))), [])
        XCTAssertEqual(pick(AskVetOp(op: op(all[0], place("沒有這家", "")), look: .missing)), [])
        XCTAssertEqual(names(rainAskPicks([found(op(all[0], place("給過的", "")))], d, 2, all, seen: ["給過的"])), [])
        // 說不準的照列，講不知道多遠
        var bare: [String: Any] = place("某某美術館", "某某美術館")
        bare["lat"] = nil
        bare["lng"] = nil
        let unsure: [RainAskPick] = rainAskPicks([AskVetOp(op: op(all[0], bare), look: .unsure)], d, 2, all)
        XCTAssertEqual(unsure.count, 1)
        XCTAssertEqual(unsure.first?.found, false)
        XCTAssertTrue(try rainAskLine(XCTUnwrap(unsure.first)).contains("不知道離多遠"))
    }

    func test東京_兩站不會換成同一個_換上去標AI加的() throws {
        var d: AppState = try tokyo()
        let all: [String] = ids(d)
        let same: [String: Any] = place("東京國立博物館", "東京国立博物館")
        XCTAssertEqual(rainAskPicks([found(op(all[0], same)), found(op(all[1], same))], d, 2, all).count, 1)
        let other: [String: Any] = place("墨田水族館", "すみだ水族館", "fun", 35.7101, 139.8107)
        let picks: [RainAskPick] = rainAskPicks([found(op(all[1], same)), found(op(all[0], other))], d, 2, all)
        XCTAssertEqual(names(picks), ["墨田水族館", "東京國立博物館"], "照這天的順序")
        XCTAssertFalse(picks.contains { (p: RainAskPick) -> Bool in rainSure(p) })
        let before: Trip = try XCTUnwrap(d.trip)
        XCTAssertEqual(applyRainAsk(&d, 2, picks, nil), "第 2 天換了 2 站，AI 說在室內的沒核對過。")
        let day: [Stop] = dayStops(try XCTUnwrap(d.trip), 2).map { (x: Found) -> Stop in x.it }
        XCTAssertEqual(day.map { (it: Stop) -> String in it.n }, ["墨田水族館", "東京國立博物館", "朋友家"])
        XCTAssertEqual(aiTag(day[0]), "AI 加的・位置查得到")
        XCTAssertEqual(day[0].swaps, 1)
        XCTAssertEqual(ids(d), [], "剛換上的是他按過的，不再列")
        XCTAssertEqual(dayStops(before, 1).count, dayStops(try XCTUnwrap(d.trip), 1).count)
        XCTAssertNil(applyRainAsk(&d, 2, picks, nil), "再套一次什麼都不動")
    }

    func test晚上換成博物館_提醒可能沒開_白天和別類不提醒() throws {
        var d: AppState = try tokyo()
        var t: Trip = try XCTUnwrap(d.trip)
        let park: String = try XCTUnwrap(ids(d).last)
        func line(_ c: String) throws -> String {
            let v: AskVetOp = found(op(park, place("東京國立博物館", "東京国立博物館", c)))
            return rainAskLine(try XCTUnwrap(rainAskPicks([v], d, 2, ids(d)).first))
        }
        XCTAssertFalse(try line("art").contains(NEARBY_LATE_TEXT), "下午不提醒")
        XCTAssertNil(moveItem(&t, park, 2, .eve, nil))
        d.trip = t
        XCTAssertTrue(try line("art").hasSuffix("・" + NEARBY_LATE_TEXT))
        XCTAssertFalse(try line("fun").contains(NEARBY_LATE_TEXT))
    }

    func test列出來之後鎖住的那一站不換() throws {
        var d: AppState = try tokyo()
        let all: [String] = ids(d)
        let picks: [RainAskPick] = rainAskPicks(
            [
                found(op(all[0], place("墨田水族館", "すみだ水族館", "fun", 35.7101, 139.8107))),
                found(op(all[1], place("東京國立博物館", "東京国立博物館"))),
            ], d, 2, all)
        XCTAssertEqual(picks.count, 2)
        _ = setStopLock(&d, all[0], true)
        XCTAssertEqual(rainAskLeft(picks, d, 2, nil).count, 1)
        XCTAssertEqual(applyRainAsk(&d, 2, picks, nil), "第 2 天換了 1 站，AI 說在室內的沒核對過。有 1 站沒換成。")
        XCTAssertNotNil(findItem(try XCTUnwrap(d.trip), all[0]))
    }

    /// 首爾林換 DDP（p39，室內名單上的）不掛沒核對；露天商圈、宮殿、比原本大的（樂天世界）不收
    func test首爾_名單上的不用掛沒核對_知道露天的不收() throws {
        var d: AppState = try seoul()
        let all: [String] = ids(d, 3)
        func pick(_ code: String) -> [RainAskPick] {
            return rainAskPicks(
                [AskVetOp(op: op("p25", code), look: .skip)], d, 3, all,
                closed: { (_: String, _: String) -> String? in nil })
        }
        for code in ["p10", "p23", "p0", "p27", "p29"] { XCTAssertEqual(pick(code), [], code) }
        let picks: [RainAskPick] = pick("p39")
        XCTAssertEqual(picks.count, 1)
        XCTAssertTrue(picks.allSatisfy { (p: RainAskPick) -> Bool in rainSure(p) })
        XCTAssertEqual(applyRainAsk(&d, 3, picks, nil), "第 3 天換了 1 站，換上的都在室內。")
        XCTAssertNotNil(findItem(try XCTUnwrap(d.trip), "p39"))
    }

    func test有過敏又換成吃的才提醒() throws {
        var d: AppState = try tokyo()
        let all: [String] = ids(d)
        let eat: [RainAskPick] = rainAskPicks(
            [found(op(all[0], place("有屋頂的市場", "屋根市場", "eat")))], d, 2, all)
        XCTAssertEqual(eat.count, 1)
        XCTAssertNil(rainAskAllergy(eat, d))
        d.settings.allergy = ["花生"]
        XCTAssertTrue(rainAskAllergy(eat, d)?.contains("花生") == true)
        XCTAssertNil(rainAskAllergy([], d))
    }
}
