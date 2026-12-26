// 通用城市審查後修的七條（2026-12-23）。沒有資料的城市用東京、沖繩、斐濟試，首爾照舊的也各看一次。
import XCTest

@testable import RadishCore

private func made(
    _ name: String, _ cc: String, _ lat: Double, _ lng: Double, reach: Double? = nil
) throws -> CityInfo {
    return try XCTUnwrap(newCity(name, cc: cc, country: name, lat: lat, lng: lng, reach: reach))
}

private func tokyo() throws -> CityInfo {
    return try made("東京", "JP", 35.6812, 139.7671)
}

/// 三天的空白行程
private func blank(_ c: CityInfo) -> AppState {
    var draft: TripDraft = TripDraft(start: "2027-04-13", days: 3, arrive: .am, leave: .eve, people: 2)
    draft.setCity(c)
    var d: AppState = AppState()
    d.trip = generate(draft, d.settings)
    d.trip?.id = "own-1"
    return d
}

private func seoul() -> Trip {
    return generate(
        TripDraft(city: "seoul", base: .C, start: "2027-05-04", days: 4, arrive: .am, leave: .pm, people: 2),
        defaultSettings())
}

private func pin(_ n: String, _ lat: Double, _ lng: Double) -> Stop {
    return placedStop(n, kr: "", lat: lat, lng: lng, c: .shop)
}

final class AnyCityFixTests: XCTestCase {
    private var oldKey: String = ""
    private var oldEnd: String = ""
    private var oldBridge: String = ""
    private var oldOne: Bool = false

    override func setUp() {
        super.setUp()
        oldKey = CLAUDE_KEY
        oldEnd = AI_ENDPOINT
        oldBridge = BRIDGE_URL
        oldOne = SERVER_ONE_PROMPT
        CLAUDE_KEY = ""
        AI_ENDPOINT = ""
        BRIDGE_URL = ""
        SERVER_ONE_PROMPT = false
    }

    override func tearDown() {
        CLAUDE_KEY = oldKey
        AI_ENDPOINT = oldEnd
        BRIDGE_URL = oldBridge
        SERVER_ONE_PROMPT = oldOne
        super.tearDown()
    }

    /* ---------- 1. 名字寫了時刻的不動 ---------- */

    func test認得站名裡的時刻() {
        for n in ["晴空塔 10:00", "晴空塔 10:00–11:30", "10:00 晴空塔", "拉麵 下午 2 點", "晴空塔 18：30"] {
            XCTAssertTrue(nameHasClock(n), n)
        }
        for n in ["109 百貨", "澀谷 109", "7-11", "滿 100 點", "3 點水餐廳", "淺草寺", "21 世紀美術館", ""] {
            XCTAssertFalse(nameHasClock(n), n)
        }
    }

    func test名字寫了時刻的站重排不移走() throws {
        var d: AppState = blank(try tokyo())
        var t: Trip = try XCTUnwrap(d.trip)
        var seeds: [Seed] = []
        _ = addPlaced(&t, &seeds, "晴空塔 10:00", kr: "", lat: 35.7101, lng: 139.8107, c: .shop, 2, part: .am)
        _ = addPlaced(&t, &seeds, "109 百貨", kr: "", lat: 35.6595, lng: 139.6987, c: .shop, 2, part: .pm)
        _ = addPlaced(&t, &seeds, "上野公園", kr: "", lat: 35.7156, lng: 139.7745, c: .shop, 2, part: .eve)
        d.trip = t
        let timed: Stop = dayStops(t, 2)[0].it
        XCTAssertEqual(dayHeld(t, 2, [:]), [timed.id])
        for _ in 0..<5 {
            let next: Trip = replanTrip(t, draftOf(t), d.settings, true)
            let at: Slot? = findItem(next, timed.id)?.s
            XCTAssertEqual(at?.day, 2)
            XCTAssertEqual(at?.part, .am)
        }
        _ = replanDay(&d, 2, nil)
        XCTAssertEqual(d.trip.flatMap { (x: Trip) -> Part? in findItem(x, timed.id)?.s.part }, .am)
    }

