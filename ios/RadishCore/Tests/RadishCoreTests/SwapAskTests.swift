// 沒有資料包的城市「換一個」：送出去的那句、AI 回的怎麼挑、換上去（SwapAsk.swift）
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
        let got: [SwapIdea] = swapIdeas(ops, t, id)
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
        XCTAssertEqual(swapIdeas(ops, t, id).map { (i: SwapIdea) -> String in i.place.n }, ["今戶神社"])
        XCTAssertTrue(swapIdeas([], t, id).isEmpty)
        XCTAssertTrue(swapIdeas(ops, t, id, seen: ["今戶神社"]).isEmpty, "給過的不要再列")
        XCTAssertTrue(swapIdeas(ops, t, "沒有這一站").isEmpty)
    }

    func test欄位少了也讀得懂() throws {
        let d: AppState = try tokyoState()
        let it: Stop = try stop(d, "淺草寺")
        let t: Trip = try XCTUnwrap(d.trip)
        let bare: [String: Any] = ["n": "今戶神社"]
        let text: [String: Any] = ["n": "鷲神社", "lat": "35.7225", "lng": "139.7925", "c": "怪字", "s": "XL"]
        let got: [SwapIdea] = swapIdeas([swap(it.id, bare), swap(it.id, text)], t, it.id)
        XCTAssertEqual(got.count, 2)
        XCTAssertNil(got[0].away)
        XCTAssertNil(got[0].place.kr)
        XCTAssertEqual(got[1].place.lat, 35.7225)
        XCTAssertEqual(got[1].place.c, it.c.rawValue)
        XCTAssertEqual(got[1].place.s, it.s.rawValue)
    }

    func test送出去的那句() throws {
        let d: AppState = try tokyoState()
        var it: Stop = try stop(d, "淺草寺")
        let own: String = swapAskText(it)
        XCTAssertTrue(own.contains("id 都是 \(it.id)"))
        XCTAssertFalse(own.contains("緯度"), "自己加的站不送位置")
        XCTAssertFalse(own.contains("浅草寺"), "自己加的站，當地名那格可能是地址，不送")
        it.mine = nil
        it.ai = true
        let ai: String = swapAskText(it, seen: ["今戶神社", "鷲神社"])
        XCTAssertTrue(ai.contains("（浅草寺）"))
        XCTAssertTrue(ai.contains("緯度 35.715、經度 139.797"))
        XCTAssertTrue(ai.contains("不要再給：今戶神社、鷲神社。"))
        let long: [String] = (0..<40).map { (i: Int) -> String in String(repeating: "長", count: 38) + "\(i)" }
        XCTAssertLessThanOrEqual(swapAskText(it, seen: long).utf16.count, SERVER_MSG_MAX)
    }

    func test鎖住的也能換_送出去的那份不標鎖住() throws {
        var d: AppState = try tokyoState()
        let id: String = try stop(d, "淺草寺").id
        _ = setStopLock(&d, id, true)
        let t: Trip = try XCTUnwrap(d.trip)
        XCTAssertTrue(swapAskable(t, try stop(d, "淺草寺")))
        XCTAssertNil(findItem(swapAskTrip(t, id), id)?.it.lock)
        XCTAssertEqual(findItem(t, id)?.it.lock, true)
        let idea: SwapIdea = try XCTUnwrap(swapIdeas([swap(id, place("今戶神社", "今戸神社"))], t, id).first)
        XCTAssertEqual(swapTakeIdea(&d, id, [swapIdeaOp(idea, id)]), "「淺草寺（酸漿市）」換成「今戶神社」了。")
        let made: Stop = try stop(d, "今戶神社")
        XCTAssertEqual(made.ai, true)
        XCTAssertEqual(aiTag(made), SWAP_ASK_TAG)
        XCTAssertNil(made.lock)
        XCTAssertNil(findItem(try XCTUnwrap(d.trip), id))
    }

    func test候選後來排進行程了_認得出來() throws {
        var d: AppState = try tokyoState()
        let id: String = try stop(d, "淺草寺").id
        let other: String = try stop(d, "上野公園").id
        let t: Trip = try XCTUnwrap(d.trip)
        let idea: SwapIdea = try XCTUnwrap(swapIdeas([swap(id, place("今戶神社", "今戸神社"))], t, id).first)
        XCTAssertFalse(swapHas(t, idea))
        XCTAssertNotNil(swapTakeIdea(&d, other, [swapIdeaOp(idea, other)]))
        XCTAssertTrue(swapHas(try XCTUnwrap(d.trip), idea))
    }

    func test去過的_首爾的不給換_換不成就不動() throws {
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
        XCTAssertFalse(swapAskable(seoul, first))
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
        XCTAssertNil(swapCostText(nil))
        XCTAssertEqual(swapCostText(12), "會用掉一句，AI 有回答才算。這趟還能問 AI 12 句。")
        XCTAssertNil(swapAwayText(nil))
        XCTAssertEqual(swapAwayText(0.05), "就在原本那站旁邊（估）")
        XCTAssertEqual(swapAwayText(1.26), "離原本那站約 1.3 公里（估）")
    }
}
