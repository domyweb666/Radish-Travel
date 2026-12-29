// 傳給旅伴的行程檔、大字列印版的測試。最要緊的是私人的東西不能跑進檔案裡。
import XCTest

@testable import RadishCore

/// 一站，私人欄位全部塞滿
private func shareStop(_ id: String, _ name: String, lat: Double? = nil, lng: Double? = nil) -> Stop {
    return Stop(
        id: id, n: name, kr: "", a: nil, s: .S, c: .shop, lat: lat, lng: lng, fee: 76543, tip: "秘密須知",
        status: .kept, swaps: 0, why: "秘密原因", say: "秘密那一句", photos: ["secret-photo.jpg"], mine: true,
        lock: true, link: "https://example.com/secret-stop")
}

/// 三天：第 1 天下午才到，第 2 天（2027-04-13 週二，景福宮休館）排滿，第 3 天整天沒排
private func shareTrip() -> Trip {
    var t: Trip = Trip(start: "2027-04-12", days: 3, arrive: .pm, leave: .eve, people: 2)
    var palace: Stop = shareStop("p0", "景福宮", lat: 37.5796, lng: 126.977)
    palace.kr = "경복궁"
    palace.c = .sight
    palace.mine = nil
    var ai: Stop = shareStop("ai1", "AI 說的咖啡", lat: 37.57, lng: 126.99)
    ai.mine = nil
    ai.ai = true
    // AI 寫的須知會放進檔案，標明是 AI 寫的（2026-12-29）
    ai.tip = "先查今天有沒有開"
    var book: Stop = shareStop("m2", "要訂的餐廳", lat: 37.56, lng: 127.01)
    book.b = true
    t.slots = [
        Slot(day: 1, part: .am, off: true),
        Slot(day: 1, part: .pm, items: [shareStop("m1", "沒有位置的店")]),
        Slot(day: 1, part: .eve),
        Slot(day: 2, part: .am, items: [palace, ai]),
        Slot(day: 2, part: .pm, rest: true),
        Slot(day: 2, part: .eve, items: [book]),
        Slot(day: 3, part: .am),
        Slot(day: 3, part: .pm),
        Slot(day: 3, part: .eve),
    ]
    t.name = "媽媽的首爾"
    t.cover = "secret-cover.jpg"
    t.stayName = "秘密旅館"
    t.staySpot = StaySpot(
        name: "秘密旅館", kr: "서울특별시 비밀로 14", lat: 37.5501, lng: 126.9402, link: "https://example.com/secret-hotel")
    t.flight = 987654
    t.spend = [Spend(id: "s1", krw: 123457, note: "秘密花費", stopId: "p0", stopName: "景福宮")]
    t.rate = 23.4567
    t.wish = "秘密願望"
    t.wishChanges = ["秘密改動"]
    t.pool = ["秘密順路"]
    t.errands = [Errand(id: "e1", who: "秘密朋友", what: "秘密代購", qty: 2, note: "秘密備註", done: false)]
    t.tweaks = [.elder]
    t.id = "secret-trip-id"
    return t
}

private func shareSettings() -> Settings {
    var st: Settings = defaultSettings()
    st.allergy = ["秘密過敏"]
    st.avoid = ["秘密不吃"]
    st.meh = ["秘密不愛"]
    st.tags = ["秘密興趣"]
    st.wish = "秘密其他"
    return st
}

/// 任何情況都不能出現在檔案裡的字
private let SHARE_NEVER: [String] = [
    "秘密須知", "秘密原因", "秘密那一句", "secret-", "76543", "987654", "123457", "秘密花費", "23.4567", "秘密願望",
    "秘密改動", "秘密順路", "秘密朋友", "秘密代購", "秘密備註", "秘密過敏", "秘密不吃", "秘密不愛", "秘密興趣", "秘密其他",
    "example.com", "37.5501", "126.9402",
]

final class ShareTripTests: XCTestCase {
    private func plan(_ t: Trip, stay: Bool = false, checks: [String: Bool] = [:]) -> SharePlan {
        return sharePlan(t, shareSettings(), made: "2026-12-23", withStay: stay, checks: checks)
    }

    /// 兩種檔案全部接在一起
    private func files(_ p: SharePlan) -> String {
        return sharePlanHtml(p) + bigPrintHtml(p).joined()
    }

    private func count(_ s: String, _ piece: String) -> Int {
        return s.components(separatedBy: piece).count - 1
    }

    private func stops(_ d: ShareDay) -> [ShareStop] {
        return d.parts.flatMap { (x: SharePart) -> [ShareStop] in x.stops }
    }

