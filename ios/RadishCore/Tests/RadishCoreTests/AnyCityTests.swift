// 任何城市都能開一趟（City.swift、OwnPlan.swift）：首爾照舊、舊檔讀得回、沒有資料的城市不會冒出首爾的東西。
import XCTest

@testable import RadishCore

private func citySeeded(_ seed: UInt64) -> () -> Double {
    var x: UInt64 = seed
    return { () -> Double in
        x = x &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(x >> 11) / 9_007_199_254_740_992.0
    }
}

private func tokyo() throws -> CityInfo {
    return try XCTUnwrap(
        newCity("東京", cc: "jp", country: "日本", lat: 35.6812, lng: 139.7671, zone: "Asia/Tokyo"))
}

private func tokyoDraft(_ days: Int = 3) throws -> TripDraft {
    var d: TripDraft = TripDraft(
        base: .D, start: "2027-04-13", days: days, arrive: .am, leave: .eve, people: 2)
    d.setCity(try tokyo())
    return d
}

private func seoulDraft(_ city: String?) -> TripDraft {
    return TripDraft(city: city, base: .C, start: "2027-04-13", days: 5, arrive: .am, leave: .pm, people: 2)
}

/// 淺草、上野一帶三站，澀谷一帶三站，故意交錯著加
private let TOKYO_STOPS: [(n: String, lat: Double, lng: Double, c: Cat)] = [
    (n: "淺草寺", lat: 35.7148, lng: 139.7967, c: .sight),
    (n: "澀谷天空", lat: 35.6584, lng: 139.7022, c: .fun),
    (n: "晴空塔", lat: 35.7101, lng: 139.8107, c: .fun),
    (n: "明治神宮", lat: 35.6764, lng: 139.6993, c: .sight),
    (n: "上野公園", lat: 35.7156, lng: 139.7745, c: .nature),
    (n: "原宿", lat: 35.6702, lng: 139.7027, c: .shop),
]

/// 東京的一趟，加好六站，都不在首爾資料裡
private func tokyoState() throws -> AppState {
    var d: AppState = AppState()
    var t: Trip = generate(try tokyoDraft(), d.settings)
    t.id = "tokyo-1"
    var seeds: [Seed] = []
    for x in TOKYO_STOPS {
        _ = addPlaced(&t, &seeds, x.n, kr: "", lat: x.lat, lng: x.lng, c: x.c)
    }
    XCTAssertTrue(seeds.isEmpty)
    d.trip = t
    return d
}

private func names(_ t: Trip) -> [String] {
    return allItems(t).map { (x: Found) -> String in x.it.n }.sorted()
}

private func ids(_ t: Trip) -> [String] {
    return allItems(t).map { (x: Found) -> String in x.it.id }
}

final class AnyCityTests: XCTestCase {
    private let packIds: Set<String> = Set<String>(PLACES.map { (p: Place) -> String in p.id })

    /* ---------- 首爾照舊 ---------- */

    func test首爾沒寫城市和寫了城市排出來一樣() {
        let st: Settings = defaultSettings()
        for seed in [UInt64(1), 7, 42] {
            let old: Trip = generate(seoulDraft(nil), st, true, citySeeded(seed))
            let now: Trip = generate(seoulDraft("seoul"), st, true, citySeeded(seed))
            XCTAssertEqual(old.slots, now.slots)
            XCTAssertFalse(allItems(now).isEmpty)
            XCTAssertTrue(ids(now).allSatisfy { (id: String) -> Bool in packIds.contains(id) })
        }
        let a: Trip = generate(seoulDraft(nil), st)
        let b: Trip = replanTrip(a, draftOf(a), st)
        XCTAssertEqual(a.slots, b.slots, "不洗牌重排，同一個條件排出同一版")
        XCTAssertEqual(tripTitle(a), "首爾 5 天")
        XCTAssertEqual(placesOf(a).count, PLACES.count)
        XCTAssertEqual(checklistOf(a), CHECKLIST)
        XCTAssertEqual(spendCurs(a), [.krw, .twd])
        XCTAssertNil(costGap(a))
        XCTAssertEqual(homePt(st, a), GeoPt(hotelPt(st, a)))
        XCTAssertEqual(homeName(st, a), "住的地方（\(hotelPt(st, a).n)）")
    }

