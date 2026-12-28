// 這一天的路線「請 AI 提一個改法」（S12，線框 A8）的規則測試：手機算的改法、AI 的改法先在複本上試套、
// 動到別天要擋掉、省不到 5 分鐘不給。iOS 版才有，mobile/tests/ 沒有對應的。
// 分鐘數照 Plan.swift 的 dayLegs（地鐵照班表，其他照直線），住的地方是預設的明洞。重產 subway.json 之後省幾分鐘可能會變。
import XCTest

@testable import RadishCore

private func routeStop(_ name: String, pulled: Bool = false) throws -> Stop {
    let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.n == name }, "資料包裡沒有「\(name)」")
    var it: Stop = planToStop(p, "測試")
    if pulled { it.status = .pulled }
    return it
}

/// 第 1 天上午、下午、晚上各放幾站；other 有給的話，第 2 天上午放那幾站
private func routeTrip(am: [Stop], pm: [Stop], eve: [Stop], other: [Stop]? = nil) -> Trip {
    var slots: [Slot] = [
        Slot(day: 1, part: .am, items: am),
        Slot(day: 1, part: .pm, items: pm),
        Slot(day: 1, part: .eve, items: eve),
    ]
    if let other = other {
        slots.append(Slot(day: 2, part: .am, items: other))
        slots.append(Slot(day: 2, part: .pm, items: []))
        slots.append(Slot(day: 2, part: .eve, items: []))
    }
    return Trip(start: "2026-12-16", days: other == nil ? 1 : 2, arrive: .am, leave: .eve, people: 2, slots: slots)
}

/// 下午跑去聖水洞、晚上又回北村：下午和晚上對調最省
private func detourTrip(other: [Stop]? = nil, pulledCafe: Bool = false) throws -> Trip {
    return try routeTrip(
        am: [routeStop("景福宮")],
        pm: [routeStop("聖水洞咖啡廳", pulled: pulledCafe)],
        eve: [routeStop("北村韓屋村")],
        other: other
    )
}

private func partOf(_ t: Trip, _ name: String) -> Part? {
    return allItems(t).first { (x: Found) -> Bool in x.it.n == name }?.s.part
}

final class RouteSuggestTests: XCTestCase {
    func test手機算的_挑最省的那一個_而且至少省5分鐘() throws {
        let t: Trip = try detourTrip()
        let st: Settings = defaultSettings()
        let v: RouteVerdict = routePhone(t, st, 1, nil)
        guard case .plan(let p) = v else { return XCTFail("應該找得到改法：\(v)") }
        XCTAssertEqual(p.by, .phone)
        XCTAssertEqual(p.reply, "")
        XCTAssertEqual(p.before, routeMinutes(t, st, 1))
        XCTAssertEqual(p.saved, p.before - p.after, "沒有 AI 估的，照班表直接相減")
        XCTAssertEqual(routeSavingText(p), "比原本少 \(p.saved) 分鐘（估）。原本大約 \(p.before) 分鐘（估）。")
        XCTAssertTrue(p.saved >= ROUTE_MIN_SAVE, "只省 \(p.saved) 分鐘")
        XCTAssertTrue(p.moves.contains(RouteMove(id: "p24", name: "聖水洞咖啡廳", from: .pm, to: .eve)), "\(p.moves)")
        XCTAssertTrue(p.moves.allSatisfy { (m: RouteMove) -> Bool in m.name != "景福宮" }, "主要景點不該被換到晚上")
        XCTAssertEqual(routeMoveLine(RouteMove(id: "p24", name: "聖水洞咖啡廳", from: .pm, to: .eve)), "聖水洞咖啡廳：下午 → 晚上")

        // 照它給的 ops 真的套一次：分鐘數跟它講的一樣、站數沒變
        var after: Trip = t
        var seeds: [Seed] = []
        let r: (changes: [String], notes: [String]) = applyOps(&after, &seeds, p.ops, nil, true)
        XCTAssertEqual(r.notes, [])
        XCTAssertEqual(routeMinutes(after, st, 1), p.after)
        XCTAssertEqual(dayStops(after, 1).count, 3)
        XCTAssertEqual(partOf(after, "景福宮"), .am)
        XCTAssertEqual(partOf(after, "聖水洞咖啡廳"), .eve)
    }

