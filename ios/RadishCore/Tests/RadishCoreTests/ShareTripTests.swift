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
    private func plan(_ t: Trip, stay: Bool = false) -> SharePlan {
        return sharePlan(t, shareSettings(), made: "2026-12-23", withStay: stay)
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
        for word in ["新盆唐線", "最後一班", "江南"] {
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
        XCTAssertTrue(text.hasPrefix("首爾 3 天　4/12（一）–4/14（三）\n"), text)
        XCTAssertTrue(text.contains("第 2 天 4/13（二）\n"), text)
        XCTAssertTrue(text.contains("AI 說的咖啡（AI 加的・還沒查過）"), text)
        XCTAssertTrue(text.contains("要訂的餐廳（要先訂）"), text)
        XCTAssertTrue(text.contains("（那時候不開）、AI 說的咖啡"), "週二景福宮休館")
        XCTAssertTrue(text.contains("  上午：在路上\n"), text)
        XCTAssertTrue(text.contains("  下午：留白\n"), text)
        XCTAssertTrue(text.contains("  晚上：空的\n"), text)
    }

    func test文字版_幾站看過官方頁_住處不算() {
        var t: Trip = shareTrip()
        for i in t.slots.indices { t.slots[i].items = [] }
        XCTAssertFalse(sharePlanText(plan(t)).contains("官網"), "一站都沒有就不講")
        t.slots[1].items = [shareStop("m1", "那家店"), shareStop("m9", "秘密旅館")]
        XCTAssertTrue(sharePlanText(plan(t)).contains("這 1 站的資料都還沒查過官網"))
    }

    func test文字版_貼得回來() {
        let r: PasteRead = readPaste(sharePlanText(plan(shareTrip())), start: "2027-04-12", days: 3)
        var got: [String] = []
        for line in r.lines {
            if case .stop(let s) = line, let id = s.place { got.append("\(s.day) \(id)") }
        }
        XCTAssertEqual(got, ["2 p0"])
    }

    /* ---------- 網頁 ---------- */

    func test離線打得開_不載外部的東西() {
        let text: String = files(plan(shareTrip(), stay: true))
        for word in ["http://", "https://", "src=", "<script", "<link", "url(", "@import"] {
            XCTAssertFalse(text.contains(word), word)
        }
        XCTAssertTrue(text.contains("width=device-width"))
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
        XCTAssertTrue(html.contains("2026-12-23 存的。之後再改行程，這份不會跟著變"))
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
        XCTAssertEqual(day[1].ai, "AI 加的・還沒查過")
        XCTAssertTrue(day[2].book)
        let html: String = sharePlanHtml(p)
        XCTAssertTrue(html.contains(shareEsc(why)))
        XCTAssertTrue(html.contains("AI 加的・還沒查過"))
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
        XCTAssertEqual(stops(p.days[0])[0].way, "從住的地方・不知道這一段多遠，到時候查地圖")
        XCTAssertEqual(p.days[0].back, "回住的地方・不知道這一段多遠，到時候查地圖")
    }

    /* ---------- 大字版 ---------- */

    func test大字版_一天一份_只有那一天() {
        let days: [String] = bigPrintHtml(plan(shareTrip()))
        XCTAssertEqual(days.count, 3)
        XCTAssertTrue(days[0].contains("第 1 天") && !days[0].contains("第 2 天"))
        XCTAssertTrue(days[1].contains("景福宮") && days[1].contains("경복궁"))
        XCTAssertFalse(days[0].contains("景福宮"))
        XCTAssertTrue(days[1].contains("AI 加的・還沒查過"))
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