    func test首爾的存檔不多出欄位() throws {
        let t: Trip = generate(seoulDraft("seoul"), defaultSettings())
        let raw: String = String(decoding: try JSONEncoder().encode(t), as: UTF8.self)
        XCTAssertFalse(raw.contains("cityInfo"))
    }

    func test舊檔沒寫城市讀回來是首爾() throws {
        let raw: String = """
            {"trip":{"start":"2026-12-04","days":2,"arrive":"pm","leave":"pm","people":2,"base":"G","flight":0,
            "slots":[{"day":1,"part":"eve","rest":false,"items":[]}]}}
            """
        let d: AppState = try XCTUnwrap(AppState.hydrate(Data(raw.utf8)))
        let t: Trip = try XCTUnwrap(d.trip)
        XCTAssertNil(t.city)
        XCTAssertNil(t.cityInfo)
        XCTAssertTrue(t.hasPack)
        XCTAssertEqual(t.cityNow, SEOUL_CITY)
        XCTAssertEqual(t.base, .G)
        XCTAssertEqual(tripTitle(t), "首爾 2 天")
    }

    /* ---------- 城市 ---------- */

    func test選到首爾就接回有資料的首爾() {
        XCTAssertEqual(newCity("Seoul", cc: "KR", lat: 37.55, lng: 126.99), SEOUL_CITY)
        XCTAssertEqual(newCity("江南區", cc: "kr", lat: 37.4979, lng: 127.0276), SEOUL_CITY)
        let busan: CityInfo? = newCity("釜山", cc: "KR", country: "南韓", lat: 35.1796, lng: 129.0756)
        XCTAssertEqual(busan?.country, "韓國", "跟首爾同一組")
        XCTAssertFalse(cityHasPack(busan?.key))
        XCTAssertNil(newCity("  ", cc: "JP", lat: 35, lng: 139))
        XCTAssertNil(newCity("東京", cc: "JP", lat: .nan, lng: 139))
        XCTAssertNil(newCity("東京", cc: "JP", lat: 0, lng: 0))
    }

    func test同名不同地方代號不一樣() throws {
        let a: CityInfo = try XCTUnwrap(newCity("Springfield", cc: "US", lat: 39.7817, lng: -89.6501))
        let b: CityInfo = try XCTUnwrap(newCity("Springfield", cc: "US", lat: 37.2090, lng: -93.2923))
        XCTAssertNotEqual(a.key, b.key)
    }

    func test不認得的城市不會變成首爾() {
        let c: CityInfo = cityOf("jp-kyoto")
        XCTAssertNotEqual(c.key, SEOUL_CITY.key)
        XCTAssertFalse(c.isLocated)
        XCTAssertFalse(cityHasPack("jp-kyoto"))
        XCTAssertTrue(placesOf("jp-kyoto").isEmpty)
        XCTAssertTrue(inCityReach(c, 35, 135), "不知道在哪就不擋")
    }

    /// 還沒有這趟時不拿首爾頂替；舊檔沒寫城市還是首爾
    func test不知道在哪個城市_不是首爾_也不擋地點() {
        XCTAssertFalse(cityHasPack(NO_CITY.key))
        XCTAssertFalse(NO_CITY.isLocated)
        XCTAssertTrue(placesOf(NO_CITY.key).isEmpty)
        XCTAssertTrue(inCityReach(NO_CITY, 35.6812, 139.7671))
        XCTAssertEqual(localNameWord("경복궁", NO_CITY), "名稱")
        XCTAssertTrue(cityHasPack(nil), "舊檔沒寫城市就是首爾")
    }

    func test查住宿的提示_首爾也寫當地地址() {
        XCTAssertTrue(linkBadText(stay: true, city: SEOUL_CITY).contains("當地地址"))
        XCTAssertFalse(linkBadText(stay: true, city: SEOUL_CITY).contains("韓文"))
    }