    func test首爾的站名有時刻照舊不另外擋() throws {
        var t: Trip = seoul()
        let x: Found = try XCTUnwrap(allItems(t).first)
        t.slots[x.si].items[x.ii].n = "某站 10:00"
        XCTAssertFalse(dayHeld(t, x.s.day, [:]).contains(x.it.id))
    }

    /* ---------- 2. 沒變就說沒變 ---------- */

    func test空行程說重排照實回() throws {
        let d: AppState = blank(try tokyo())
        let t: Trip = try XCTUnwrap(d.trip)
        XCTAssertNil(ownRegen(d))
        XCTAssertEqual(ownRegenText(t), OWN_REGEN_EMPTY)
        let out: BrainOut = localBrain("重排", t, nil)
        XCTAssertNotEqual(out.regen, true)
        XCTAssertEqual(out.reply, OWN_REGEN_EMPTY)
    }

    func test全部不能動時重排是沒變() throws {
        var d: AppState = blank(try tokyo())
        var t: Trip = try XCTUnwrap(d.trip)
        var seeds: [Seed] = []
        _ = addPlaced(&t, &seeds, "晴空塔 10:00", kr: "", lat: 35.7101, lng: 139.8107, c: .shop, 3, part: .am)
        d.trip = t
        XCTAssertNil(ownRegen(d))
        XCTAssertEqual(ownRegenText(t), OWN_REGEN_SAME)
        // 沒有寫時刻就會移到第 1 天
        t.slots[dayStops(t, 3)[0].si].items[0].n = "晴空塔"
        d.trip = t
        let next: Trip = try XCTUnwrap(ownRegen(d))
        XCTAssertFalse(sameSpots(t, next))
    }

    func test首爾不走自己的重排() {
        var d: AppState = AppState()
        d.trip = seoul()
        XCTAssertNil(ownRegen(d))
        XCTAssertEqual(d.trip.flatMap { (t: Trip) -> Bool? in localBrain("重排", t, nil).regen }, true)
    }

    /// 走後端、開關還沒開
    func test東京說想輕鬆一點照實說做不到() throws {
        AI_ENDPOINT = "https://radish-ai.domyweb.org"
        var t: Trip = try XCTUnwrap(blank(try tokyo()).trip)
        let out: BrainOut = localBrain("這趟想輕鬆一點", t, nil)
        XCTAssertTrue(out.ops.isEmpty)
        XCTAssertTrue(out.reply.contains(NO_TWEAK_TEXT))
        XCTAssertFalse(out.reply.contains("重排"))
        let op: [String: Any] = ["op": "setTweak", "tweak": "easy", "on": true]
        XCTAssertTrue(splitOps(t, [op] as [Any]).confirm.isEmpty, "做不到就不跳確認卡")
        XCTAssertTrue(opHopeless(t, op))
        var seeds: [Seed] = []
        let r = applyOps(&t, &seeds, [op] as [Any], nil, true)
        XCTAssertTrue(r.changes.isEmpty)
        XCTAssertEqual(r.notes, [NO_TWEAK_TEXT])
        XCTAssertNil(t.tweaks)
        // 空的行程請 AI 直接加站
        let own: String = aiPrompt("幫我排", t, defaultSettings(), [])
        XCTAssertTrue(own.contains("這次就用 add 把站加進去"))
        XCTAssertTrue(own.contains("最前面還有空時段的是第 1 天"))
        XCTAssertTrue(own.contains("還空著的時段有 7 個"))

        let s: Trip = seoul()
        XCTAssertFalse(opHopeless(s, op))
        XCTAssertEqual(splitOps(s, [op] as [Any]).confirm.count, 1)
        XCTAssertTrue(aiPrompt("想輕鬆一點", s, defaultSettings(), []).contains("{\"op\":\"setTweak\""))
    }

    /* ---------- 3. 沖繩、北海道 ---------- */

