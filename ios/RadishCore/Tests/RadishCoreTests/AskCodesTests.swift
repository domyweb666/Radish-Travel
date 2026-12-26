// 請 AI 換站時的短代號（AskCodes.swift）和先查地圖再列（AskVet.swift）
import XCTest

@testable import RadishCore

private func tokyoTrip() throws -> Trip {
    let city: CityInfo = try XCTUnwrap(newCity("東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671))
    var draft: TripDraft = TripDraft(start: "2027-04-13", days: 3, arrive: .am, leave: .eve, people: 2)
    draft.setCity(city)
    var t: Trip = generate(draft, defaultSettings())
    t.id = "own-1"
    var seeds: [Seed] = []
    _ = addPlaced(&t, &seeds, "淺草寺", kr: "", lat: 35.7148, lng: 139.7967, c: .sight, 2, part: .am)
    _ = addPlaced(&t, &seeds, "上野公園", kr: "", lat: 35.7156, lng: 139.7745, c: .nature, 2, part: .pm)
    return t
}

private func add(_ n: String, _ kr: String = "") -> [String: Any] {
    let place: [String: Any] = ["n": n, "kr": kr, "c": "sight", "s": "S", "tip": "", "lat": 35.71, "lng": 139.79]
    return ["op": "add", "day": 2, "part": "pm", "place": place]
}

final class AskCodesTests: XCTestCase {
    func test換成短代號再換回來() throws {
        let t: Trip = try tokyoTrip()
        let codes: AskCodes = AskCodes(t)
        let ids: [String] = allItems(t).map { (x: Found) -> String in x.it.id }
        XCTAssertEqual(allItems(codes.trip).map { (x: Found) -> String in x.it.id }, ["s1", "s2"])
        XCTAssertEqual(ids.map { (id: String) -> String in codes.real(codes.code(id)) }, ids)
        XCTAssertEqual(codes.trip, AskCodes(t).trip, "同一份每次換出來要一樣")
        XCTAssertEqual(askCodeList(ids, codes), "[s1]、[s2]")
        let move: [String: Any] = ["op": "move", "id": "s2", "day": 2, "part": "am"]
        let lost: [String: Any] = ["op": "replace", "id": "s9"]
        let ops: [Any] = codes.back([move, lost, 3])
        XCTAssertEqual((ops[0] as? [String: Any])?["id"] as? String, ids[1])
        XCTAssertEqual((ops[1] as? [String: Any])?["id"] as? String, "s9", "不認得的原樣")
        XCTAssertEqual(ops.count, 3)
    }

    func test資料包的站不換_候選和休館才認得() throws {
        var t: Trip = generate(
            TripDraft(city: "seoul", base: .C, start: "2027-05-04", days: 3, arrive: .am, leave: .pm, people: 2),
            defaultSettings())
        t.id = "seoul-1"
        var seeds: [Seed] = []
        _ = addPlaced(&t, &seeds, "朋友家", kr: "", lat: 37.51, lng: 127.02, c: .sight, 2, part: .pm)
        let codes: AskCodes = AskCodes(t)
        let own: Set<String> = usedIds(codes.trip).subtracting(usedIds(t))
        XCTAssertEqual(own, ["s1"])
        XCTAssertTrue(usedIds(t).subtracting(usedIds(codes.trip)).count == 1)
    }

    func test須知寫到代號座標就不用() throws {
        for bad in ["離 s19 很近", "離s19很近", "在 p12a 旁邊", "放進 ops 了", "緯度 35 那邊", "35.7148 附近"] {
            XCTAssertFalse(askTipOK(bad), bad)
        }
        for good in ["", "去之前查一下開放時間", "BTS 站走 5 分", "門票約 10.50", "stops 很多"] {
            XCTAssertTrue(askTipOK(good), good)
        }
        var op: [String: Any] = add("今戶神社")
        op["place"] = ["n": "今戶神社", "tip": "離 s1 很近"]
        let codes: AskCodes = AskCodes(try tokyoTrip())
        let got: [String: Any]? = codes.back([op]).first as? [String: Any]
        XCTAssertEqual((got?["place"] as? [String: Any])?["tip"] as? String, "")
    }

    func test查完對回原本那幾步() throws {
        let move: [String: Any] = ["op": "move", "id": "a", "day": 2, "part": "am"]
        let steps: [[String: Any]] = [
            add("查得到"), move, add("說不準"), add("沒有這家"),
        ]
        let batch: [Any] = try XCTUnwrap(askVetBatches(steps).first)
        let city: CityInfo = try tokyoTrip().cityNow
        let plan: (ops: [Any], asks: [VetAsk]) = vetPlan(batch, city: city)
        XCTAssertEqual(plan.asks.count, 3)
        let answers: [VetAsk: VetAnswer] = [
            plan.asks[0]: .found(name: "查得到", kr: "", lat: 35.70, lng: 139.80), plan.asks[1]: .unsure,
            plan.asks[2]: .missing,
        ]
        let out: BrainOut = vetApply(BrainOut(reply: "", ops: plan.ops), answers, city: city)
        let list: [AskVetOp] = askVetRead(steps, out.ops)
        XCTAssertEqual(list.map { (x: AskVetOp) -> AskLook in x.look }, [.found, .skip, .unsure, .missing])
        XCTAssertEqual((list[0].op["place"] as? [String: Any])?["lat"] as? Double, 35.70)
        XCTAssertNil((list[2].op["place"] as? [String: Any])?["lat"], "說不準的，AI 的座標不能留")
        XCTAssertNil(list[0].op["_ask"])
        XCTAssertEqual(askVetted(list, unsure: false).count, 2)
        XCTAssertEqual(askVetted(list, unsure: true, missing: true).count, 4)
    }

    func test一批最多查六個() {
        let steps: [[String: Any]] = (0..<8).map { (i: Int) -> [String: Any] in add("地方\(i)") }
        XCTAssertEqual(askVetBatches(steps).map { (b: [Any]) -> Int in b.count }, [6, 2])
        let first: [String: Any]? = askVetBatches(steps, spots: false)[0][0] as? [String: Any]
        XCTAssertNil((first?["place"] as? [String: Any])?["lat"])
    }

    func test比對重複看當地名稱() throws {
        var t: Trip = try tokyoTrip()
        var x: Found = try XCTUnwrap(allItems(t).first)
        t.slots[x.si].items[x.ii].kr = "浅草寺"
        var place: AiPlace = AiPlace(n: "翻錯的名字")
        place.kr = "浅草寺"
        XCTAssertFalse(askTwin(place, t), "自己加的，那格可能是地址")
        t.slots[x.si].items[x.ii].mine = nil
        XCTAssertTrue(askTwin(place, t))
        x = try XCTUnwrap(allItems(t).last)
        XCTAssertTrue(askTwin(AiPlace(n: x.it.n), t))
        XCTAssertFalse(askTwin(AiPlace(n: "今戶神社"), t))
    }
}