    func test離城市多遠才收() throws {
        let c: CityInfo = try tokyo()
        XCTAssertTrue(inCityReach(c, 36.7581, 139.5988), "日光")
        XCTAssertFalse(inCityReach(c, 34.6937, 135.5023), "大阪")
        XCTAssertFalse(inCityReach(c, 37.5665, 126.9780), "首爾")
        XCTAssertEqual(cityReachKm(SEOUL_CITY), LINK_SEOUL_KM)
        XCTAssertEqual(cityFarText(SEOUL_CITY), LINK_FAR_TEXT)
        XCTAssertTrue(cityFarText(c).contains("東京"))
    }

    func test東京的一趟存檔讀回一樣() throws {
        let d: AppState = try tokyoState()
        let back: AppState = try XCTUnwrap(AppState.hydrate(try JSONEncoder().encode(d)))
        XCTAssertEqual(back.trip, d.trip)
        XCTAssertEqual(back.trip?.cityNow.name, "東京")
        XCTAssertEqual(back.trip?.cityNow.zone, "Asia/Tokyo")
    }

    /* ---------- 空白行程、重排 ---------- */

    func test東京從空白開始() throws {
        var d: TripDraft = try tokyoDraft()
        d.arrive = .pm
        let t: Trip = generate(d, defaultSettings())
        XCTAssertNil(t.base, "住明洞那一帶不帶過來")
        XCTAssertEqual(t.slots.count, 9)
        XCTAssertTrue(allItems(t).isEmpty)
        XCTAssertNil(slotAt(t, 1, .am))
        XCTAssertNil(slotAt(t, 1, .pm))
        XCTAssertNotNil(slotAt(t, 1, .eve))
        XCTAssertFalse(t.slots.contains { (s: Slot) -> Bool in s.rest }, "空著，不是留白")
        XCTAssertEqual(tripTitle(t), "東京 3 天")
    }

    func test整趟重排一站都不少也不多() throws {
        for shuffle in [false, true] {
            let d: AppState = try tokyoState()
            let old: Trip = try XCTUnwrap(d.trip)
            let next: Trip = replanTrip(old, draftOf(old), d.settings, shuffle)
            XCTAssertEqual(names(next), names(old))
            XCTAssertTrue(packIds.isDisjoint(with: ids(next)))
            XCTAssertEqual(next.cityNow, old.cityNow)
            XCTAssertEqual(next.id, "tokyo-1")
        }
    }

    func test近的排同一天() throws {
        let d: AppState = try tokyoState()
        var old: Trip = try XCTUnwrap(d.trip)
        // 兩天、兩邊各三站
        old = replanTrip(old, try tokyoDraft(2), d.settings)
        let east: Set<String> = ["淺草寺", "晴空塔", "上野公園"]
        for day in [1, 2] {
            let here: [String] = dayStops(old, day).map { (x: Found) -> String in x.it.n }
            let hits: Int = here.filter { (n: String) -> Bool in east.contains(n) }.count
            // 兩天都是兩個時段，各分到 3 站
            XCTAssertEqual(here.count, 3)
            XCTAssertTrue(hits == 0 || hits == 3, "第 \(day) 天：\(here)")
        }
    }

    func test鎖住和訂好的留在原位() throws {
        var d: AppState = try tokyoState()
        var old: Trip = try XCTUnwrap(d.trip)
        let a: Found = allItems(old)[0]
        let b: Found = allItems(old)[1]
        old.slots[a.si].items[a.ii].lock = true
        d.trip = old
        d.checks[bookKey(b.it.id)] = true
        for _ in 0..<5 {
            let next: Trip = replanTrip(old, draftOf(old), d.settings, true, checks: d.checks)
            for x in [a, b] {
                let at: Slot? = findItem(next, x.it.id)?.s
                XCTAssertEqual(at?.day, x.s.day)
                XCTAssertEqual(at?.part, x.s.part)
            }
        }
    }