    func test沖繩到得了石垣島() throws {
        // 地圖沒給半徑、或只算到本島
        for km in [nil, 20, 90] as [Double?] {
            let reach: Double? = cityReachFrom("沖繩", cc: "JP", area: true, regionKm: km)
            let c: CityInfo = try made("沖繩", "JP", 26.2124, 127.6809, reach: reach)
            XCTAssertTrue(inCityReach(c, 24.3448, 124.1572), "石垣島")
            XCTAssertFalse(inCityReach(c, 35.6812, 139.7671), "東京")
            XCTAssertTrue(cityFarText(c).contains("550"))
        }
        let north: Double? = cityReachFrom("北海道", cc: "jp", area: true, regionKm: nil)
        XCTAssertTrue(inCityReach(try made("北海道", "JP", 43.0642, 141.3469, reach: north), 41.7687, 140.7288), "函館")
    }

    func test可到範圍夾在150到700() throws {
        XCTAssertNil(cityReachFrom("京都", cc: "JP", area: false, regionKm: 25))
        XCTAssertNil(cityReachFrom("京都府", cc: "JP", area: true, regionKm: nil))
        XCTAssertNil(cityReachFrom("東京都", cc: "JP", area: true, regionKm: 1_000), "小笠原不算，不然大阪也收")
        XCTAssertNil(cityReachFrom("某地", cc: nil, area: true, regionKm: Double.nan))
        XCTAssertEqual(cityReachFrom("加州", cc: "US", area: true, regionKm: nil), 300)
        XCTAssertEqual(cityReachFrom("加州", cc: "US", area: true, regionKm: 620), 620)
        XCTAssertEqual(cityReachFrom("阿拉斯加", cc: "US", area: true, regionKm: 2_000), 700)
        XCTAssertEqual(cityReachKm(try tokyo()), 150)
        XCTAssertEqual(cityReachKm(try made("某地", "JP", 35, 135, reach: 9_999)), 700)
        XCTAssertEqual(cityReachKm(try made("某地", "JP", 35, 135, reach: 10)), 150)
        XCTAssertEqual(cityReachKm(SEOUL_CITY), LINK_SEOUL_KM)
    }

    func test舊存檔的城市沒有範圍照樣讀得回() throws {
        let raw: String = """
            {"key":"jp-沖繩-26_128","name":"沖繩","country":"日本","lat":26.2,"lng":127.7,"cc":"JP"}
            """
        let c: CityInfo = try JSONDecoder().decode(CityInfo.self, from: Data(raw.utf8))
        XCTAssertNil(c.reach)
        XCTAssertEqual(cityReachKm(c), 150)
    }

    func testAI加站太遠和查不到分開講() throws {
        let c: CityInfo = try tokyo()
        let osaka: [String: Any] = ["n": "大阪城", "kr": "大阪城", "lat": 34.6873, "lng": 135.5259]
        let ghost: [String: Any] = ["n": "沒有這家", "kr": "", "lat": 35.69, "lng": 139.70]
        let ops: [Any] = [osaka, ghost].map { (p: [String: Any]) -> Any in
            return ["op": "add", "day": 2, "part": "pm", "place": p] as [String: Any]
        }
        let plan = vetPlan(ops, city: c)
        XCTAssertEqual(plan.asks.map { (a: VetAsk) -> Bool in a.far }, [true, false])
        var answers: [VetAsk: VetAnswer] = [:]
        for a in plan.asks { answers[a] = VetAnswer.missing }
        let out: BrainOut = vetApply(BrainOut(reply: "加好了", ops: plan.ops), answers, city: c)
        XCTAssertTrue(out.ops.isEmpty)
        XCTAssertTrue(out.reply.contains("「大阪城」看起來離東京超過 150 公里"), out.reply)
        XCTAssertTrue(out.reply.contains("查不到「沒有這家」"), out.reply)
        XCTAssertFalse(out.reply.contains("查不到「大阪城」"), out.reply)
        // 首爾照舊只講查不到
        XCTAssertEqual(vetAsk(osaka)?.far, false)
    }

    /* ---------- 4. 當地文字 ---------- */