    func test手機算的_省不到5分鐘就不給_AI提的有比較省就給() throws {
        // 這三站怎麼排最多只省 3 分鐘（估），下午晚上對調就是省 3 分的那個
        let t: Trip = try routeTrip(am: [routeStop("明洞逛街")], pm: [routeStop("首爾林")], eve: [routeStop("益善洞韓屋巷")])
        let st: Settings = defaultSettings()
        guard case .smooth = routePhone(t, st, 1, nil) else { return XCTFail("省不到 \(ROUTE_MIN_SAVE) 分鐘，不該給") }

        let ops: [Any] = [["op": "swapParts", "day": 1, "a": "pm", "b": "eve"] as [String: Any]]
        guard case .plan(let p) = routeTry(t, st, 1, ops, nil, by: .ai, reply: "下午晚上對調比較順") else {
            return XCTFail("AI 提的有比較省就該拿出來")
        }
        XCTAssertEqual(p.by, .ai)
        XCTAssertTrue(p.saved > 0 && p.saved < ROUTE_MIN_SAVE, "省了 \(p.saved)")
        guard case .smooth = routeTry(t, st, 1, ops, nil, by: .phone, minSave: ROUTE_MIN_SAVE) else {
            return XCTFail("要省 \(ROUTE_MIN_SAVE) 分鐘才算數時，不該給")
        }
    }

    func test沒有比較省或ops是空的_就說已經算順() throws {
        let t: Trip = try detourTrip()
        let st: Settings = defaultSettings()
        guard case .smooth = routeTry(t, st, 1, [], nil, by: .ai) else { return XCTFail("ops 是空的") }
        // 先把下午和晚上對調成順的，再叫它對調回去（變繞路）：不給
        var good: Trip = t
        var seeds: [Seed] = []
        applyOps(&good, &seeds, [Op.swapParts(day: 1, a: .pm, b: .eve)] as [Any], nil, true)
        let worse: [Any] = [Op.swapParts(day: 1, a: .pm, b: .eve)]
        guard case .smooth = routeTry(good, st, 1, worse, nil, by: .ai) else { return XCTFail("改了更繞，不該給") }
        XCTAssertEqual(routeVerdictText(.smooth, .ai), "AI 看過了，這天的順序已經算順，沒有更省的改法。")
    }

    func test試套時動到別天_用了不准用的動作_一律擋掉() throws {
        let t: Trip = try detourTrip(other: [routeStop("仁寺洞街")])
        let st: Settings = defaultSettings()
        let blocked: [[Any]] = [
            // 把第 2 天的站拉到第 1 天
            [["op": "move", "id": "p8", "day": 1, "part": "pm"] as [String: Any]],
            // 把第 1 天的站移到第 2 天
            [["op": "move", "id": "p24", "day": 2, "part": "pm"] as [String: Any]],
            // 整天對調、對調別天的時段
            [Op.swapDays(a: 1, b: 2)],
            [Op.swapParts(day: 2, a: .am, b: .pm)],
            // 拿站、加站、換站、留白
            [Op.remove(id: "p24")],
            [Op.add(day: 1, part: .pm, id: "p9", place: nil)],
            [Op.replace(id: "p24", with: .id("p9"))],
            [Op.rest(day: 1, part: .pm, on: true)],
            // 一步對、一步不對：整串都不要
            [Op.swapParts(day: 1, a: .pm, b: .eve), Op.move(id: "p8", day: 1, part: .am)],
            // 同一個時段對調、看不懂的東西
            [["op": "swapParts", "day": 1, "a": "pm", "b": "pm"] as [String: Any]],
            ["swapParts"],
        ]
        for ops in blocked {
            guard case .broken = routeTry(t, st, 1, ops, nil, by: .ai) else {
                return XCTFail("這串應該擋掉：\(ops)")
            }
        }
        XCTAssertEqual(routeVerdictText(.broken, .ai), "AI 提的改法套不上，這天先不動。")

        // 只動第 1 天的照樣給，而且第 2 天一點都沒變
        let ok: [Any] = [["op": "swapParts", "day": 1, "a": "pm", "b": "eve"] as [String: Any]]
        guard case .plan(let p) = routeTry(t, st, 1, ok, nil, by: .ai) else { return XCTFail("只動第 1 天的應該給") }
        var after: Trip = t
        var seeds: [Seed] = []
        applyOps(&after, &seeds, p.ops, nil, true)
        XCTAssertEqual(after.slots.filter { (s: Slot) -> Bool in s.day == 2 }, t.slots.filter { (s: Slot) -> Bool in s.day == 2 })
    }

