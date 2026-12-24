// 2026-12-23 第 0 步加的共用欄位：舊檔讀得進來、存了再讀一樣、住宿位置當起終點、AI 自己寫的 _seen 不算數。
import XCTest

@testable import RadishCore

final class HandoffFieldsTests: XCTestCase {
    private let spot: StaySpot = StaySpot(
        name: "測試旅館", kr: "서울특별시 중구 명동길 14", lat: 37.5636, lng: 126.9834, link: "https://example.com/hotel")

    private func trip() -> Trip {
        let d: TripDraft = TripDraft(
            city: "seoul", base: .D, start: "2026-12-04", days: 5, arrive: .pm, leave: .pm, people: 2)
        return generate(d, defaultSettings())
    }

    /// AI 自己提的地點，還自己寫了 _seen
    private func boast(_ name: String) -> [String: Any] {
        return ["n": name, "kr": "어떤 카페", "c": "cafe", "s": "S", "lat": 37.56, "lng": 126.98, "_seen": true]
    }

    /* ---------- 存檔 ---------- */

    func test舊檔沒有新欄位_讀得進來() throws {
        let old: String = """
            {"trip":{"start":"2026-12-04","days":3,"arrive":"pm","leave":"pm","people":2,"flight":0,"stayName":"民宿",
            "slots":[{"day":2,"part":"am","rest":false,"items":[
            {"id":"ai1","n":"某某咖啡","kr":"","s":"S","c":"cafe","status":"kept","swaps":0,"why":"AI 提的，還沒核對過","ai":true}
            ]}]}}
            """
        let d: AppState = try JSONDecoder().decode(AppState.self, from: Data(old.utf8))
        let t: Trip = try XCTUnwrap(d.trip)
        XCTAssertEqual(t.stayName, "民宿")
        XCTAssertNil(t.staySpot)
        let it: Stop = try XCTUnwrap(t.slots.first?.items.first)
        XCTAssertNil(it.lock)
        XCTAssertNil(it.link)
        XCTAssertNil(it.seen)
        XCTAssertEqual(aiTag(it), "AI 加的・還沒查過")
    }