    func test天數改到沒有時段站也不會不見() throws {
        var d: AppState = try tokyoState()
        let old: Trip = try XCTUnwrap(d.trip)
        var draft: TripDraft = draftOf(old)
        draft.days = 1
        draft.arrive = .eve
        let next: Trip = replanTrip(old, draft, d.settings)
        _ = settleReplan(&d, old, next)
        XCTAssertEqual(d.trip.map { (t: Trip) -> Int in allItems(t).count }, 0)
        let kept: [String] = d.seeds.map { (s: Seed) -> String in s.n }.sorted()
        XCTAssertEqual(kept, names(old))
    }

    func test重排不會換城市() throws {
        let d: AppState = try tokyoState()
        let old: Trip = try XCTUnwrap(d.trip)
        let next: Trip = replanTrip(old, seoulDraft("seoul"), d.settings)
        XCTAssertEqual(next.cityNow.name, "東京")
        XCTAssertTrue(packIds.isDisjoint(with: ids(next)))
    }

    func test重排一天只換這天的順序() throws {
        var d: AppState = try tokyoState()
        var t: Trip = generate(try tokyoDraft(), d.settings)
        var seeds: [Seed] = []
        // 東、西、東：來回跑
        let order: [(Int, Part)] = [(0, .am), (1, .pm), (4, .eve)]
        for (i, part) in order {
            let x: (n: String, lat: Double, lng: Double, c: Cat) = TOKYO_STOPS[i]
            _ = addPlaced(&t, &seeds, x.n, kr: "", lat: x.lat, lng: x.lng, c: .shop, 2, part: part)
        }
        _ = addPlaced(&t, &seeds, "別天的", kr: "", lat: 35.68, lng: 139.76, c: .shop, 3, part: .am)
        d.trip = t
        let said: String = try XCTUnwrap(replanDay(&d, 2, nil))
        let next: Trip = try XCTUnwrap(d.trip)
        XCTAssertTrue(said.contains("重排好了"), said)
        XCTAssertEqual(names(next), names(t))
        XCTAssertEqual(dayStops(next, 3).count, 1)
        let mid: String? = dayStops(next, 2).dropFirst().first?.it.n
        XCTAssertNotEqual(mid, "澀谷天空", "西邊那站不該夾在中間")
        // 已經順了就不動
        let again: String = try XCTUnwrap(replanDay(&d, 2, nil))
        XCTAssertTrue(again.contains("沒有動"), again)
        XCTAssertEqual(d.trip, next)
    }

    func test重排一天沒有站就不動() throws {
        var d: AppState = AppState()
        d.trip = generate(try tokyoDraft(), d.settings)
        let before: Trip? = d.trip
        let said: String = try XCTUnwrap(replanDay(&d, 2, nil))
        XCTAssertTrue(said.contains("沒有動"), said)
        XCTAssertEqual(d.trip, before)
    }

    /* ---------- 首爾的東西不出現 ---------- */

    func test首爾的地點排不進東京() throws {
        var d: AppState = try tokyoState()
        var t: Trip = try XCTUnwrap(d.trip)
        let before: Trip = t
        let p: Place = PLACES[0]
        var seeds: [Seed] = []
        XCTAssertTrue(addKnown(&t, &seeds, p).contains("東京"))
        XCTAssertNotNil(addNearby(&t, p, 2, .pm))
        let first: String = allItems(t)[0].it.id
        XCTAssertNotNil(replaceWith(&t, first, p))
        seeds = [Seed(id: "s1", n: p.n, a: "", why: "", stop: planToStop(p, "測試"))]
        XCTAssertTrue(restoreSeed(&t, &seeds, "s1").contains("先留在下次再來"))
        XCTAssertEqual(seeds.count, 1)
        XCTAssertEqual(t, before)

        XCTAssertNil(placeOf(p.id, t))
        XCTAssertTrue(matchPlaces(p.n, city: t.city).isEmpty)
        XCTAssertFalse(matchPlaces(p.n).isEmpty)
        XCTAssertTrue(alternatives(t, d.settings, allItems(t)[0].it).isEmpty)
        XCTAssertTrue(nearbyRanked(t, d.settings, 2).isEmpty)
        XCTAssertTrue(nearbyPool(t, 2).isEmpty)
        d.trip = t
        XCTAssertTrue(rainPlan(d, 2, nil).isEmpty)
    }