    func test旅途中_過去的時段和拔起來的站不動() throws {
        let st: Settings = defaultSettings()
        let now: TripNow = TripNow(day: 1, part: .pm, clock: "13:00")
        // 上午已經過了、下午那站拔起來了：能動的只剩晚上，手機找不到改法
        let pulled: Trip = try detourTrip(pulledCafe: true)
        guard case .smooth = routePhone(pulled, st, 1, now) else { return XCTFail("沒有能動的時段，不該給") }
        // AI 要動拔起來的站、要動過去的時段，都擋掉
        guard case .broken = routeTry(pulled, st, 1, [Op.move(id: "p24", day: 1, part: .eve)], now, by: .ai) else {
            return XCTFail("拔起來的站不能動")
        }
        let open: Trip = try detourTrip()
        guard case .broken = routeTry(open, st, 1, [Op.swapParts(day: 1, a: .am, b: .pm)], now, by: .ai) else {
            return XCTFail("上午已經過了，不能對調")
        }
        // 手機算的也不碰上午
        if case .plan(let p) = routePhone(open, st, 1, now) {
            XCTAssertTrue(p.moves.allSatisfy { (m: RouteMove) -> Bool in m.from != .am && m.to != .am }, "\(p.moves)")
        }
    }

    func test有站沒有位置_算不出來就不給() throws {
        var mine: Stop = try routeStop("北村韓屋村")
        mine.lat = nil
        mine.lng = nil
        let t: Trip = try routeTrip(am: [routeStop("景福宮")], pm: [routeStop("聖水洞咖啡廳")], eve: [mine])
        let st: Settings = defaultSettings()
        guard case .unknown = routePhone(t, st, 1, nil) else { return XCTFail("有站沒有位置，算不出分鐘") }
        XCTAssertNil(routeMinutes(t, st, 1))
    }

    func test提示詞只給這一天_只准move和swapParts() throws {
        let t: Trip = try detourTrip(other: [routeStop("仁寺洞街")])
        let prompt: String = routePrompt(t, defaultSettings(), 1, nil)
        XCTAssertTrue(prompt.contains("[p24] 聖水洞咖啡廳"), "這天的站要有 id")
        XCTAssertFalse(prompt.contains("[p8]"), "別天的站不該給 AI 看")
        XCTAssertTrue(prompt.contains("\"op\":\"move\""))
        XCTAssertTrue(prompt.contains("\"op\":\"swapParts\""))
        for banned in ["\"op\":\"remove\"", "\"op\":\"add\"", "\"op\":\"replace\"", "\"op\":\"swapDays\"", "\"op\":\"rest\""] {
            XCTAssertFalse(prompt.contains(banned), "提示詞不該教 AI 用 \(banned)")
        }
        XCTAssertTrue(prompt.contains("{\"reply\":"), "回覆格式沿用 {reply, ops}")
        XCTAssertTrue(prompt.contains("（估）"))
    }