    func test反查地址的語言() throws {
        XCTAssertEqual(cityLocale(SEOUL_CITY), "ko_KR")
        let want: [String: String] = ["JP": "ja_JP", "TH": "th_TH", "VN": "vi_VN", "FR": "fr_FR"]
        for (cc, id) in want { XCTAssertEqual(cityLocale(try made("某地", cc, 10, 10)), id) }
        for cc in ["CH", "BE", "SG", "HK", "CA"] { XCTAssertNil(cityLocale(try made("某地", cc, 10, 10)), cc) }
        XCTAssertNil(cityLocale(cityOf("jp-kyoto")))
    }

    func test看得出是當地文字才標當地() throws {
        let cases: [(cc: String, text: String, local: Bool)] = [
            (cc: "JP", text: "東京都新宿区歌舞伎町1丁目", local: true),
            (cc: "JP", text: "スカイツリー", local: true),
            (cc: "JP", text: "淺草寺", local: false),
            (cc: "JP", text: "Tokyo Skytree", local: false),
            (cc: "TH", text: "วัดพระแก้ว", local: true),
            (cc: "TH", text: "大皇宮", local: false),
            (cc: "VN", text: "Nhà thờ Đức Bà", local: true),
            (cc: "FR", text: "12 Rue de Rivoli", local: true),
            (cc: "FR", text: "Eiffel Tower", local: false),
            (cc: "FR", text: "巴黎鐵塔", local: false),
            (cc: "CN", text: "外滩", local: true),
            (cc: "CN", text: "外灘", local: false),
            (cc: "US", text: "350 5th Ave", local: true),
            (cc: "CH", text: "Bahnhofstrasse 1", local: false),
            (cc: "JP", text: "", local: false),
        ]
        for x in cases {
            let c: CityInfo = try made("某地", x.cc, 10, 10)
            XCTAssertEqual(localText(x.text, c), x.local, "\(x.cc) \(x.text)")
            XCTAssertEqual(localNameWord(x.text, c), x.local ? "當地名稱" : "名稱")
            XCTAssertEqual(localAddrWord(x.text, c), x.local ? "當地地址" : "地址")
        }
        // 首爾跟別的城市同一套字
        XCTAssertEqual(localNameWord("경복궁", SEOUL_CITY), "當地名稱")
        XCTAssertEqual(localAddrWord("서울특별시 중구 명동길 14", SEOUL_CITY), "當地地址")
        XCTAssertEqual(localAddrWord("", SEOUL_CITY), "地址")
    }

    /* ---------- 5. 下次再來記住城市 ---------- */

    func test下次再來只排回同一個城市() throws {
        let kyotoCity: CityInfo = try made("京都", "JP", 35.0116, 135.7681)
        var kyoto: Trip = try XCTUnwrap(blank(kyotoCity).trip)
        let osaka: Trip = try XCTUnwrap(blank(try made("大阪", "JP", 34.6937, 135.5023)).trip)
        var seeds: [Seed] = []
        _ = addPlaced(&kyoto, &seeds, "清水寺", kr: "", lat: 34.9949, lng: 135.7850, c: .shop, 2, part: .am)
        _ = seedOut(&kyoto, &seeds, allItems(kyoto)[0].it.id, "測試")
        let seed: Seed = try XCTUnwrap(seeds.first)
        XCTAssertEqual(seed.city, kyotoCity.key)
        XCTAssertTrue(seedFits(seed, kyoto))
        XCTAssertFalse(seedFits(seed, osaka), "四十公里也是別的城市")
        XCTAssertFalse(seedFits(seed, seoul()))
        var other: Trip = osaka
        XCTAssertTrue(restoreSeed(&other, &seeds, seed.id).contains("別的城市"))
        XCTAssertEqual(seeds.count, 1)

        // 只有名字的也看城市；舊檔沒記的照距離
        XCTAssertFalse(seedFits(Seed(id: "a", n: "某店", a: "", why: "", city: kyotoCity.key), osaka))
        let old: Seed = Seed(id: "b", n: "清水寺", a: "", why: "", stop: pin("清水寺", 34.9949, 135.7850))
        XCTAssertTrue(seedFits(old, osaka))
        XCTAssertEqual(try JSONDecoder().decode(Seed.self, from: JSONEncoder().encode(seed)), seed)
        let raw: String = "{\"id\":\"c\",\"n\":\"舊的\",\"a\":\"\",\"why\":\"\"}"
        XCTAssertNil(try JSONDecoder().decode(Seed.self, from: Data(raw.utf8)).city)
    }

