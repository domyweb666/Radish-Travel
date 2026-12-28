// 第二輪客群模擬 Q3：離住處很遠的晚上、改站名、拆時間、分享檔、包車、先訂的提醒、電話和官網（2026-12-29）
import XCTest

@testable import RadishCore

final class PersonaQ3Tests: XCTestCase {
    private let sapporo: StaySpot = StaySpot(name: "札幌的旅館", kr: "札幌市中央区", lat: 43.06, lng: 141.35)

    private func stop(_ id: String, _ n: String, lat: Double? = 43.06, lng: Double? = 141.35) -> Stop {
        return Stop(id: id, n: n, kr: "", a: nil, s: .S, c: .sight, lat: lat, lng: lng, status: .kept, swaps: 0, why: "")
    }

    /// 北海道 6 天，住札幌
    private func hokkaido() -> Trip {
        var d: TripDraft = TripDraft(start: "2027-04-20", days: 6, arrive: .am, leave: .eve, people: 2)
        d.city = "x-hokkaido"
        d.cityInfo = CityInfo(key: "x-hokkaido", name: "北海道", country: "日本", lat: 43.06, lng: 141.35, cc: "JP")
        d.stayName = sapporo.name
        d.staySpot = sapporo
        return blankTrip(d)
    }

    private func put(_ t: inout Trip, _ day: Int, _ part: Part, _ items: [Stop]) throws {
        let si: Int = try XCTUnwrap(slotAt(t, day, part))
        t.slots[si].items = items
        t.slots[si].rest = false
    }

    /// 第 3、4 天排到函館，其他天在札幌
    private func farTrip() throws -> Trip {
        var t: Trip = hokkaido()
        try put(&t, 2, .pm, [stop("a", "札幌的公園")])
        try put(&t, 3, .pm, [stop("b", "函館朝市", lat: 41.77, lng: 140.73)])
        try put(&t, 4, .pm, [stop("c", "五稜郭", lat: 41.80, lng: 140.76)])
        try put(&t, 5, .pm, [stop("d", "札幌的麵店")])
        return t
    }

    /* ---------- 離住處很遠的晚上 ---------- */

    func test排到很遠的那幾晚要問_都在附近的不問() throws {
        let t: Trip = try farTrip()
        let far: FarNights = try XCTUnwrap(farNights(t, defaultSettings()))
        XCTAssertEqual([far.from, far.to], [3, 4])
        XCTAssertEqual(far.near, "函館朝市")
        XCTAssertGreaterThan(Double(far.km), STAY_FAR_KM)
        XCTAssertEqual(farNightWord(far), "第 3 到 4 天晚上")
        XCTAssertNil(farNights(t, defaultSettings(), today: 5))
        var near: Trip = hokkaido()
        try put(&near, 3, .pm, [stop("a", "札幌的公園")])
        XCTAssertNil(farNights(near, defaultSettings()))
    }

    func test加了那幾晚的住處_之後住回原本那一間_不再問() throws {
        var t: Trip = try farTrip()
        let far: FarNights = try XCTUnwrap(farNights(t, defaultSettings()))
        let spot: StaySpot = StaySpot(name: "函館的旅館", kr: "", lat: 41.77, lng: 140.72)
        addFarStay(&t, far, name: "函館的旅館", spot: spot)
        XCTAssertEqual(t.stays?.map { (x: TripStay) -> Int in x.from }, [3, 5])
        XCTAssertEqual(tripAt(t, 4, .end).stayName, "函館的旅館")
        XCTAssertEqual(tripAt(t, 5, .end).staySpot, sapporo)
        XCTAssertNil(farNights(t, defaultSettings()))

        // 說還沒決定也不再問
        var open: Trip = try farTrip()
        addFarStay(&open, far, name: nil, spot: nil)
        XCTAssertNil(farNights(open, defaultSettings()))
    }

    /* ---------- 改站名、拆時間 ---------- */

    func test改站名只給自己加的站() throws {
        var t: Trip = hokkaido()
        var own: Stop = stop("m1", "巷口的店")
        own.mine = true
        try put(&t, 2, .am, [own, stop("p1", "別人的店")])
        var d: AppState = AppState()
        d.trip = t
        XCTAssertNotNil(renameStop(&d, "m1", "  味噌拉麵  "))
        XCTAssertEqual(d.trip.flatMap { (x: Trip) -> String? in findItem(x, "m1")?.it.n }, "味噌拉麵")
        XCTAssertNil(renameStop(&d, "m1", "   "))
        XCTAssertNil(renameStop(&d, "p1", "改掉"))
        XCTAssertEqual(d.trip.flatMap { (x: Trip) -> String? in findItem(x, "p1")?.it.n }, "別人的店")
    }

    func test站名黏著的時間拆到我的時間() throws {
        var t: Trip = hokkaido()
        var own: Stop = stop("m1", "一蘭 17:00")
        own.mine = true
        var plain: Stop = stop("m2", "24 小時書店")
        plain.mine = true
        try put(&t, 2, .am, [own, plain])
        var d: AppState = AppState()
        d.trip = t
        XCTAssertNotNil(splitStopClock(&d, "m1"))
        let done: Stop = try XCTUnwrap(d.trip.flatMap { (x: Trip) -> Stop? in findItem(x, "m1")?.it })
        XCTAssertEqual(done.n, "一蘭")
        XCTAssertEqual(done.clock, "17:00")
        // 拆過的、名字裡沒有時間的不再拆
        XCTAssertNil(splitStopClock(&d, "m1"))
        XCTAssertNil(splitStopClock(&d, "m2"))
    }

    /* ---------- 分享檔、相簿 ---------- */