    func test東京的站排不進首爾() {
        let t: Trip = generate(seoulDraft("seoul"), defaultSettings())
        let far: Stop = placedStop("淺草寺", kr: "", lat: 35.7148, lng: 139.7967, c: .sight)
        XCTAssertFalse(seedFits(Seed(id: "s1", n: "淺草寺", a: "", why: "", stop: far), t))
        let busan: Stop = placedStop("海雲台", kr: "", lat: 35.1587, lng: 129.1604, c: .nature)
        XCTAssertTrue(seedFits(Seed(id: "s2", n: "海雲台", a: "", why: "", stop: busan), t), "以前排得回來的照樣可以")
        XCTAssertTrue(seedFits(Seed(id: "s3", n: "只有名字", a: "", why: ""), t))
    }

    func test在首爾旁邊的別的城市也不歸首爾的分區() throws {
        var d: TripDraft = seoulDraft(nil)
        d.setCity(try XCTUnwrap(newCity("水原", cc: "KR", lat: 37.2636, lng: 127.0286)))
        var t: Trip = generate(d, defaultSettings())
        var seeds: [Seed] = []
        let p: Place = PLACES[0]
        _ = addPlaced(&t, &seeds, "某間店", kr: "", lat: p.lat, lng: p.lng, c: .shop)
        XCTAssertNil(allItems(t).first?.it.a)
    }

    func test自己加的代號不跟首爾重複() throws {
        let t: Trip = try XCTUnwrap(try tokyoState().trip)
        let all: [String] = ids(t)
        XCTAssertEqual(Set<String>(all).count, TOKYO_STOPS.count, "每一站代號都不一樣")
        XCTAssertTrue(packIds.isDisjoint(with: all))
        for id in all { XCTAssertNil(factOf(id)) }
    }

    func test交通照直線估也不寫地鐵() throws {
        let d: AppState = try tokyoState()
        var t: Trip = try XCTUnwrap(d.trip)
        let day: Int = try XCTUnwrap(allItems(t).first).s.day
        let blind: [Leg?] = dayLegs(t, d.settings, day)
        XCTAssertNil(blind[0], "不知道住哪，不拿市中心充數")
        XCTAssertNil(blind[blind.count - 1])
        XCTAssertNotNil(routeMinutes(t, d.settings, day), "站跟站之間還是算得出來")
        XCTAssertNil(homeSpot(d.settings, t))

        t.staySpot = StaySpot(name: "某飯店", kr: "", lat: 35.6909, lng: 139.7003)
        for l in dayLegs(t, d.settings, day) {
            let one: Leg = try XCTUnwrap(l)
            XCTAssertNil(one.sub)
            XCTAssertFalse(one.mode.contains("地鐵"))
            XCTAssertEqual(one.cost, 0)
            XCTAssertTrue(legText(one).contains("（估）"))
        }
        XCTAssertEqual(homeName(d.settings, t), "住的地方")
        // 送給 AI 之前，住的地方不留位置
        XCTAssertNil(homeSpot(d.settings, tripHidingStay(t, d.settings)))
    }