    func test首爾收的照舊看距離() {
        let t: Trip = seoul()
        for city in [nil, "seoul"] as [String?] {
            let busan: Seed = Seed(id: "a", n: "海雲台", a: "", why: "", stop: pin("海雲台", 35.1587, 129.1604), city: city)
            let far: Seed = Seed(id: "b", n: "淺草寺", a: "", why: "", stop: pin("淺草寺", 35.7148, 139.7967), city: city)
            XCTAssertTrue(seedFits(busan, t))
            XCTAssertFalse(seedFits(far, t))
        }
    }

    func test不同城市同名的都收得進下次再來() {
        var seeds: [Seed] = []
        _ = keepForLater(&seeds, pin("星巴克", 35, 135), city: "jp-京都-35_136")
        _ = keepForLater(&seeds, pin("星巴克", 34, 135), city: "jp-大阪-35_136")
        XCTAssertEqual(seeds.count, 2)
        _ = keepForLater(&seeds, pin("星巴克", 34, 135), city: "jp-大阪-35_136")
        XCTAssertEqual(seeds.count, 2)
    }

    /* ---------- 6. 空著、留白 ---------- */

    func test傳旅伴空著的不寫留白() throws {
        var t: Trip = try XCTUnwrap(blank(try tokyo()).trip)
        var seeds: [Seed] = []
        _ = addPlaced(&t, &seeds, "淺草寺", kr: "", lat: 35.7148, lng: 139.7967, c: .shop, 2, part: .am)
        t.slots[try XCTUnwrap(slotAt(t, 2, .pm))].rest = true
        let plan: SharePlan = sharePlan(t, defaultSettings(), made: "2027-04-01", withStay: false)
        // 第 1 天上午在路上
        XCTAssertEqual(plan.days[0].parts.map { (x: SharePart) -> String? in x.note }, ["在路上", "空著", "空著"])
        XCTAssertEqual(plan.days[1].parts.map { (x: SharePart) -> String? in x.note }, [nil, "留白", "空著"])

        // 整天都能排、一站都沒有的那天：沒設留白、設一段、三段都設
        var bare: Trip = try XCTUnwrap(blank(try tokyo()).trip)
        func middle() -> ShareDay {
            return sharePlan(bare, defaultSettings(), made: "2027-04-01", withStay: false).days[1]
        }
        XCTAssertEqual(middle().note, "空著")
        bare.slots[try XCTUnwrap(slotAt(bare, 2, .am))].rest = true
        XCTAssertNil(middle().note)
        XCTAssertEqual(middle().parts.map { (x: SharePart) -> String? in x.note }, ["留白", "空著", "空著"])
        for p in PARTS { bare.slots[try XCTUnwrap(slotAt(bare, 2, p))].rest = true }
        XCTAssertEqual(middle().note, "留白")
    }

    func test改到離時間多出來的時段東京空著首爾留白() throws {
        var draft: TripDraft = TripDraft(start: "2027-04-13", days: 3, arrive: .eve, leave: .eve, people: 2)
        draft.setCity(try tokyo())
        var own: Trip = generate(draft, defaultSettings())
        var seeds: [Seed] = []
        _ = reslotEnds(&own, &seeds, arrive: .am, leave: .eve)
        XCTAssertFalse(own.slots[try XCTUnwrap(slotAt(own, 1, .pm))].rest)

        draft = TripDraft(city: "seoul", base: .C, start: "2027-04-13", days: 3, arrive: .eve, leave: .eve, people: 2)
        var pack: Trip = generate(draft, defaultSettings())
        _ = reslotEnds(&pack, &seeds, arrive: .am, leave: .eve)
        XCTAssertTrue(pack.slots[try XCTUnwrap(slotAt(pack, 1, .pm))].rest)
    }