    func test新欄位_存了再讀一樣() throws {
        var t: Trip = trip()
        t.staySpot = spot
        let x: Found = try XCTUnwrap(allItems(t).first)
        t.slots[x.si].items[x.ii].lock = true
        t.slots[x.si].items[x.ii].link = "https://example.com/place"
        t.slots[x.si].items[x.ii].seen = true
        var d: AppState = AppState()
        d.trip = t
        let back: AppState = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.trip, t)
        XCTAssertEqual(back.trip?.staySpot, spot)
    }

    func test核對資料_還沒填的欄位是nil() {
        XCTAssertFalse(SeoulChecked.shared.facts.isEmpty)
        let fact: PlaceFact = PlaceFact(status: .official, checked: "2026-12-23", src: [])
        XCTAssertNil(fact.exit)
        XCTAssertNil(fact.lift)
        XCTAssertNil(fact.queue)
    }

    /* ---------- 住宿位置 ---------- */

    func test住宿查到位置_起終點用它_名字還是那一帶() {
        let st: Settings = defaultSettings()
        var t: Trip = trip()
        let area: HotelPt = HOTEL[need: BaseKey.D]
        XCTAssertEqual(hotelPt(st, t), area, "沒查到位置照那一帶算")
        t.staySpot = spot
        let h: HotelPt = hotelPt(st, t)
        XCTAssertEqual(h.lat, spot.lat)
        XCTAssertEqual(h.lng, spot.lng)
        XCTAssertEqual(h.kr, spot.kr)
        XCTAssertEqual(h.n, area.n, "這個名字會送給 AI，不能換成旅館名")
        XCTAssertFalse(routePrompt(t, st, 2).contains(spot.name))
        t.staySpot?.kr = ""
        XCTAssertEqual(hotelPt(st, t).kr, area.kr, "沒有韓文地址就用那一帶的")
    }

    func test重排之後住宿位置還在() {
        var t: Trip = trip()
        t.staySpot = spot
        XCTAssertEqual(draftOf(t).staySpot, spot)
        XCTAssertEqual(generate(draftOf(t), defaultSettings()).staySpot, spot)
        XCTAssertEqual(replanTrip(t, draftOf(t), defaultSettings(), true).staySpot, spot)
    }

    /* ---------- 連結 ---------- */

    func test自己加一站_連結跟著那一站() throws {
        let url: String = "https://example.com/place"
        var t: Trip = trip()
        var seeds: [Seed] = []
        _ = addOwn(&t, &seeds, "只有名字的店", 2, link: url)
        _ = addPlaced(&t, &seeds, "有位置的店", kr: "", lat: 37.56, lng: 126.98, c: .cafe, 2, link: url)
        let used: Set<String> = usedIds(t)
        let free: Place = try XCTUnwrap(PLACES.first { (p: Place) -> Bool in !used.contains(p.id) })
        _ = addKnown(&t, &seeds, free, 3, link: url)
        for name in ["只有名字的店", "有位置的店", free.n] {
            let hit: Found? = allItems(t).first { (x: Found) -> Bool in x.it.n == name }
            XCTAssertEqual(hit?.it.link, url, name)
        }
        _ = addOwn(&t, &seeds, "沒貼連結的店", 2)
        let plain: Found? = allItems(t).first { (x: Found) -> Bool in x.it.n == "沒貼連結的店" }
        XCTAssertNotNil(plain)
        XCTAssertNil(plain?.it.link)
    }

    /* ---------- AI 地點 ---------- */

    func testAI自己寫的seen_加和換都拿掉() throws {
        let t: Trip = trip()
        let x: Found = try XCTUnwrap(allItems(t).first)
        let add: [String: Any] = ["op": "add", "day": 2, "part": "eve", "place": boast("甲咖啡")]
        let addById: [String: Any] = ["op": "add", "day": 3, "part": "eve", "id": boast("乙咖啡")]
        let replace: [String: Any] = ["op": "replace", "id": x.it.id, "with": boast("丙咖啡")]
        // 走一次 JSON，跟真的 AI 回來的一樣
        let list: [[String: Any]] = [add, addById, replace]
        let data: Data = try JSONSerialization.data(withJSONObject: list)
        let raw: [Any] = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [Any])

        let clean: [Any] = stripSeen(raw)
        XCTAssertEqual(clean.count, 3)
        let text: String = String(decoding: try JSONSerialization.data(withJSONObject: clean), as: UTF8.self)
        XCTAssertFalse(text.contains(AI_SEEN_KEY), text)

        var next: Trip = t
        var seeds: [Seed] = []
        let r: (changes: [String], notes: [String]) = applyOps(&next, &seeds, clean, nil)
        XCTAssertEqual(r.changes.count, 3, "其他欄位都要留著，照樣加得進去")
        let mine: [Stop] = allItems(next).map { (y: Found) -> Stop in y.it }.filter { (s: Stop) -> Bool in s.ai == true }
        XCTAssertEqual(mine.count, 3)
        for s in mine {
            XCTAssertNil(s.seen, s.n)
            XCTAssertEqual(aiTag(s), "AI 加的・還沒查過")
        }
    }

    func testApp查過的_標位置查得到() throws {
        var t: Trip = trip()
        var seeds: [Seed] = []
        let add: [String: Any] = ["op": "add", "day": 2, "part": "eve", "place": boast("甲咖啡")]
        let ops: [Any] = [add]
        applyOps(&t, &seeds, ops, nil)
        let hit: Found = try XCTUnwrap(allItems(t).first { (x: Found) -> Bool in x.it.n == "甲咖啡" })
        XCTAssertEqual(hit.it.seen, true)
        XCTAssertEqual(hit.it.why, "AI 提的，位置在 Apple 地圖查得到")
        XCTAssertEqual(aiTag(hit.it), "AI 加的・位置查得到")
    }

    func test不是AI加的沒有小標() throws {
        let x: Found = try XCTUnwrap(allItems(trip()).first)
        XCTAssertNil(aiTag(x.it))
    }
}