    func test一站頁_沒填住的地方講要填_填了查不到才講距離不明() throws {
        let d: AppState = try tokyoState()
        var t: Trip = try XCTUnwrap(d.trip)
        let day: Int = try XCTUnwrap(allItems(t).first).s.day
        let first: Found = try XCTUnwrap(dayStops(t, day).first)
        let unknown: String = "從住的地方過去的距離不明，到時候查地圖"
        XCTAssertEqual(stopWays(t, d.settings, first).first?.line, "還沒填住的地方，填了才算得出來")
        XCTAssertEqual(wayUnknownText(t, from: "淺草寺", to: first.it), "從淺草寺過去的距離不明，到時候查地圖")
        var lost: Stop = first.it
        lost.lat = nil
        XCTAssertEqual(wayUnknownText(t, from: nil, to: lost), unknown, "這一站自己沒有位置，填了住處也算不出來")
        t.stayName = "某飯店"
        XCTAssertEqual(stopWays(t, d.settings, first).first?.line, unknown)
        t.staySpot = StaySpot(name: "某飯店", kr: "", lat: 35.6909, lng: 139.7003)
        XCTAssertEqual(stopWays(t, d.settings, first).first?.line.contains("（估）"), true)
    }

    func test花費不標韓元() throws {
        let d: AppState = try tokyoState()
        var t: Trip = try XCTUnwrap(d.trip)
        XCTAssertEqual(spendCurs(t), [.twd])
        XCTAssertNil(addSpend(&t, 1000, "拉麵"))
        XCTAssertNil(t.spend)
        XCTAssertNotNil(addSpend(&t, 300, "拉麵", cur: .twd))
        XCTAssertEqual(spendTotal(t).krw, 0)
        XCTAssertEqual(cost(t, d.settings).rows.map { (r: CostRow) -> String in r.name }, ["吃喝", "機票"])
        XCTAssertNotNil(costGap(t))
    }

    /// 準備的「當地須知」那一列：一句須知都沒有才寫還沒有資料
    func test整趟有沒有須知_看排的那幾站() throws {
        let d: AppState = try tokyoState()
        var t: Trip = try XCTUnwrap(d.trip)
        XCTAssertFalse(tripHasTip(t), "自己加的站沒有須知")
        let x: Found = try XCTUnwrap(allItems(t).first)
        t.slots[x.si].items[x.ii].tip = "帶一點現金"
        XCTAssertTrue(dayHasTip(t, x.s.day))
        XCTAssertTrue(tripHasTip(t))
        XCTAssertTrue(tripHasTip(generate(seoulDraft("seoul"), d.settings)), "首爾一定有")
    }

    /// 行李箱的「看每一條的來源」：至少一條有來源才放
    func test檢查表有沒有來源() {
        func facts(_ list: [CheckItem]) -> [Fact] {
            return list.map { (r: CheckItem) -> Fact in
                Fact(text: r.text, status: r.status, checked: r.checked, source: r.source)
            }
        }
        XCTAssertFalse(facts(CHECKLIST_ANY).contains(where: factHasSource), "別的城市那幾條都還沒有來源")
        XCTAssertTrue(facts(CHECKLIST).contains(where: factHasSource))
        XCTAssertFalse(factHasSource(Fact(text: "x", status: "未核對", checked: "", source: "媒體")))
    }

    func test檢查表提醒沒有韓國的() throws {
        let d: AppState = try tokyoState()
        let t: Trip = try XCTUnwrap(d.trip)
        for r in checklistOf(t) {
            for word in ["K-ETA", "e-Arrival", "韓", "T-money", "Naver", "Kakao", "首爾"] {
                XCTAssertFalse(r.text.contains(word), r.text)
            }
            XCTAssertTrue(checkFollowsTrip(r.id), "打的勾要跟著這趟走")
        }
        let steps: [PrepStep] = prepSteps(t, [:], "2027-04-01")
        XCTAssertFalse(steps.isEmpty)
        XCTAssertFalse(steps.contains { (x: PrepStep) -> Bool in x.id == CARD_ID })
        XCTAssertNil(cardDueLine(t, [:], addDays(t.start, -1)))
        XCTAssertNil(nightHint(t, d.settings, 2, hour: 21))
        XCTAssertNil(festivalLine(t, 1, nil))
        // 2028 年出發的首爾會提醒再查 K-ETA，東京不會
        var late: AppState = d
        late.trip?.start = "2028-03-10"
        XCTAssertTrue(remindersOf(late, "2028-01-01").isEmpty)
    }