    func test分享檔每天寫那天住的那間_備註預設不放() throws {
        var t: Trip = try farTrip()
        let far: FarNights = try XCTUnwrap(farNights(t, defaultSettings()))
        addFarStay(&t, far, name: "函館的旅館", spot: StaySpot(name: "函館的旅館", kr: "", lat: 41.77, lng: 140.72))
        let x: Found = try XCTUnwrap(findItem(t, "a"))
        t.slots[x.si].items[x.ii].memo = "秘密備註"
        let plan: SharePlan = sharePlan(t, defaultSettings(), made: "2027-04-01", withStay: true)
        let names: [String?] = plan.days.map { (d: ShareDay) -> String? in d.stay?.name }
        XCTAssertEqual(names, ["札幌的旅館", "札幌的旅館", "函館的旅館", "函館的旅館", "札幌的旅館", "札幌的旅館"])

        func memos(_ p: SharePlan) -> [String] {
            return p.days.flatMap { (d: ShareDay) -> [SharePart] in d.parts }
                .flatMap { (part: SharePart) -> [ShareStop] in part.stops }
                .compactMap { (s: ShareStop) -> String? in s.memo }
        }
        XCTAssertEqual(memos(plan), [])
        let open: SharePlan = sharePlan(t, defaultSettings(), made: "2027-04-01", withStay: true, withMemo: true)
        XCTAssertEqual(memos(open), ["秘密備註"])
    }

    func test相簿寫時間_備註有給才寫() {
        var item: BasketItem = BasketItem(n: "一蘭", s: .S, c: .eat)
        XCTAssertNil(visitedWhen(item))
        XCTAssertNil(visitedMemo(item))
        item.clock = "17:00"
        item.memo = "  靠窗 "
        XCTAssertEqual(visitedWhen(item), "我的時間 17:00")
        XCTAssertEqual(visitedMemo(item), "靠窗")
        item.bookAt = "18:30"
        XCTAssertEqual(visitedWhen(item), "訂的時間 18:30")

        var one: AlbumStop = AlbumStop(n: "一蘭", photos: [], when: visitedWhen(item))
        let quiet: String = albumHtml(Album(title: "這趟", dates: "", stops: [one]))
        XCTAssertTrue(quiet.contains("訂的時間 18:30"))
        XCTAssertFalse(quiet.contains("備註："))
        one.memo = "<靠窗>"
        let open: String = albumHtml(Album(title: "這趟", dates: "", stops: [one]))
        XCTAssertTrue(open.contains("備註：&lt;靠窗&gt;"))
    }

    /* ---------- 包車、提醒 ---------- */

    func test包車有司機_不用駕照_給AI的字寫包車_改行程還帶著() {
        var t: Trip = hokkaido()
        t.drive = true
        func ids(_ x: Trip) -> [String] {
            return checklistOf(x).map { (c: CheckItem) -> String in c.id }
        }
        XCTAssertTrue(ids(t).contains("x_drive"))
        t.hired = true
        XCTAssertFalse(ids(t).contains("x_drive"))
        XCTAssertTrue(tripHabitText(t, defaultSettings()).contains("包車"))
        XCTAssertEqual(draftOf(t).hired, true)
    }

    func test要先訂又不知道哪天開放的_30天前和7天前各提醒一次() throws {
        var t: Trip = hokkaido()
        var table: Stop = stop("m1", "壽司店")
        markNeed(&table, true)
        try put(&t, 2, .eve, [table])
        var d: AppState = AppState()
        d.trip = t
        let early: [Reminder] = remindersOf(d, "2027-01-10", checkItems: false)
        XCTAssertEqual(early.map { (r: Reminder) -> String in r.on }, ["2027-03-21", "2027-04-13"])
        // 剩不到 30 天，只留後面那一則
        let late: [Reminder] = remindersOf(d, "2027-04-01", checkItems: false)
        XCTAssertEqual(late.map { (r: Reminder) -> String in r.on }, ["2027-04-13"])
    }

    /* ---------- 電話和官網 ---------- */

    func test電話變成撥號的網址() {
        XCTAssertEqual(telLink("+81 3-1234-5678"), "tel:+81312345678")
        XCTAssertEqual(telLink("+44 (0)20 7946 0000"), "tel:+442079460000")
        XCTAssertEqual(telLink("02-700-6277 ext. 12"), "tel:027006277")
        XCTAssertNil(telLink("沒有電話"))
        XCTAssertNil(telLink(nil))
    }

    func test地圖查到的電話官網補進同一個位置的站() throws {
        XCTAssertNil(placeContact(phone: nil, web: "javascript:alert(1)"))
        let got: PlaceContact = try XCTUnwrap(placeContact(phone: "+81 11-123-4567", web: "https://example.com/"))
        var t: Trip = hokkaido()
        try put(&t, 2, .am, [stop("a", "甲"), stop("b", "乙", lat: 43.10, lng: 141.30), stop("c", "丙", lat: nil, lng: nil)])
        var d: AppState = AppState()
        d.trip = t
        d.seeds = [Seed(id: "s1", n: "丁", a: "", why: "", stop: stop("d", "丁"))]
        fillContacts(&d, [ContactSpot(lat: 43.06, lng: 141.35): got])
        let trip: Trip = try XCTUnwrap(d.trip)
        XCTAssertEqual(findItem(trip, "a")?.it.phone, "+81 11-123-4567")
        XCTAssertEqual(findItem(trip, "a")?.it.web, "https://example.com/")
        XCTAssertNil(findItem(trip, "b")?.it.phone)
        XCTAssertNil(findItem(trip, "c")?.it.phone)
        XCTAssertEqual(d.seeds.first?.stop?.web, "https://example.com/")
    }
}