    /* ---------- 私人的東西 ---------- */

    func test私人欄位都不在檔案裡_開關打不打開都一樣() {
        for stay in [false, true] {
            let text: String = files(plan(shareTrip(), stay: stay))
            for word in SHARE_NEVER {
                XCTAssertFalse(text.contains(word), "檔案裡有「\(word)」，開關是 \(stay)")
            }
        }
    }

    func test住的地方_打開開關才有() {
        let off: String = files(plan(shareTrip()))
        XCTAssertFalse(off.contains("秘密旅館"))
        XCTAssertFalse(off.contains("비밀로"))
        XCTAssertTrue(off.contains("從住的地方出發"))
        let p: SharePlan = plan(shareTrip(), stay: true)
        for text in [sharePlanHtml(p), bigPrintHtml(p)[0]] {
            XCTAssertTrue(text.contains("秘密旅館"))
            XCTAssertTrue(text.contains("서울특별시 비밀로 14"))
        }
        XCTAssertTrue(sharePlanHtml(p).contains(">住</text>"), "打開時路線圖要畫住的地方")
        XCTAssertFalse(off.contains(">住</text>"))
    }

    /// 換一家旅館、換一帶，沒打開開關的檔案一個字都不能變：變了就代表推得出住哪
    func test開關關著_住哪裡不影響檔案() {
        let here: Trip = shareTrip()
        var there: Trip = here
        there.base = .G
        there.stayName = "另一家"
        there.staySpot = StaySpot(name: "另一家", kr: "", lat: 37.498, lng: 127.0276, link: nil)
        var none: Trip = here
        none.stayName = nil
        none.staySpot = nil
        XCTAssertEqual(plan(here), plan(there))
        XCTAssertEqual(plan(here), plan(none))
        XCTAssertNotEqual(plan(here, stay: true), plan(there, stay: true))
    }

    /// 住江南要搭新盆唐線，別的站之間都不搭：寫出這條線就等於講了住哪。頭尾兩段的線名、末班都不能出去
    func test開關關著_頭尾兩段的地鐵不寫() {
        var t: Trip = shareTrip()
        t.staySpot = StaySpot(name: "秘密旅館", kr: "", lat: 37.498, lng: 127.0276, link: nil)
        let off: SharePlan = plan(t)
        XCTAssertEqual(stops(off.days[1])[0].way, "從住的地方出發")
        XCTAssertNil(off.days[1].back)
        XCTAssertTrue(stops(off.days[1])[1].way.contains("號線"), "站和站之間照寫")
        for word in ["新盆唐線", "末班", "江南"] {
            XCTAssertFalse(files(off).contains(word), word)
        }
        let on: SharePlan = plan(t, stay: true)
        XCTAssertTrue(stops(on.days[1])[0].way.contains("新盆唐線"), "打開開關就照寫")
        XCTAssertTrue(on.days[1].back?.contains("新盆唐線") == true)
    }

    func test旅館排成一站_開關關著也不寫名字和位置() {
        var t: Trip = shareTrip()
        var hotel: Stop = shareStop("m9", "秘密旅館", lat: 37.5501, lng: 126.9402)
        hotel.kr = "서울특별시 비밀로 14"
        t.slots[3].items.insert(hotel, at: 1)
        let p: SharePlan = plan(t)
        XCTAssertFalse(files(p).contains("秘密旅館"))
        XCTAssertFalse(files(p).contains("비밀로"))
        let day: [ShareStop] = stops(p.days[1])
        XCTAssertEqual(day.map { (s: ShareStop) -> String in s.name }, ["景福宮", "住的地方", "AI 說的咖啡", "要訂的餐廳"])
        XCTAssertNil(day[1].lat)
        XCTAssertEqual(day[1].way, "回住的地方")
        XCTAssertEqual(day[2].way, "從住的地方出發")
        XCTAssertTrue(files(plan(t, stay: true)).contains("秘密旅館"))
    }

    func test沒填住宿_沒有東西可以放() {
        var t: Trip = shareTrip()
        t.staySpot = nil
        XCTAssertEqual(shareStay(t), ShareStay(name: "秘密旅館", kr: "", lat: nil, lng: nil))
        t.stayName = "  "
        XCTAssertNil(shareStay(t))
    }

    /// 名稱改成別家、位置還是舊的：舊飯店的名字和地址不能寫出去
    func test名稱跟位置不是同一家_只放名稱() {
        var t: Trip = shareTrip()
        t.stayName = "新的旅館"
        XCTAssertEqual(shareStay(t), ShareStay(name: "新的旅館", kr: "", lat: nil, lng: nil))
        XCTAssertFalse(files(plan(t, stay: true)).contains("秘密旅館"))
        t.stayName = " 秘密 旅館 "
        XCTAssertEqual(shareStay(t)?.name, "秘密旅館")
    }

