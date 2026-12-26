// 「換一個」請 AI 找三個，東京和首爾：送出去的那句、AI 回的怎麼挑、換上去（SwapAsk.swift）
import XCTest

@testable import RadishCore

private func tokyoState() throws -> AppState {
    let city: CityInfo = try XCTUnwrap(newCity("東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671))
    var draft: TripDraft = TripDraft(start: "2027-04-13", days: 3, arrive: .am, leave: .eve, people: 2)
    draft.setCity(city)
    var d: AppState = AppState()
    var t: Trip = generate(draft, d.settings)
    t.id = "own-1"
    var seeds: [Seed] = []
    _ = addPlaced(&t, &seeds, "淺草寺（酸漿市）", kr: "浅草寺", lat: 35.7148, lng: 139.7967, c: .sight, 2, part: .am)
    _ = addPlaced(&t, &seeds, "上野公園", kr: "上野恩賜公園", lat: 35.7156, lng: 139.7745, c: .nature, 2, part: .pm)
    d.trip = t
    return d
}

private func stop(_ d: AppState, _ name: String) throws -> Stop {
    let t: Trip = try XCTUnwrap(d.trip)
    return try XCTUnwrap(allItems(t).first { (x: Found) -> Bool in x.it.n.contains(name) }).it
}

private func place(_ n: String, _ kr: String, _ lat: Double = 35.712, _ lng: Double = 139.79) -> [String: Any] {
    return ["n": n, "kr": kr, "c": "sight", "s": "S", "tip": "去之前查一下", "lat": lat, "lng": lng]
}

private func swap(_ id: String, _ with: Any) -> [String: Any] {
    return ["op": "replace", "id": id, "with": with]
}

final class SwapAskTests: XCTestCase {
    func test三個都能用照順序() throws {
        let d: AppState = try tokyoState()
        let id: String = try stop(d, "淺草寺").id
        let t: Trip = try XCTUnwrap(d.trip)
        let ops: [Any] = [
            swap(id, place("待乳山聖天", "待乳山聖天")), swap(id, place("今戶神社", "今戸神社")), swap(id, place("鷲神社", "鷲神社")),
            swap(id, place("第四個", "第四個")),
        ]
        let got: [SwapIdea] = swapIdeas(ops, t, id, settings: defaultSettings())
        XCTAssertEqual(got.map { (i: SwapIdea) -> String in i.place.n }, ["待乳山聖天", "今戶神社", "鷲神社"])
        XCTAssertEqual(Set(got.map { (i: SwapIdea) -> String in i.id }).count, 3)
        XCTAssertNotNil(got[0].away)
    }

    func test不能用的丟掉_剩幾個列幾個() throws {
        let d: AppState = try tokyoState()
        let id: String = try stop(d, "淺草寺").id
        let other: String = try stop(d, "上野公園").id
        let t: Trip = try XCTUnwrap(d.trip)
        let ops: [Any] = [
            swap(other, place("別站的", "別站的")), ["op": "remove", "id": id], NSNull(), "p12",
            swap(id, "p12"), swap(id, place("", "")),
            swap(id, place("上野公園", "")), swap(id, place("上野恩賜公園（不忍池）", "")),
            // 換成自己不算
            swap(id, place("淺草寺", "")),
            // 橫濱離淺草寺二十幾公里，首爾不在這個城市
            swap(id, place("橫濱紅磚倉庫", "横浜赤レンガ倉庫", 35.4526, 139.6430)),
            swap(id, place("某某塔", "某某塔", 37.55, 126.98)),
            swap(id, place("今戶神社", "今戸神社")), swap(id, place("今戶 神社", "")),
        ]
        XCTAssertEqual(swapIdeas(ops, t, id, settings: defaultSettings()).map { (i: SwapIdea) -> String in i.place.n }, ["今戶神社"])
        XCTAssertTrue(swapIdeas([], t, id, settings: defaultSettings()).isEmpty)
        XCTAssertTrue(swapIdeas(ops, t, id, seen: ["今戶神社"], settings: defaultSettings()).isEmpty, "給過的不要再列")
        XCTAssertTrue(swapIdeas(ops, t, "沒有這一站", settings: defaultSettings()).isEmpty)
    }

    func test欄位少了也讀得懂() throws {
        let d: AppState = try tokyoState()
        let it: Stop = try stop(d, "淺草寺")
        let t: Trip = try XCTUnwrap(d.trip)
        let bare: [String: Any] = ["n": "今戶神社"]
        let text: [String: Any] = ["n": "鷲神社", "lat": "35.7225", "lng": "139.7925", "c": "怪字", "s": "XL"]
        let got: [SwapIdea] = swapIdeas([swap(it.id, bare), swap(it.id, text)], t, it.id, settings: defaultSettings())
        XCTAssertEqual(got.count, 2)
        XCTAssertNil(got[0].away)
        XCTAssertNil(got[0].place.kr)
        XCTAssertEqual(got[1].place.lat, 35.7225)
        XCTAssertEqual(got[1].place.c, it.c.rawValue)
        XCTAssertEqual(got[1].place.s, it.s.rawValue)
    }

    func test送出去的那句() throws {
        let d: AppState = try tokyoState()
        let t: Trip = try XCTUnwrap(d.trip)
        let codes: AskCodes = AskCodes(t)
        var it: Stop = try stop(d, "淺草寺")
        let own: String = swapAskText(t, it, codes)
        XCTAssertTrue(own.contains("id 都是 \(codes.code(it.id))"))
        XCTAssertFalse(own.contains(it.id), "長代號 AI 會抄錯，送短的")
        XCTAssertFalse(own.contains("緯度"), "自己加的站不送位置")
        XCTAssertFalse(own.contains("浅草寺"), "自己加的站，當地名那格可能是地址，不送")
        // 2027-04-13 是週二，第 2 天
        XCTAssertTrue(own.contains("那天是週三"))
        it.mine = nil
        it.ai = true
        let ai: String = swapAskText(t, it, codes, seen: ["今戶神社", "鷲神社"])
        XCTAssertTrue(ai.contains("（浅草寺）"))
        XCTAssertTrue(ai.contains("緯度 35.715、經度 139.797"))
        XCTAssertTrue(ai.contains("不要再給：今戶神社、鷲神社。"))
        let long: [String] = (0..<40).map { (i: Int) -> String in String(repeating: "長", count: 38) + "\(i)" }
        it.n = String(repeating: "很長的站名", count: 40)
        it.kr = String(repeating: "長い名前", count: 40)
        for trip in [t, try XCTUnwrap(try seoulState().trip)] {
            let msg: String = swapAskText(trip, it, codes, seen: long)
            XCTAssertLessThanOrEqual(msg.utf16.count, ASK_MSG_MAX)
            XCTAssertTrue(msg.contains("不要再給："), "站名再長，也要留得下幾個給過的")
            XCTAssertTrue(msg.hasSuffix("都不要寫到代號、座標、ops。"))
        }
    }

    func test鎖住的也能換_送出去的那份不標鎖住() throws {
        var d: AppState = try tokyoState()
        let id: String = try stop(d, "淺草寺").id
        _ = setStopLock(&d, id, true)
        let t: Trip = try XCTUnwrap(d.trip)
        XCTAssertTrue(swapAskable(t, try stop(d, "淺草寺")))
        XCTAssertNil(findItem(swapAskTrip(t, id), id)?.it.lock)
        XCTAssertEqual(findItem(t, id)?.it.lock, true)
        let idea: SwapIdea = try XCTUnwrap(swapIdeas([swap(id, place("今戶神社", "今戸神社"))], t, id, settings: defaultSettings()).first)
        XCTAssertEqual(swapTakeIdea(&d, id, [askReplaceOp(idea, id)]), "「淺草寺（酸漿市）」換成「今戶神社」了。")
        let made: Stop = try stop(d, "今戶神社")
        XCTAssertEqual(made.ai, true)
        XCTAssertEqual(aiTag(made), ASK_IDEA_TAG)
        XCTAssertNil(made.lock)
        XCTAssertEqual(made.swaps, 1, "換過幾次要接著算，重排才認得是他挑的")
        XCTAssertNil(findItem(try XCTUnwrap(d.trip), id))
    }

    func test候選後來排進行程了_認得出來() throws {
        var d: AppState = try tokyoState()
        let id: String = try stop(d, "淺草寺").id
        let other: String = try stop(d, "上野公園").id
        let t: Trip = try XCTUnwrap(d.trip)
        let idea: SwapIdea = try XCTUnwrap(swapIdeas([swap(id, place("今戶神社", "今戸神社"))], t, id, settings: defaultSettings()).first)
        XCTAssertFalse(askHas(t, idea))
        XCTAssertNotNil(swapTakeIdea(&d, other, [askReplaceOp(idea, other)]))
        XCTAssertTrue(askHas(try XCTUnwrap(d.trip), idea))
    }

    func test去過的不給換_首爾的可以_換不成就不動() throws {
        var d: AppState = try tokyoState()
        var it: Stop = try stop(d, "淺草寺")
        let t: Trip = try XCTUnwrap(d.trip)
        let before: AppState = d
        XCTAssertNil(swapTakeIdea(&d, it.id, []))
        XCTAssertEqual(d, before)
        it.status = .pulled
        XCTAssertFalse(swapAskable(t, it))
        let seoul: Trip = generate(
            TripDraft(city: "seoul", base: .C, start: "2027-05-04", days: 4, arrive: .am, leave: .pm, people: 2),
            defaultSettings())
        let first: Stop = try XCTUnwrap(allItems(seoul).first).it
        XCTAssertTrue(swapAskable(seoul, first))
    }

    func test下次再來排回來的_換掉會放回去() throws {
        var d: AppState = try tokyoState()
        var t: Trip = try XCTUnwrap(d.trip)
        let id: String = try stop(d, "淺草寺").id
        let x: Found = try XCTUnwrap(findItem(t, id))
        t.slots[x.si].items[x.ii].back = true
        d.trip = t
        XCTAssertNotNil(swapTakeIdea(&d, id, [swap(id, place("今戶神社", "今戸神社"))]))
        XCTAssertTrue(d.seeds.contains { (s: Seed) -> Bool in s.stop?.id == id })
    }

    func test畫面上的字() {
        XCTAssertNil(askCostText(nil))
        XCTAssertEqual(askCostText(12), "會用掉一句，AI 有回答才算。這趟還能問 AI 12 句。")
        XCTAssertNil(swapAwayText(nil))
        XCTAssertEqual(swapAwayText(0.05), "就在原本那站旁邊（估）")
        XCTAssertEqual(swapAwayText(1.26), "離原本那站約 1.3 公里（估）")
    }

    /* ---------- 首爾 ---------- */

    /// 第 2 天只有上午景福宮（p0）。2027-05-05 是週三，景福宮有開、週二才休
    private func seoulState(_ day: Int = 2) throws -> AppState {
        var d: AppState = AppState()
        var t: Trip = generate(
            TripDraft(city: "seoul", base: .C, start: "2027-05-04", days: 5, arrive: .am, leave: .pm, people: 2),
            d.settings)
        t.id = "seoul-1"
        for i in t.slots.indices { t.slots[i].items = [] }
        let si: Int = try XCTUnwrap(slotAt(t, day, .am))
        t.slots[si].items = [planToStop(try XCTUnwrap(placeOf("p0", t)), "測試")]
        d.trip = t
        return d
    }

    func test首爾的訊息寫代號_送的欄位附候選不送城市() throws {
        let d: AppState = try seoulState()
        let t: Trip = try XCTUnwrap(d.trip)
        let it: Stop = try XCTUnwrap(findItem(t, "p0")).it
        let msg: String = swapAskText(t, it, AskCodes(t))
        XCTAssertTrue(msg.contains("候選清單裡有的 with 寫代號"))
        let one: Bool = SERVER_ONE_PROMPT
        SERVER_ONE_PROMPT = false
        defer { SERVER_ONE_PROMPT = one }
        let seoul: [String: Any] = serverChatInput(msg, t, d.settings, [])
        XCTAssertNil((seoul["trip"] as? [String: Any])?["city"])
        XCTAssertFalse((seoul["candidates"] as? [Any] ?? []).isEmpty)
        XCTAssertEqual(seoul["message"] as? String, msg)
        let tokyo: Trip = try XCTUnwrap(try tokyoState().trip)
        let far: Stop = try XCTUnwrap(allItems(tokyo).first).it
        XCTAssertFalse(swapAskText(tokyo, far, AskCodes(tokyo)).contains("候選清單"), "別的城市沒有候選清單")
        let other: [String: Any] = serverChatInput(msg, tokyo, d.settings, [])
        XCTAssertNotNil((other["trip"] as? [String: Any])?["city"])
        XCTAssertTrue((other["candidates"] as? [Any] ?? []).isEmpty)
    }

    func test首爾挑了代號_整筆資料換上去_次數接著算() throws {
        var d: AppState = try seoulState()
        var t: Trip = try XCTUnwrap(d.trip)
        let x: Found = try XCTUnwrap(findItem(t, "p0"))
        t.slots[x.si].items[x.ii].swaps = 2
        d.trip = t
        let idea: SwapIdea = try XCTUnwrap(swapIdeas([swap("p0", "p2")], t, "p0", settings: defaultSettings()).first)
        XCTAssertEqual(idea.packId, "p2")
        XCTAssertNotNil(swapTakeIdea(&d, "p0", [askReplaceOp(idea, "p0")]))
        let now: Trip = try XCTUnwrap(d.trip)
        let made: Stop = try XCTUnwrap(findItem(now, "p2")).it
        XCTAssertEqual(made.swaps, 3)
        XCTAssertNil(made.ai)
        XCTAssertNil(aiTag(made))
        XCTAssertEqual(made.a, placeOf("p2", now)?.a)
        XCTAssertTrue(dayHeld(now, 2, d.checks).contains("p2"), "他自己挑的，重排不能換掉")
    }

    /* ---------- 遠近 ---------- */

    /// 近郊的水原華城（p49）換回市區：同一天只有它，靠住的地方（明洞）夠近收進來，兩段遠近都寫
    func test近郊的站可以換回市區_遠近照實寫() throws {
        var d: AppState = try seoulState()
        var t: Trip = try XCTUnwrap(d.trip)
        let si: Int = try XCTUnwrap(slotAt(t, 2, .am))
        t.slots[si].items = [planToStop(try XCTUnwrap(placeOf("p49", t)), "測試")]
        d.trip = t
        let ops: [Any] = [
            swap("p49", place("市區的小館", "시내 작은집", 37.5640, 126.9850)),
            // 釜山離哪裡都不近
            swap("p49", place("釜山的塔", "부산 탑", 35.1008, 129.0324)),
        ]
        let got: [SwapIdea] = swapIdeas(ops, t, "p49", settings: d.settings)
        XCTAssertEqual(got.map { (i: SwapIdea) -> String in i.place.n }, ["市區的小館"])
        let away: Double = try XCTUnwrap(got.first?.away)
        XCTAssertGreaterThan(away, 20, "距離照舊從原本那一站算")
        let line: String = swapAwayLine(try XCTUnwrap(got.first), t, "p49", d.settings)
        XCTAssertTrue(line.contains("離原本那站約") && line.contains("住的地方"), line)
    }

    /// 東京沒填住哪：離同一天的上野公園近就收，拿掉上野公園就不收
    func test離同一天其他站近也收() throws {
        let d: AppState = try tokyoState()
        var t: Trip = try XCTUnwrap(d.trip)
        let id: String = try stop(d, "淺草寺").id
        let x: Found = try XCTUnwrap(findItem(t, id))
        // 橫濱
        t.slots[x.si].items[x.ii].lat = 35.4526
        t.slots[x.si].items[x.ii].lng = 139.6430
        let ops: [Any] = [swap(id, place("根津神社", "根津神社", 35.7202, 139.7608))]
        let got: [SwapIdea] = swapIdeas(ops, t, id, settings: d.settings)
        XCTAssertEqual(got.count, 1)
        let line: String = swapAwayLine(try XCTUnwrap(got.first), t, id, d.settings)
        XCTAssertTrue(line.contains("「上野公園」"), line)
        let ueno: Found = try XCTUnwrap(findItem(t, try stop(d, "上野公園").id))
        t.slots[ueno.si].items = []
        XCTAssertTrue(swapIdeas(ops, t, id, settings: d.settings).isEmpty)
    }

    func test中文名翻錯_當地名稱一樣就是行程裡有的() throws {
        let d: AppState = try tokyoState()
        var t: Trip = try XCTUnwrap(d.trip)
        for si in t.slots.indices {
            for ii in t.slots[si].items.indices { t.slots[si].items[ii].mine = nil }
        }
        let id: String = try stop(d, "淺草寺").id
        XCTAssertTrue(
            swapIdeas([swap(id, place("恩賜的花園", "上野恩賜公園"))], t, id, settings: d.settings).isEmpty)
        // 只留換這一站的拿去查地圖
        XCTAssertEqual(swapAskOps([swap(id, "p1"), swap("別站", "p1"), ["op": "remove", "id": id], 3], id).count, 1)
    }

    func test近的只寫一段_不知道在哪就說不知道() throws {
        let d: AppState = try tokyoState()
        let t: Trip = try XCTUnwrap(d.trip)
        let id: String = try stop(d, "淺草寺").id
        let near: SwapIdea = try XCTUnwrap(
            swapIdeas([swap(id, place("今戶神社", "今戸神社"))], t, id, settings: d.settings).first)
        XCTAssertEqual(swapAwayLine(near, t, id, d.settings), swapAwayText(near.away))
        let blank: SwapIdea = try XCTUnwrap(
            swapIdeas([swap(id, ["n": "鷲神社"])], t, id, settings: d.settings).first)
        XCTAssertEqual(swapAwayLine(blank, t, id, d.settings), "不知道離多遠")
    }
}
