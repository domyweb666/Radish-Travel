// AI 提的地點：像不像同一家、要查哪幾個、查完怎麼改那幾步。真的去查 Apple 地圖的那段在 app 裡，這裡不連網。
import XCTest

@testable import RadishCore

final class PlaceVetRulesTests: XCTestCase {
    private func ask(_ n: String, _ kr: String = "", _ lat: Double? = nil, _ lng: Double? = nil) -> VetAsk {
        return VetAsk(n: n, kr: kr, lat: lat, lng: lng)
    }

    private func place(_ n: String, _ kr: String) -> [String: Any] {
        return ["n": n, "kr": kr, "c": "cafe", "s": "S", "lat": 37.56, "lng": 126.98]
    }

    private func add(_ p: [String: Any]) -> [String: Any] {
        return ["op": "add", "day": 2, "part": "eve", "place": p]
    }

    /* ---------- 像不像同一家 ---------- */

    func test同一家() {
        XCTAssertEqual(vetMatch(ask("某某咖啡", "어떤 카페"), "어떤카페"), VetMatch.same, "空白不算")
        XCTAssertEqual(vetMatch(ask("測試咖啡店"), "測試咖啡店"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("洋蔥咖啡", "어니언"), "어니언 성수점"), VetMatch.same, "多一個分店名")
        XCTAssertEqual(vetMatch(ask("洋蔥咖啡", "카페 어니언 성수"), "어니언 성수점"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("Cafe Onion 聖水"), "Café Onion Seongsu"), VetMatch.same)
    }

    func test不同家() {
        XCTAssertEqual(vetMatch(ask("洋蔥咖啡", "어니언 성수"), "대림창고"), VetMatch.differ)
        XCTAssertEqual(vetMatch(ask("洋蔥咖啡", "성수동 어니언"), "성수동"), VetMatch.differ, "只查到它在哪一區")
        XCTAssertEqual(vetMatch(ask("Cafe Onion"), "Cafe Layered"), VetMatch.differ, "只有種類一樣")
    }

    func test文字不同沒得比_算說不準() {
        XCTAssertEqual(vetMatch(ask("洋蔥咖啡", "어니언"), "Onion Seongsu"), VetMatch.unsure)
        XCTAssertEqual(vetMatch(ask("洋蔥咖啡", "어니언"), ""), VetMatch.unsure)
    }

    func test同名但離得很遠_不算查到() {
        let near: VetAsk = ask("某某", "어떤가게", 37.5445, 127.0560)
        XCTAssertEqual(
            vetJudge(near, name: "어떤가게", kr: "", lat: 37.5460, lng: 127.0580),
            VetAnswer.found(name: "어떤가게", kr: "", lat: 37.5460, lng: 127.0580))
        XCTAssertEqual(vetJudge(near, name: "어떤가게", kr: "", lat: 37.5563, lng: 126.9236), VetAnswer.unsure)
        XCTAssertEqual(vetJudge(near, name: "다른집", kr: "", lat: 37.5460, lng: 127.0580), VetAnswer.missing)
        // AI 沒給位置就只看名字
        XCTAssertEqual(
            vetJudge(ask("某某", "어떤가게"), name: "어떤가게", kr: "", lat: 37.5563, lng: 126.9236),
            VetAnswer.found(name: "어떤가게", kr: "", lat: 37.5563, lng: 126.9236))
    }

    /* ---------- 要查哪幾個 ---------- */

    func test只查物件_資料包裡有的換成代號_AI寫的seen拿掉() throws {
        var boast: [String: Any] = place("某某咖啡", "어떤 카페")
        boast["_seen"] = true
        let ops: [Any] = [
            ["op": "add", "day": 2, "part": "am", "id": "p1"] as [String: Any],
            add(boast),
            ["op": "replace", "id": "p3", "with": boast] as [String: Any],
            add(place("景福宮", "경복궁")),
            ["op": "remove", "id": "p2"] as [String: Any],
        ]
        let plan: (ops: [Any], asks: [VetAsk]) = vetPlan(ops)
        XCTAssertEqual(plan.asks, [ask("某某咖啡", "어떤 카페", 37.56, 126.98)], "同一個地方只查一次")
        XCTAssertEqual(plan.ops.count, 5)
        let text: String = String(decoding: try JSONSerialization.data(withJSONObject: plan.ops), as: UTF8.self)
        XCTAssertFalse(text.contains(AI_SEEN_KEY), text)
        let known: [String: Any] = try XCTUnwrap(plan.ops[3] as? [String: Any])
        XCTAssertEqual(known["id"] as? String, "p0")
        XCTAssertNil(known["place"])
    }

    func test最多查六個() {
        let ops: [Any] = (1...9).map { (i: Int) -> Any in add(place("某某咖啡\(i)", "어떤 카페 \(i)")) }
        let plan: (ops: [Any], asks: [VetAsk]) = vetPlan(ops)
        XCTAssertEqual(plan.asks.count, VET_MAX)
        XCTAssertEqual(plan.ops.count, 9, "沒查的照樣留著")
    }

    /* ---------- 查完 ---------- */

    func test查到的用地圖的位置_查不到的拿掉並講一句_說不準的照舊() throws {
        let a: VetAsk = ask("甲咖啡", "갑카페", 37.56, 126.98)
        let b: VetAsk = ask("乙咖啡", "을카페", 37.56, 126.98)
        let c: VetAsk = ask("丙咖啡", "병카페", 37.56, 126.98)
        let ops: [Any] = [add(place("甲咖啡", "갑카페")), add(place("乙咖啡", "을카페")), add(place("丙咖啡", "병카페"))]
        let out: BrainOut = vetApply(
            BrainOut(reply: "幫你加了三間。", ops: ops),
            [a: VetAnswer.found(name: "갑카페", kr: "", lat: 37.5636, lng: 126.9834), b: VetAnswer.missing, c: VetAnswer.unsure])
        XCTAssertEqual(
            out.reply, "幫你加了三間。\nApple 地圖查不到「乙咖啡」，這站沒有排進去。要去的話可以自己加。")

        var t: Trip = generate(
            TripDraft(city: "seoul", base: .D, start: "2026-12-04", days: 5, arrive: .pm, leave: .pm, people: 2),
            defaultSettings())
        var seeds: [Seed] = []
        applyOps(&t, &seeds, out.ops, nil)
        let mine: [Stop] = allItems(t).map { (x: Found) -> Stop in x.it }.filter { (s: Stop) -> Bool in s.ai == true }
        XCTAssertEqual(mine.map { (s: Stop) -> String in s.n }, ["甲咖啡", "丙咖啡"])
        XCTAssertEqual(mine.first?.lat, 37.5636)
        XCTAssertEqual(mine.first.flatMap { (s: Stop) -> String? in aiTag(s) }, "AI 加的・位置查得到")
        XCTAssertEqual(mine.last.flatMap { (s: Stop) -> String? in aiTag(s) }, "AI 加的・還沒查過")
    }

    func test來不及查的_照排() {
        let ops: [Any] = [add(place("甲咖啡", "갑카페"))]
        let out: BrainOut = vetApply(BrainOut(reply: "好。", ops: ops), [:])
        XCTAssertEqual(out.reply, "好。")
        XCTAssertEqual(out.ops.count, 1)
    }
}