    /// 住宿只打了中文名字，那一站是 Apple 地圖的韓文名字
    func test旅館排成一站_名字寫法不同也藏得住() {
        var t: Trip = shareTrip()
        t.stayName = "樂天"
        t.staySpot = nil
        var hotel: Stop = shareStop("m9", "롯데호텔 서울", lat: 37.5654, lng: 126.981)
        hotel.kr = "서울특별시 중구 을지로 30"
        t.slots[3].items.append(hotel)
        let p: SharePlan = plan(t)
        let text: String = files(p) + sharePlanText(p)
        for word in ["롯데", "을지로 30"] { XCTAssertFalse(text.contains(word), word) }
        XCTAssertEqual(stops(p.days[1])[2].name, "住的地方")
    }

    /* ---------- 用文字傳 ---------- */

    func test文字版_私人的東西一樣不放() {
        var t: Trip = shareTrip()
        t.slots[3].items.append(shareStop("m9", "秘密旅館", lat: 37.5501, lng: 126.9402))
        for stay in [false, true] {
            let text: String = sharePlanText(plan(t, stay: stay))
            for word in SHARE_NEVER { XCTAssertFalse(text.contains(word), "\(word)，開關是 \(stay)") }
            XCTAssertEqual(text.contains("秘密旅館"), stay)
            XCTAssertEqual(text.contains("비밀로"), stay)
        }
        XCTAssertTrue(sharePlanText(plan(t)).contains("、住的地方\n"))
    }

    func test文字版_標記和寫法() {
        let text: String = sharePlanText(plan(shareTrip()))
        XCTAssertTrue(text.hasPrefix("首爾 3 天　4/12（一）到 4/14（三）\n"), text)
        XCTAssertTrue(text.contains("第 2 天 4/13（二）\n"), text)
        XCTAssertTrue(text.contains("AI 說的咖啡（AI 加的・未核對）"), text)
        XCTAssertTrue(text.contains("要訂的餐廳（要先訂）"), text)
        XCTAssertTrue(text.contains("（那時候不開）、AI 說的咖啡"), "週二景福宮休館")
        XCTAssertTrue(text.contains("  上午：在路上\n"), text)
        XCTAssertTrue(text.contains("  下午：留白\n"), text)
        XCTAssertTrue(text.contains("  晚上：空的\n"), text)
    }

    func test文字版_幾站看過官方頁_住處不算() {
        var t: Trip = shareTrip()
        for i in t.slots.indices { t.slots[i].items = [] }
        XCTAssertFalse(sharePlanText(plan(t)).contains("官方頁"), "一站都沒有就不講")
        t.slots[1].items = [shareStop("m1", "那家店"), shareStop("m9", "秘密旅館")]
        XCTAssertTrue(sharePlanText(plan(t)).contains("這 1 站都還沒看過官方頁"))
    }

    func test文字版_貼得回來() {
        let r: PasteRead = readPaste(sharePlanText(plan(shareTrip())), start: "2027-04-12", days: 3)
        var got: [String] = []
        for line in r.lines {
            if case .stop(let s) = line, let id = s.place { got.append("\(s.day) \(id)") }
        }
        XCTAssertEqual(got, ["2 p0"])
    }

    /* ---------- 訂好的站自己記的時間 ---------- */