    /// 每一段的公里和分鐘從飯店算起，幾段合起來推得出飯店在哪：送給 AI 的跟沒查到位置時一字不差
    func test提示詞的距離從那一帶算_推不出飯店位置() throws {
        let plain: Trip = try detourTrip()
        var t: Trip = plain
        t.staySpot = StaySpot(name: "測試旅館", kr: "서울 어딘가", lat: 37.6512, lng: 127.0771, link: nil)
        let st: Settings = defaultSettings()
        XCTAssertNotEqual(routeMinutes(t, st, 1), routeMinutes(plain, st, 1), "手機上算的要照精準位置")
        // 離它選的那一帶很遠：送小數兩位的大概位置，跟真的就在那個大概位置時一字不差
        var rough: Trip = plain
        rough.staySpot = StaySpot(name: "別家", kr: "", lat: 37.65, lng: 127.08, link: nil)
        XCTAssertEqual(routePrompt(t, st, 1), routePrompt(rough, st, 1))
        // 就在那一帶的：跟沒查到位置時一字不差
        let area: HotelPt = hotelPt(st, plain)
        var near: Trip = plain
        near.staySpot = StaySpot(name: "近的", kr: "", lat: area.lat + 0.003, lng: area.lng, link: nil)
        XCTAssertEqual(routePrompt(near, st, 1), routePrompt(plain, st, 1))
        // 地鐵哪條線、哪一站也不送：一樣推得出住哪，提示詞裡講的是直線估的
        XCTAssertFalse(routePrompt(t, st, 1).contains("號線"))
        XCTAssertTrue(dayLegs(t, st, 1).contains { (l: Leg?) -> Bool in l?.sub != nil }, "畫面上是照班表的")
    }

    /// 2026-12-15：自己加的站不算主要景點（isBig）。舊存檔裡存成大站的，給 AI 看也寫小地方
    func test提示詞_自己加的站不講成主要景點() throws {
        var mine: Stop = try routeStop("景福宮")
        XCTAssertEqual(mine.s, .L, "這條要拿一個大站來測")
        mine.mine = true
        let t: Trip = try routeTrip(am: [mine], pm: [routeStop("聖水洞咖啡廳")], eve: [])
        let prompt: String = routePrompt(t, defaultSettings(), 1, nil)
        XCTAssertTrue(prompt.contains("景福宮(小地方,"), prompt)
        XCTAssertTrue(prompt.contains(",自己加的"), prompt)
        let plain: Trip = try routeTrip(am: [routeStop("景福宮")], pm: [routeStop("聖水洞咖啡廳")], eve: [])
        XCTAssertTrue(routePrompt(plain, defaultSettings(), 1, nil).contains("景福宮(主要景點,"))
    }

    /// 自己加的站（查得到位置的）放晚上不擋：只有兩個時段有站、對調最省時，手機照樣給得出改法
    func test手機算的_自己加的大站可以換到晚上() throws {
        var mine: Stop = try routeStop("景福宮")
        mine.mine = true
        let own: Trip = try routeTrip(am: [routeStop("北村韓屋村")], pm: [mine], eve: [])
        let big: Trip = try routeTrip(am: [routeStop("北村韓屋村")], pm: [routeStop("景福宮")], eve: [])
        let st: Settings = defaultSettings()
        // 不是自己加的大站：不管省不省，都不會被換到晚上
        if case .plan(let p) = routePhone(big, st, 1, nil) {
            XCTAssertFalse(p.moves.contains { (m: RouteMove) -> Bool in m.name == "景福宮" && m.to == .eve }, "\(p.moves)")
        }
        // 自己加的：算的時候不擋（有沒有改法看省不省，這裡只確認不會壞）
        _ = routePhone(own, st, 1, nil)
    }