    func test時差不動到日期() throws {
        var d: AppState = try tokyoState()
        // 開賣時間是韓國時間換的絕對時刻，別的城市一則都不能有
        d.trip?.slots[1].items[0].b = true
        for id in ["Asia/Tokyo", "America/New_York", "Pacific/Auckland"] {
            let zone: TimeZone = try XCTUnwrap(TimeZone(identifier: id))
            for r in remindersOf(d, "2027-03-01", zone: zone) {
                XCTAssertNil(r.at, "照手機當地的早上九點")
                XCTAssertNil(reminderTime(r)?.timeZone)
            }
        }
        // 手機到了當地，今天就是當地的今天：同一刻紐約還是 12 日、東京已經 13 日
        let here: TimeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
        let moment: Date = Date(timeIntervalSince1970: zoneSeconds("2027-04-13", 60, here))
        var cal: Calendar = Calendar(identifier: .gregorian)
        cal.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        XCTAssertEqual(todayISO(moment, device: cal), "2027-04-12")
        cal.timeZone = here
        XCTAssertEqual(todayISO(moment, device: cal), "2027-04-13")
    }

    /* ---------- 傳旅伴、去過的地方 ---------- */

    func test傳旅伴寫對城市() throws {
        let d: AppState = try tokyoState()
        let t: Trip = try XCTUnwrap(d.trip)
        let p: SharePlan = sharePlan(t, d.settings, made: "2027-04-01", withStay: false)
        XCTAssertTrue(sharePlanText(p).hasPrefix("東京 3 天　"))
        XCTAssertTrue(shareText(t).hasPrefix("東京 3 天　"))
        let html: String = sharePlanHtml(p)
        for word in ["首爾", "地鐵", "lang=\"ko\""] { XCTAssertFalse(html.contains(word), word) }
    }

    func test去過的地方分開列() throws {
        var d: AppState = try tokyoState()
        d.trip?.slots[1].items[0].status = .pulled
        let list: [WorldCountry] = worldOf(d)
        XCTAssertEqual(list.map { (c: WorldCountry) -> String in c.name }, ["日本"])
        XCTAssertEqual(list.first?.cities.first?.info.name, "東京")
        // 東京去過同名的店，不算去過首爾那一間
        let p: Place = PLACES[0]
        let b: Basket = Basket(
            id: "b1", title: "東京", items: [BasketItem(n: p.n, s: p.s, c: p.c)], trip: d.trip)
        XCTAssertTrue(visitedOf([b]).isEmpty)
        XCTAssertEqual(visitedOf([Basket(id: "b2", title: "首爾", items: b.items)]), [p.id: 1])
    }

    func test給AI的習慣不寫明洞() {
        var st: Settings = defaultSettings()
        st.told = ["base", "stay"]
        XCTAssertTrue(settingsSummary(st).hasPrefix("住\(HOTEL[need: st.base].n)一帶；住宿偏好："))
        XCTAssertTrue(settingsSummary(st, pack: false).hasPrefix("住宿偏好："))
    }
}

final class DriverAskTests: XCTestCase {
    func test給司機看的那一句照國家換() {
        func ask(_ cc: String?) -> String? {
            return driverAsk(CityInfo(key: "x", name: "某城", country: "", lat: 1, lng: 1, cc: cc))
        }
        XCTAssertEqual(driverAsk(SEOUL_CITY), "여기로 가 주세요")
        XCTAssertEqual(ask("JP"), "ここまでお願いします")
        XCTAssertEqual(ask("jp"), "ここまでお願いします")
        for cc in ["TW", "HK", "MO", "CN"] { XCTAssertNil(ask(cc), cc) }
        XCTAssertEqual(ask("FR"), "Emmenez-moi ici, s'il vous plaît")
        XCTAssertEqual(ask("TH"), "กรุณาไปส่งที่นี่")
        XCTAssertEqual(ask("SE"), "Please take me here", "沒準備的國家用英文")
        XCTAssertEqual(ask(nil), "Please take me here", "不知道哪一國用英文")
        XCTAssertEqual(driverAsk(NO_CITY), "Please take me here")
    }
}