    /* ---------- 7. 跨過經度 180 度 ---------- */

    func test經度展開和收回() {
        XCTAssertEqual(lngUnfold([126.9, 127.1]), [126.9, 127.1])
        XCTAssertEqual(lngUnfold([-10, 20]), [-10, 20])
        XCTAssertEqual(lngUnfold([179, -179]), [179, 181])
        XCTAssertEqual(lngUnfold([]), [])
        XCTAssertEqual(lngWrap(181), -179)
        XCTAssertEqual(lngWrap(-181), 179)
        XCTAssertEqual(lngWrap(126.978), 126.978)
        XCTAssertEqual(lngGap(-179, 179), 2)
    }

    func test地圖框住跨過180度的兩站() throws {
        let pts: [MapDotIn] = [
            MapDotIn(key: "a", num: 1, lat: -17, lng: 179.9), MapDotIn(key: "b", num: 2, lat: -17, lng: -179.7),
        ]
        let fit: MapFit = try XCTUnwrap(
            mapFit(pts, width: 300, height: 300, padLat: 1.4, padLng: 1.4, minSpan: 0.01, top: 0))
        XCTAssertEqual(fit.centerLng, -179.9, accuracy: 0.0001)
        XCTAssertLessThan(fit.spanLng, 1)
        for p in pts {
            XCTAssertGreaterThan(fit.x(p.lng), 0)
            XCTAssertLessThan(fit.x(p.lng), 300)
        }
        XCTAssertLessThan(fit.x(179.9), fit.x(-179.7), "西邊的在左邊")
        let one: [MapDotGroup] = mapDotGroups(pts, latGap: 1, lngGap: 1)
        XCTAssertEqual(one.count, 1)
        XCTAssertEqual(try XCTUnwrap(one.first).lng, -179.9, accuracy: 0.0001)
    }

    func test一般地方的地圖中心逐位不變() throws {
        let pts: [MapDotIn] = [
            MapDotIn(key: "a", num: 1, lat: 37.5340, lng: 126.9940), MapDotIn(key: "b", num: 2, lat: 37.5636, lng: 126.985),
        ]
        let fit: MapFit = try XCTUnwrap(
            mapFit(pts, width: 300, height: 300, padLat: 1.4, padLng: 1.4, minSpan: 0.01, top: 0))
        XCTAssertEqual(fit.centerLng, (126.985 + 126.9940) / 2)
        XCTAssertEqual(fit.x(126.99), 300 / 2 + (126.99 - fit.centerLng) * fit.ptLng)
    }

    func test斐濟重排近的還是排一起() throws {
        var d: AppState = blank(try made("斐濟", "FJ", -16.8, 179.9))
        var t: Trip = try XCTUnwrap(d.trip)
        var seeds: [Seed] = []
        _ = addPlaced(&t, &seeds, "鎖住西", kr: "", lat: -16.8, lng: 179.9, c: .shop, 1, part: .pm)
        _ = addPlaced(&t, &seeds, "鎖住東", kr: "", lat: -16.8, lng: -179.9, c: .shop, 1, part: .eve)
        _ = addPlaced(&t, &seeds, "遠的", kr: "", lat: -16.8, lng: 179.0, c: .shop, 2, part: .am)
        _ = addPlaced(&t, &seeds, "近的", kr: "", lat: -16.8, lng: -179.95, c: .shop, 3, part: .am)
        for x in dayStops(t, 1) { t.slots[x.si].items[x.ii].lock = true }
        d.trip = t
        let next: Trip = replanTrip(t, draftOf(t), d.settings)
        let near: Found? = allItems(next).first { (x: Found) -> Bool in x.it.n == "近的" }
        XCTAssertEqual(near?.s.day, 1)
    }
}
