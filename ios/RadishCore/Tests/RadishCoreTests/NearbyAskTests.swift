// 附近請 AI 找三個（NearbyAsk.swift）：送出去的那句和隱私、查過地圖之後怎麼列、排進去
import XCTest

@testable import RadishCore

private func tokyoState(stay: Bool = false, stops: Bool = true) throws -> AppState {
    let city: CityInfo = try XCTUnwrap(newCity("東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671))
    var draft: TripDraft = TripDraft(start: "2027-04-13", days: 3, arrive: .am, leave: .eve, people: 2)
    draft.setCity(city)
    var d: AppState = AppState()
    var t: Trip = generate(draft, d.settings)
    t.id = "own-1"
    if stops {
        var seeds: [Seed] = []
        _ = addPlaced(
            &t, &seeds, "小美家", kr: "東京都台東区浅草1-23-4", lat: 35.7148, lng: 139.7967, c: .sight, 2, part: .am)
    }
    if stay {
        t.stayName = "測試旅館"
        t.staySpot = StaySpot(name: "測試旅館", kr: "東京都新宿区9-8-7", lat: 35.6909, lng: 139.7003, link: nil)
    }
    d.trip = t
    return d
}

private func seoulState() throws -> AppState {
    var d: AppState = AppState()
    var t: Trip = generate(
        TripDraft(city: "seoul", base: .C, start: "2027-05-04", days: 3, arrive: .am, leave: .eve, people: 2),
        d.settings)
    t.id = "seoul-1"
    for i in t.slots.indices { t.slots[i].items = [] }
    let palace: Place = try XCTUnwrap(placeOf("p0", t))
    let at: Int = try XCTUnwrap(slotAt(t, 2, .am))
    t.slots[at].items = [planToStop(palace, "測試")]
    d.trip = t
    return d
}

private func found(
    _ n: String, _ lat: Double?, _ lng: Double?, _ look: AskLook = .found, kr: String = "", c: String = "sight"
) -> AskVetOp {
    var place: [String: Any] = ["n": n, "kr": kr, "c": c, "s": "S", "tip": "去之前查一下"]
    if let lat, let lng {
        place["lat"] = lat
        place["lng"] = lng
    }
    // day、part 是亂填的，不能照它
    return AskVetOp(op: ["op": "add", "day": 1, "part": "am", "place": place], look: look)
}

private func names(_ ideas: [SwapIdea]) -> [String] {
    return ideas.map { (i: SwapIdea) -> String in i.place.n }
}

final class NearbyAskTests: XCTestCase {
    private let open: ClosedCheck = { (_: String, _: String) -> String? in nil }
    private let openPart: PartCheck = { (_: String, _: String, _: Part) -> String? in nil }

    /// 真的送去後端的整包，和那一句
    private func sent(_ d: AppState, _ day: Int = 2, seen: [String] = []) throws -> (msg: String, all: String) {
        let t: Trip = try XCTUnwrap(d.trip)
        let codes: AskCodes = AskCodes(t)
        let msg: String = nearbyAskText(t, d.settings, day, .am, codes, seen: seen)
        let input: [String: Any] = serverChatInput(msg, codes.trip, d.settings, [], nil, ServerLook.day(day))
        let data: Data = try JSONSerialization.data(withJSONObject: input, options: [.sortedKeys])
        return (msg: msg, all: String(decoding: data, as: UTF8.self))
    }

    /* ---------- 隱私 ---------- */

    func test自己加的站只送名字_不送座標和地址() throws {
        let out: (msg: String, all: String) = try sent(try tokyoState())
        XCTAssertTrue(out.msg.hasPrefix("我想在[s1] 這一站附近多去一個地方"), out.msg)
        XCTAssertFalse(out.msg.contains("緯度"))
        XCTAssertTrue(out.all.contains("小美家"))
        for bad in ["35.71", "139.79", "139.80", "浅草1"] {
            XCTAssertFalse(out.all.contains(bad), "朋友家的位置送出去了：\(bad)")
        }
    }

    func testAI加的站送大概的座標() throws {
        var d: AppState = try tokyoState()
        let x: Found = try XCTUnwrap(d.trip.flatMap { (t: Trip) -> Found? in allItems(t).first })
        d.trip?.slots[x.si].items[x.ii].mine = nil
        d.trip?.slots[x.si].items[x.ii].ai = true
        let msg: String = try sent(d).msg
        XCTAssertTrue(msg.contains("[s1] 這一站（大概在緯度 35.715、經度 139.797）附近"), msg)
    }

    func test住的地方只送大概在哪一帶() throws {
        let out: (msg: String, all: String) = try sent(try tokyoState(stay: true, stops: false))
        XCTAssertTrue(out.msg.contains("我住的地方（大概在緯度 35.69、經度 139.70 附近）附近"), out.msg)
        for bad in ["測試旅館", "35.690", "35.691", "139.7003", "9-8-7"] {
            XCTAssertFalse(out.all.contains(bad), "住處送出去了：\(bad)")
        }
        // 起點那一站就是住處，也一樣
        var d: AppState = try tokyoState(stay: true)
        let x: Found = try XCTUnwrap(d.trip.flatMap { (t: Trip) -> Found? in allItems(t).first })
        d.trip?.slots[x.si].items[x.ii].n = "測試旅館"
        d.trip?.slots[x.si].items[x.ii].mine = nil
        d.trip?.slots[x.si].items[x.ii].ai = true
        let home: (msg: String, all: String) = try sent(d)
        XCTAssertTrue(home.msg.contains("我住的地方"), home.msg)
        XCTAssertFalse(home.all.contains("測試旅館"))
        XCTAssertFalse(home.all.contains("35.71"))
        // 沒填住哪：不寫位置
        XCTAssertFalse(try sent(try tokyoState(stops: false)).msg.contains("緯度"))
    }

    /* ---------- 那一句 ---------- */

    func test那一句照定稿_不超過長度() throws {
        let long: [String] = (0..<40).map { (i: Int) -> String in String(repeating: "長", count: 38) + "\(i)" }
        for d in [try tokyoState(stay: true, stops: false), try seoulState()] {
            let msg: String = try sent(d, seen: long).msg
            XCTAssertLessThanOrEqual(msg.utf16.count, ASK_MSG_MAX)
            XCTAssertTrue(msg.contains("不要再給："), msg)
            XCTAssertTrue(msg.hasSuffix("tip 和 reply 都不要寫到代號、座標、ops。"))
        }
        let tokyo: String = try sent(try tokyoState()).msg
        XCTAssertTrue(tokyo.contains("day 都寫 2，part 都寫 am"))
        XCTAssertTrue(tokyo.contains("那天是週三，週三固定休館的不要排"), tokyo)
        XCTAssertFalse(tokyo.contains("<candidates>"))
        XCTAssertFalse(tokyo.contains("給過了"))
        let seoul: String = try sent(try seoulState()).msg
        XCTAssertTrue(seoul.contains("[p0] 這一站附近") && seoul.contains("<candidates> 裡有的寫 id"), seoul)
    }

    /* ---------- 怎麼列 ---------- */

    func test近的在前_太遠的和查不到的不列_不知道多遠的放最後() throws {
        let d: AppState = try tokyoState()
        let t: Trip = try XCTUnwrap(d.trip)
        let list: [AskVetOp] = [
            found("說不準的店", nil, nil, .unsure), found("國立博物館", 35.7188, 139.7765),
            found("澀谷的店", 35.6590, 139.7005), found("地圖上沒有", nil, nil, .missing),
            found("今戶神社", 35.7190, 139.8030),
        ]
        let got: [SwapIdea] = nearbyIdeas(list, t, d.settings, 2)
        XCTAssertEqual(names(got), ["今戶神社", "國立博物館", "說不準的店"])
        XCTAssertEqual(nearbyAwayText(got[2].away), "不知道多遠")
        XCTAssertTrue(nearbyIdeaTag(got[0]).contains("位置查得到"))
        XCTAssertEqual(nearbyIdeaTag(got[2]), ASK_IDEA_TAG)
        XCTAssertTrue(nearbyIdeas(list, t, d.settings, 2, seen: names(got)).isEmpty)
    }

    func test重複看當地名稱() throws {
        var d: AppState = try tokyoState()
        let x: Found = try XCTUnwrap(d.trip.flatMap { (t: Trip) -> Found? in allItems(t).first })
        var it: Stop = x.it
        it.mine = nil
        it.ai = true
        it.n = "淺草寺"
        it.kr = "浅草寺"
        d.trip?.slots[x.si].items[x.ii] = it
        let t: Trip = try XCTUnwrap(d.trip)
        let list: [AskVetOp] = [
            found("翻錯的名字", 35.7147, 139.7966, kr: "浅草寺"), found("今戶神社", 35.7190, 139.8030, kr: "今戸神社"),
            found("另一個翻法", 35.7190, 139.8030, kr: "今戸神社"),
        ]
        XCTAssertEqual(names(nearbyIdeas(list, t, d.settings, 2)), ["今戶神社"])
    }

    func test晚上的美術館排後面() throws {
        var d: AppState = try tokyoState()
        var t: Trip = try XCTUnwrap(d.trip)
        let id: String = try XCTUnwrap(allItems(t).first).it.id
        XCTAssertNil(moveItem(&t, id, 2, .eve, nil))
        d.trip = t
        let list: [AskVetOp] = [
            found("很近的美術館", 35.7149, 139.7968, c: "art"), found("居酒屋街", 35.7190, 139.8030, c: "eat"),
        ]
        let got: [SwapIdea] = nearbyIdeas(list, t, d.settings, 2)
        XCTAssertEqual(names(got), ["居酒屋街", "很近的美術館"])
        XCTAssertTrue(nearbyLate(got[1], .eve))
        XCTAssertFalse(nearbyLate(got[1], .pm))
        XCTAssertNil(nearbyAllergyText(got, d.settings))
        d.settings.allergy = ["蝦"]
        XCTAssertTrue(try XCTUnwrap(nearbyAllergyText(got, d.settings)).contains("蝦"))
    }

    func test首爾的代號用資料包那一筆_太遠的不列() throws {
        let d: AppState = try seoulState()
        let t: Trip = try XCTUnwrap(d.trip)
        let near: Place = try XCTUnwrap(nearbyRanked(t, d.settings, 2, closed: open).first).place
        let palace: GeoPt = GeoPt(try XCTUnwrap(placeOf("p0", t)))
        let far: Place = try XCTUnwrap(
            placesOf(t).first { (p: Place) -> Bool in (km(palace, GeoPt(p)) ?? 0) / 1.3 > NEARBY_ASK_KM })
        let list: [AskVetOp] = [far.id, near.id, "p0"].map { (id: String) -> AskVetOp in
            return AskVetOp(op: ["op": "add", "day": 2, "part": "am", "id": id], look: .skip)
        }
        let got: [SwapIdea] = nearbyIdeas(list, t, d.settings, 2, closed: open, parts: openPart)
        XCTAssertEqual(got.map { (i: SwapIdea) -> String? in i.packId }, [near.id])
        let shut: PartCheck = { (_: String, _: String, _: Part) -> String? in "不開" }
        XCTAssertTrue(nearbyIdeas(list, t, d.settings, 2, closed: open, parts: shut).isEmpty, "能排的時段都不開")
    }

    /* ---------- 排進去 ---------- */

    func test排進去跟手機挑的一樣_重排時留著() throws {
        var d: AppState = try tokyoState()
        let before: Trip = try XCTUnwrap(d.trip)
        let first: String = try XCTUnwrap(allItems(before).first).it.id
        let list: [AskVetOp] = [found("今戶神社", 35.7190, 139.8030)]
        let idea: SwapIdea = try XCTUnwrap(nearbyIdeas(list, before, d.settings, 2).first)
        XCTAssertNil(nearbyTakeIdea(&d, 2, .am, first, []), "一步都沒有就不動")
        XCTAssertEqual(d.trip, before)
        XCTAssertEqual(
            nearbyTakeIdea(&d, 2, .am, first, [askAddOp(idea, 2, .am)]), "「今戶神社」排進第 2 天上午了")
        let t: Trip = try XCTUnwrap(d.trip)
        XCTAssertEqual(dayStops(t, 2).map { (x: Found) -> String in x.it.n }, ["小美家", "今戶神社"])
        let made: Stop = try XCTUnwrap(dayStops(t, 2).last).it
        XCTAssertEqual(made.ai, true)
        XCTAssertTrue(dayHeldAI(t, 2, [:]).contains(made.id), "他自己挑的，請 AI 重排時要留著")
        XCTAssertTrue(nearbyShown([idea], t, nearbyOrigin(t, d.settings, 2), .am).isEmpty, "排進去的不再列")

        var s: Trip = try XCTUnwrap(try seoulState().trip)
        let near: Place = try XCTUnwrap(nearbyRanked(s, d.settings, 2, closed: open).first).place
        XCTAssertNil(addNearby(&s, near, 2, .am))
        XCTAssertEqual(findItem(s, near.id)?.it.why, NEARBY_WHY, "兩邊寫的要一字不差")
    }

    func test起點那一行() throws {
        let d: AppState = try tokyoState(stops: false)
        let t: Trip = try XCTUnwrap(d.trip)
        XCTAssertTrue(nearbyAskOrigin(t, 2, nearbyOrigin(t, d.settings, 2)).contains("還沒填住哪"))
    }

    func test問不到AI又沒有候選_不寫從哪裡算() throws {
        let d: AppState = try tokyoState()
        let t: Trip = try XCTUnwrap(d.trip)
        let ideas: [SwapIdea] = nearbyIdeas([found("今戶神社", 35.7190, 139.8030)], t, d.settings, 2)
        XCTAssertFalse(ideas.isEmpty)
        for off in [AskOff.noAI, AskOff.notServed] {
            XCTAssertFalse(nearbyOriginShown(t, off, []))
            XCTAssertTrue(nearbyOriginShown(t, off, ideas), "找過的還列著，要講從哪裡算")
        }
        XCTAssertTrue(nearbyOriginShown(t, nil, []))
        XCTAssertTrue(nearbyOriginShown(t, .offline, []))
        XCTAssertTrue(nearbyOriginShown(t, .quota, []))
        let s: Trip = try XCTUnwrap(try seoulState().trip)
        XCTAssertTrue(nearbyOriginShown(s, .noAI, []), "首爾下面有手機算的")
    }

    func test候選都不知道多遠_不寫成5公里內() throws {
        let d: AppState = try tokyoState()
        let t: Trip = try XCTUnwrap(d.trip)
        let from: NearbyOrigin = nearbyOrigin(t, d.settings, 2)
        let blind: AskVetOp = found("說不準的店", nil, nil, .unsure)
        let near: AskVetOp = found("今戶神社", 35.7190, 139.8030)
        XCTAssertTrue(nearbyAskOrigin(t, 2, from).hasSuffix("找 5 公里內的"), "還沒找")
        XCTAssertTrue(
            nearbyAskOrigin(t, 2, from, nearbyIdeas([blind], t, d.settings, 2)).hasSuffix("不知道多遠，可能超過 5 公里"))
        XCTAssertTrue(
            nearbyAskOrigin(t, 2, from, nearbyIdeas([blind, near], t, d.settings, 2)).hasSuffix("找 5 公里內的"))
    }

    func test地圖都查不到_跟AI沒給分得開() {
        let gone: AskVetOp = found("地圖上沒有", nil, nil, .missing)
        XCTAssertTrue(askAllMissing([gone, gone]))
        XCTAssertFalse(askAllMissing([]))
        XCTAssertFalse(askAllMissing([gone, found("說不準的店", nil, nil, .unsure)]))
        XCTAssertFalse(askAllMissing([gone, found("太遠的店", 35.6590, 139.7005)]))
    }
}