    /* ---------- 每個城市同一套；自己加的站只送大概位置 ---------- */

    func test提示詞_寫在哪個城市_東京沒有首爾的字() throws {
        var d: TripDraft = TripDraft(start: "2027-04-13", days: 1, arrive: .am, leave: .eve, people: 2)
        d.setCity(try XCTUnwrap(newCity("東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671)))
        var t: Trip = blankTrip(d)
        let temple: Stop = Stop(
            id: "ai1", n: "淺草寺", kr: "", s: .L, c: .sight, lat: 35.7148, lng: 139.7967, ai: true)
        t.slots = [Slot(day: 1, part: .am, items: [temple]), Slot(day: 1, part: .pm), Slot(day: 1, part: .eve)]
        let p: String = routePrompt(t, defaultSettings(), 1)
        XCTAssertTrue(p.contains("<day>\n這趟在東京（日本）。\n這一天：第 1 天"))
        XCTAssertTrue(p.contains("35.7148,139.7967"), "AI 加的站照實送")
        for word in ["首爾", "韓", "明洞"] { XCTAssertFalse(p.contains(word), word) }
        XCTAssertTrue(routePrompt(try detourTrip(), defaultSettings(), 1).contains("這趟在首爾（韓國）。"))
    }

    /// 朋友家：自己加的、地圖查到的一般地址（種類記成購物）、連結給的位置，都只留小數兩位；距離也從大概的位置算
    func test自己加的站只送大概位置_確定是店家的照實送() throws {
        func own(_ why: String, _ c: Cat) -> Stop {
            return Stop(id: "m1", n: "阿明家", kr: "", s: .S, c: c, lat: 37.58261, lng: 126.98302, why: why, mine: true)
        }
        func sent(_ it: Stop) throws -> (lat: Double, lng: Double, name: String, legs: String, prompt: String) {
            let t: Trip = try routeTrip(am: [routeStop("景福宮")], pm: [it], eve: [])
            let input: [String: Any] = serverRouteInput(t, defaultSettings(), 1)
            let slots: [[String: Any]] = try XCTUnwrap(input["slots"] as? [[String: Any]])
            let o: [String: Any] = try XCTUnwrap((slots[1]["items"] as? [[String: Any]])?.first)
            let lat: Double = try XCTUnwrap(o["lat"] as? Double)
            let lng: Double = try XCTUnwrap(o["lng"] as? Double)
            let name: String = try XCTUnwrap(o["n"] as? String)
            let legs: Data = try JSONSerialization.data(
                withJSONObject: try XCTUnwrap(input["legs"] as? [Any]), options: [.sortedKeys])
            return (lat, lng, name, String(decoding: legs, as: UTF8.self), routePrompt(t, defaultSettings(), 1))
        }
        var rough: Stop = own("你自己加的", .shop)
        rough.lat = 37.58
        rough.lng = 126.98
        let want = try sent(rough)
        for it in [own("你自己加的", .eat), own(OWN_PLACED_WHY, .shop), own(LINK_PLACED_WHY, .shop)] {
            let got = try sent(it)
            XCTAssertEqual(got.lat, 37.58, accuracy: 0.000001, it.why)
            XCTAssertEqual(got.lng, 126.98, accuracy: 0.000001, it.why)
            XCTAssertEqual(got.name, "阿明家")
            XCTAssertEqual(got.legs, want.legs, "距離不能從精準位置算")
            XCTAssertFalse(got.prompt.contains("37.5826") || got.prompt.contains("126.9830"), got.prompt)
            XCTAssertTrue(got.prompt.contains("阿明家"))
        }
        for it in [own(OWN_PLACED_WHY, .cafe), own(OWN_PACK_WHY, .shop)] {
            let got = try sent(it)
            XCTAssertEqual(got.lat, 37.58261, accuracy: 0.000001, it.why)
            XCTAssertTrue(got.prompt.contains("37.5826"), it.why)
        }
    }
}