    /// 第 2 天晚上「要訂的餐廳」記了 18:30，下午多一站昌德宮與後苑，記了 9:05
    private func timedTrip() throws -> Trip {
        var t: Trip = shareTrip()
        t.slots[5].items[0].bookAt = "18:30"
        let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.id == "p6" }, "資料包裡沒有 p6")
        var garden: Stop = shareStop("p6", p.n, lat: p.lat, lng: p.lng)
        garden.mine = nil
        garden.bookAt = "9:05"
        t.slots[4].rest = false
        t.slots[4].items = [garden]
        return t
    }

    private let marked: [String: Bool] = [bookKey("m2"): true, bookKey("p6"): true]

    /// 同樣的日期、一站都沒有的一趟，當成旅伴的手機
    private func friendState() -> AppState {
        var t: Trip = shareTrip()
        for i in t.slots.indices {
            t.slots[i].items = []
            t.slots[i].rest = false
        }
        var d: AppState = AppState()
        d.trip = t
        return d
    }

    func test訂的時間_三種都寫_寫明是傳的人記的() throws {
        let p: SharePlan = plan(try timedTrip(), checks: marked)
        let day: [ShareStop] = stops(p.days[1])
        XCTAssertEqual(day.map { (s: ShareStop) -> String? in s.bookAt }, [nil, nil, "9:05", "18:30"])
        XCTAssertTrue(sharePlanHtml(p).contains("訂的時間 18:30，傳的人自己記的"))
        XCTAssertTrue(bigPrintHtml(p)[1].contains("訂的時間 18:30，傳的人自己記的"))
        let text: String = sharePlanText(p)
        XCTAssertTrue(text.contains("要訂的餐廳（要先訂・訂的時間 18:30 是傳的人自己記的）"), text)
    }

    func test訂的時間_沒標訂好或沒填就不寫() throws {
        let timed: Trip = try timedTrip()
        var pulled: Trip = timed
        for si in pulled.slots.indices {
            for ii in pulled.slots[si].items.indices { pulled.slots[si].items[ii].status = .pulled }
        }
        // 沒標訂好、標了但沒填時間、已經去過了
        for p in [plan(timed), plan(shareTrip(), checks: marked), plan(pulled, checks: marked)] {
            let all: String = files(p) + sharePlanText(p)
            for word in ["訂的時間", "18:30", "9:05"] { XCTAssertFalse(all.contains(word), word) }
        }
        XCTAssertTrue(sharePlanText(plan(shareTrip(), checks: marked)).contains("要訂的餐廳（要先訂）"))
    }

    func test訂的時間_藏起來的住處不寫() {
        var t: Trip = shareTrip()
        var hotel: Stop = shareStop("m9", "秘密旅館", lat: 37.5501, lng: 126.9402)
        hotel.b = true
        hotel.bookAt = "15:00"
        t.slots[5].items.append(hotel)
        let on: [String: Bool] = [bookKey("m9"): true]
        let off: SharePlan = plan(t, checks: on)
        XCTAssertFalse((files(off) + sharePlanText(off)).contains("15:00"))
        XCTAssertTrue(sharePlanText(plan(t, stay: true, checks: on)).contains("15:00"))
    }

    /// 舊版 app 靠「要先訂」把整個括號拿掉；有這些分隔的字會把站名切壞
    func test訂的時間_標記舊版讀得過去() {
        let mark: String = shareBookMark("18:30")
        XCTAssertTrue(mark.hasPrefix("（要先訂"))
        XCTAssertFalse(mark.hasSuffix("18:30）"), "時間在最後會被舊版當成那一站的時刻")
        for ch in ["，", ",", "、", "；", ";", "：", "。", "→", "｜"] { XCTAssertFalse(mark.contains(ch), ch) }
    }

    func test訂的時間_傳出去貼回來再傳一次都還在() throws {
        let text: String = sharePlanText(plan(try timedTrip(), checks: marked))
        let r: PasteRead = readPaste(text, start: "2027-04-12", days: 3)
        var d: AppState = friendState()
        let done: [PasteDone] = pasteRun(&d, pasteChosen(r.lines, [:]))
        let dinner: PasteDone = try XCTUnwrap(done.first { (x: PasteDone) -> Bool in x.stop.name == "要訂的餐廳" }, text)
        XCTAssertEqual(dinner.stop.bookAt, "18:30")
        XCTAssertNil(dinner.stop.clock, "訂的時間不接在站名後面")
        XCTAssertEqual(pasteBookLine(dinner), "傳的人自己記的時間 18:30，你標訂好了才會顯示")

        let items: [Stop] = allItems(try XCTUnwrap(d.trip)).map { (x: Found) -> Stop in x.it }
        let mine: Stop = try XCTUnwrap(items.first { (it: Stop) -> Bool in it.n == "要訂的餐廳" })
        let garden: Stop = try XCTUnwrap(items.first { (it: Stop) -> Bool in it.id == "p6" })
        XCTAssertEqual(mine.bookAt, "18:30")
        XCTAssertEqual(garden.bookAt, "9:05")
        XCTAssertNil(bookedAt(mine, d.checks), "不替旅伴標訂好了")
        for it in [mine, garden] { d.checks[bookKey(it.id)] = true }
        XCTAssertEqual(bookedAt(mine, d.checks), "18:30")

        let again: String = sharePlanText(plan(try XCTUnwrap(d.trip), checks: d.checks))
        XCTAssertTrue(again.contains("要訂的餐廳" + shareBookMark("18:30")), again)
        XCTAssertTrue(again.contains(garden.n + shareBookMark("9:05")), again)
    }

    /// 0.12 以前傳的：日期中間是「–」，只有（要先訂）
    func test訂的時間_舊版傳的還讀得到() throws {
        let old: String = """
            首爾 3 天　4/12（一）–4/14（三）

            第 2 天 4/13（二）
              上午：景福宮（那時候不開）
              下午：空的
              晚上：要訂的餐廳（要先訂）、AI 說的咖啡（AI 加的・未核對）
            """
        let r: PasteRead = readPaste(old, start: "2027-04-12", days: 3)
        let got: [PasteStop] = pasteChosen(r.lines, [:]).map { (x: PastePick) -> PasteStop in x.stop }
        XCTAssertEqual(got.map { (s: PasteStop) -> String in s.name }, ["景福宮", "要訂的餐廳", "AI 說的咖啡"])
        XCTAssertTrue(got.allSatisfy { (s: PasteStop) -> Bool in s.bookAt == nil && s.day == 2 })
    }

    func test訂的時間_放不進去的先講() throws {
        let far: String = "首爾 5 天　4/12（一）到 4/16（五）\n\n第 5 天\n  晚上：要訂的餐廳" + shareBookMark("18:30")
        var d: AppState = friendState()
        let late: [PasteDone] = pasteRun(&d, pasteChosen(readPaste(far, start: "2027-04-12", days: 3).lines, [:]))
        XCTAssertEqual(late.map { (x: PasteDone) -> PasteSpot in x.spot }, [.pool])
        XCTAssertEqual(late.compactMap(pasteBookLine), ["傳的人自己記的時間 18:30 不會留，這份清單只記名字"])

        // 本來就有同一站：原本記的時間不動
        var own: AppState = AppState()
        own.trip = try timedTrip()
        own.trip?.slots[5].items[0].bookAt = "20:00"
        let same: String = "第 2 天\n晚上：要訂的餐廳" + shareBookMark("18:30")
        let dup: [PasteDone] = pasteRun(&own, pasteChosen(readPaste(same, start: "2027-04-12", days: 3).lines, [:]))
        XCTAssertEqual(dup.compactMap(pasteBookLine), ["傳的人自己記的時間 18:30 不會放進去，這站照你原本的"])
        XCTAssertEqual(own.trip?.slots[5].items[0].bookAt, "20:00")
    }

    /* ---------- 網頁 ---------- */

    /// 網頁裡每一個地圖連結的網址，照出現的順序。& 還是跳脫過的樣子
    private func links(_ html: String) -> [String] {
        return html.components(separatedBy: "<a href=\"https://").dropFirst().map { (s: String) -> String in
            "https://" + String(s.prefix(while: { (ch: Character) -> Bool in ch != "\"" }))
        }
    }

    /// 除了點了才連的地圖連結，檔案裡不能有任何網址
    func test離線打得開_不載外部的東西() {
        let p: SharePlan = plan(shareTrip(), stay: true)
        let html: String = sharePlanHtml(p)
        XCTAssertFalse(links(html).isEmpty)
        var rest: String = html
        for link in links(html) {
            let ok: Bool = link.hasPrefix("https://map.naver.com/p/search/")
                || link.hasPrefix("https://www.google.com/maps/search/?api=1&amp;query=")
            XCTAssertTrue(ok, link)
            rest = rest.replacingOccurrences(of: "<a href=\"" + link + "\" rel=\"noopener noreferrer\"", with: "<a")
        }
        let text: String = rest + bigPrintHtml(p).joined()
        for word in ["http://", "https://", "src=", "<script", "<link", "url(", "@import"] {
            XCTAssertFalse(text.contains(word), word)
        }
        XCTAssertTrue(text.contains("width=device-width"))
    }

    /* ---------- 地圖連結 ---------- */

    private let naver: String = "https://map.naver.com/p/search/"
    private let google: String = "https://www.google.com/maps/search/?api=1&query="

    func test地圖連結_每一站一個_旁白念得出是哪一站() {
        let p: SharePlan = plan(shareTrip())
        XCTAssertEqual(
            p.days.flatMap(stops).map { (s: ShareStop) -> String? in s.map },
            [
                google + "%E6%B2%92%E6%9C%89%E4%BD%8D%E7%BD%AE%E7%9A%84%E5%BA%97%20%E9%A6%96%E7%88%BE",
                naver + "%EA%B2%BD%EB%B3%B5%EA%B6%81",
                google + "37.570000%2C126.990000",
                google + "37.560000%2C127.010000",
            ])
        let html: String = sharePlanHtml(p)
        XCTAssertEqual(links(html).count, 4)
        XCTAssertEqual(count(html, "rel=\"noopener noreferrer\""), 4)
        XCTAssertTrue(html.contains("aria-label=\"在地圖上看：景福宮\">在地圖上看</a>"))
        XCTAssertTrue(html.contains("要有網路"))
    }

    func test地圖連結_大字版和文字版不放() {
        for stay in [false, true] {
            let p: SharePlan = plan(shareTrip(), stay: stay)
            let text: String = bigPrintHtml(p).joined() + sharePlanText(p)
            for word in ["http", "在地圖上看", "naver", "google"] { XCTAssertFalse(text.contains(word), word) }
        }
    }

    func test地圖連結_一站都沒有就不講要有網路() {
        var t: Trip = shareTrip()
        for i in t.slots.indices { t.slots[i].items = [] }
        let html: String = sharePlanHtml(plan(t))
        XCTAssertTrue(links(html).isEmpty)
        XCTAssertFalse(html.contains("在地圖上看"))
    }

    func test地圖連結_編碼() throws {
        let tokyo: CityInfo = CityInfo(key: "t", name: "東京", country: "日本", lat: 35.68, lng: 139.76, cc: "JP")
        let name: String = "A&B \"茶\" '라떼' カフェ/?#%+=☕️"
        let link: String = try XCTUnwrap(shareMapLink(shareStop("m", name), tokyo))
        let word: String = String(link.dropFirst(google.count))
        XCTAssertTrue(link.hasPrefix(google))
        XCTAssertTrue(word.hasPrefix("A%26B%20%22%E8%8C%B6%22%20%27"), word)
        for ch in ["&", "\"", "'", " ", "/", "?", "#", "+", "="] { XCTAssertFalse(word.contains(ch), ch) }
        XCTAssertTrue(word.unicodeScalars.allSatisfy { (u: Unicode.Scalar) -> Bool in u.isASCII })
        XCTAssertEqual(word.removingPercentEncoding, name + " 東京")
        XCTAssertNotNil(URL(string: link))

        // 韓文名裡的斜線不能變成下一層網址
        var korean: Stop = shareStop("k", "店")
        korean.kr = "카페 A/B"
        XCTAssertEqual(shareMapLink(korean, SEOUL_CITY), naver + "%EC%B9%B4%ED%8E%98%20A%2FB")
        // 不在韓國就不用 Naver；座標不對的當成沒有；名稱裡有城市就不重複；沒名字就沒有連結
        XCTAssertTrue(shareMapLink(korean, tokyo)?.hasPrefix(google) == true)
        XCTAssertEqual(
            shareMapLink(shareStop("m", "X", lat: -33.8568, lng: -70.5), tokyo), google + "-33.856800%2C-70.500000")
        XCTAssertEqual(shareMapLink(shareStop("m", "X", lat: 0, lng: 0), tokyo), google + "X%20%E6%9D%B1%E4%BA%AC")
        XCTAssertEqual(shareMapLink(shareStop("m", "X", lat: Double.nan, lng: 1), tokyo), google + "X%20%E6%9D%B1%E4%BA%AC")
        XCTAssertEqual(shareMapLink(shareStop("m", "東京"), tokyo), google + "%E6%9D%B1%E4%BA%AC")
        XCTAssertNil(shareMapLink(shareStop("m", " "), tokyo))

        // 放進網頁再跳脫一次：網址的 & 和站名的引號都不能把屬性切斷
        var t: Trip = shareTrip()
        t.slots[1].items[0].n = name
        let html: String = sharePlanHtml(plan(t))
        XCTAssertTrue(html.contains("?api=1&amp;query=A%26B%20%22"))
        XCTAssertFalse(html.contains("?api=1&query="))
        XCTAssertTrue(html.contains("aria-label=\"在地圖上看：A&amp;B &quot;茶&quot; &#39;"))
    }

    /// 第 2 天下午放這一站，回它的連結
    private func linkOf(_ it: Stop, in base: Trip, stay: Bool) throws -> String? {
        var t: Trip = base
        t.slots[4].rest = false
        t.slots[4].items = [it]
        let list: [ShareStop] = stops(plan(t, stay: stay).days[1])
        XCTAssertEqual(list.count, 4)
        let made: ShareStop = try XCTUnwrap(list.dropFirst(2).first)
        return made.map
    }

    func test地圖連結_住處排成一站_關著沒有連結() throws {
        let hotel: Stop = shareStop("m9", "秘密旅館", lat: 37.5501, lng: 126.9402)
        // 沒有座標，連結會用名稱找的也一樣
        for it in [hotel, shareStop("m9", "秘密旅館"), shareStop("m9", "某某 Hotel")] {
            XCTAssertNil(try linkOf(it, in: shareTrip(), stay: false), it.n)
            XCTAssertNotNil(try linkOf(it, in: shareTrip(), stay: true), it.n)
        }
        var t: Trip = shareTrip()
        t.slots[4].rest = false
        t.slots[4].items = [hotel]
        let html: String = sharePlanHtml(plan(t))
        XCTAssertEqual(links(html).count, 4, "只少住處那一個")
        for word in ["37.5501", "126.9402", "%E7%A7%98%E5%AF%86"] { XCTAssertFalse(html.contains(word), word) }
    }

    /// 中途換住的每一間都要藏，不只當天那一間
    func test地圖連結_中途換住的每一間_關著沒有連結() throws {
        var t: Trip = shareTrip()
        t.stays = [
            TripStay(
                from: 2, name: "後來那家",
                spot: StaySpot(name: "後來那家", kr: "서울특별시 다른로 7", lat: 37.5301, lng: 127.0502, link: nil))
        ]
        let list: [Stop] = [
            shareStop("m9", "後來那家"),
            shareStop("m9", "看不出來的名字", lat: 37.5301, lng: 127.0502),
            shareStop("m9", "看不出來的名字", lat: 37.5501, lng: 126.9402),
        ]
        for it in list {
            XCTAssertNil(try linkOf(it, in: t, stay: false), it.n)
            XCTAssertNotNil(try linkOf(it, in: t, stay: true), it.n)
        }
    }

    /// 樓下的餐廳名字照寫，但連結等於講了住哪
    func test地圖連結_離住處很近的站_關著沒有連結() throws {
        var near: Stop = shareStop("m9", "樓下的湯飯", lat: 37.5505, lng: 126.9402)
        near.c = .eat
        XCTAssertFalse(stopIsStay(shareTrip(), near))
        XCTAssertNil(try linkOf(near, in: shareTrip(), stay: false))
        XCTAssertNotNil(try linkOf(near, in: shareTrip(), stay: true))
        // 資料包的地點也一樣
        var t: Trip = shareTrip()
        t.staySpot = StaySpot(name: "秘密旅館", kr: "", lat: 37.5796, lng: 126.977, link: nil)
        XCTAssertNil(stops(plan(t).days[1])[0].map, "景福宮就在住處旁邊")
        XCTAssertNotNil(stops(plan(t, stay: true).days[1])[0].map)
        // 差大約五百公尺就照放
        var far: Stop = near
        far.lat = 37.5546
        XCTAssertNotNil(try linkOf(far, in: shareTrip(), stay: false))
    }

    /// 沒有座標，但名字或地址看得出住哪
    func test地圖連結_名字或地址有住處_關著沒有連結() throws {
        var t: Trip = shareTrip()
        t.stayName = "某某 House"
        t.staySpot?.name = "某某 House"
        var inside: Stop = shareStop("m9", "某某 House 咖啡")
        inside.c = .cafe
        var floor: Stop = shareStop("m9", "樓上的酒吧")
        floor.c = .night
        floor.kr = "서울특별시 비밀로 14 2층"
        var other: Stop = shareStop("m9", "別家旅館的自助餐廳")
        other.c = .eat
        for it in [inside, floor, other] {
            XCTAssertFalse(stopIsStay(t, it), it.n)
            XCTAssertNil(try linkOf(it, in: t, stay: false), it.n)
            XCTAssertNotNil(try linkOf(it, in: t, stay: true), it.n)
        }
        // 反過來，住處的地址多寫了幾樓
        t.staySpot?.kr = "서울특별시 비밀로 14 3층"
        floor.kr = "서울특별시 비밀로 14"
        XCTAssertNil(try linkOf(floor, in: t, stay: false))
        var plain: Stop = shareStop("m9", "聖水的咖啡")
        plain.c = .cafe
        XCTAssertNotNil(try linkOf(plain, in: t, stay: false))
    }

    func test使用者打的字不會變成網頁的程式() {
        var t: Trip = shareTrip()
        let bad: String = "<script>alert(1)</script>"
        t.name = bad
        t.stayName = bad
        t.staySpot = nil
        t.slots[1].items[0].n = bad
        t.slots[1].items[0].kr = "<img onerror='x'>"
        let text: String = files(plan(t, stay: true))
        XCTAssertFalse(text.contains("<script"))
        XCTAssertFalse(text.contains("<img"))
        XCTAssertTrue(text.contains("&lt;script&gt;alert(1)&lt;/script&gt;"))
    }

    func test一天一段_時段照寫() {
        let p: SharePlan = plan(shareTrip())
        XCTAssertEqual(p.days.count, 3)
        XCTAssertEqual(p.days[0].parts.map { (x: SharePart) -> String? in x.note }, ["在路上", nil, "空著"])
        XCTAssertEqual(p.days[1].parts.map { (x: SharePart) -> String? in x.note }, [nil, "留白", nil])
        XCTAssertEqual(p.days[2].note, "留白")
        let html: String = sharePlanHtml(p)
        XCTAssertTrue(html.contains("在路上"))
        XCTAssertTrue(html.contains("留白"))
        XCTAssertTrue(html.contains("4/13（二）"))
        XCTAssertTrue(html.contains("2026-12-23 存的，之後改了這份不會跟著變"))
    }

    func test整天在路上() {
        var t: Trip = shareTrip()
        for i in t.slots.indices where t.slots[i].day == 1 {
            t.slots[i].off = true
            t.slots[i].items = []
        }
        XCTAssertEqual(plan(t).days[0].note, "這天都在路上")
    }

    func test要先訂_那天不開_AI加的都有標() throws {
        let p: SharePlan = plan(shareTrip())
        let day: [ShareStop] = stops(p.days[1])
        let why: String = try XCTUnwrap(closedWhy("p0", "2027-04-13"))
        XCTAssertEqual(day[0].shut, "這天休館：\(why)")
        XCTAssertEqual(day[1].ai, "AI 加的・未核對")
        XCTAssertTrue(day[2].book)
        let html: String = sharePlanHtml(p)
        XCTAssertTrue(html.contains(shareEsc(why)))
        XCTAssertTrue(html.contains("AI 加的・未核對"))
        XCTAssertEqual(count(html, ">要先訂<"), 1)
    }

    /// 時間、距離都是算出來的，每一個後面都要有（估）
    func test估的都寫估() {
        for stay in [false, true] {
            let html: String = sharePlanHtml(plan(shareTrip(), stay: stay))
            // 地鐵寫「約 35 分（估）」，其他寫「15 分鐘（估）」
            XCTAssertGreaterThan(count(html, " 分"), 0)
            XCTAssertEqual(count(html, " 分"), count(html, " 分（估）") + count(html, " 分鐘（估）"))
        }
    }

    func test沒有位置的站_距離不亂寫() {
        let p: SharePlan = plan(shareTrip(), stay: true)
        XCTAssertEqual(stops(p.days[0])[0].way, "先到住的地方，再過去・這一段距離不明，到時候查地圖")
        XCTAssertEqual(p.days[0].back, "回住的地方・這一段距離不明，到時候查地圖")
    }

    /* ---------- 大字版 ---------- */

    func test大字版_一天一份_只有那一天() {
        let days: [String] = bigPrintHtml(plan(shareTrip()))
        XCTAssertEqual(days.count, 3)
        XCTAssertTrue(days[0].contains("第 1 天") && !days[0].contains("第 2 天"))
        XCTAssertTrue(days[1].contains("景福宮") && days[1].contains("경복궁"))
        XCTAssertFalse(days[0].contains("景福宮"))
        XCTAssertTrue(days[1].contains("AI 加的・未核對"))
        XCTAssertTrue(days[2].contains("留白"))
        if let addr = factOf("p0")?.addr {
            XCTAssertTrue(days[1].contains(addr), "核對過的韓文地址要在，司機看得懂")
        }
        for d in days {
            XCTAssertFalse(d.contains("<svg"))
            XCTAssertEqual(count(d, "分鐘"), 0, "大字版不放怎麼去")
        }
    }

    func test大字版_字都在20點以上() {
        for piece in bigPrintHtml(plan(shareTrip()))[0].components(separatedBy: "font-size:").dropFirst() {
            let digits: String = String(piece.prefix(while: { (ch: Character) -> Bool in ch.isNumber }))
            XCTAssertGreaterThanOrEqual(Int(digits) ?? 0, 20, String(piece.prefix(10)))
            XCTAssertTrue(piece.dropFirst(digits.count).hasPrefix("pt"), String(piece.prefix(10)))
        }
    }

    /* ---------- 檔名 ---------- */

    func test檔名() {
        XCTAssertEqual(shareFileName("首爾 5 天"), "首爾5天")
        XCTAssertEqual(shareFileName("../媽/爸:的"), "媽爸的")
        XCTAssertEqual(shareFileName(" / "), "行程")
        XCTAssertLessThanOrEqual(shareFileName(String(repeating: "首", count: 300)).utf8.count, 120)
    }
}
