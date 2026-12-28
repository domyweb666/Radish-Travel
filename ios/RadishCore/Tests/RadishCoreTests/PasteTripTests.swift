// 貼文字行程（PasteTrip.swift）：真實樣子的範例各一份，看拆得對不對、每一行有沒有著落；排進去之後原本的站不動、一次復原。
// 這趟都是 2027-01-15（五）出發五天，第 1 天上午在路上、第 5 天只有上午。SwiftUI 版才有。
import XCTest

@testable import RadishCore

private let CHATGPT: String = """
    當然可以！以下是為你們規劃的 5 天 4 夜首爾行程：

    # 🇰🇷 首爾 5 天 4 夜行程

    ## 🗓️ Day 1｜1/15（五）抵達首爾・明洞

    **下午**
    - 14:00–15:30 **抵達仁川機場**
    - 🚇 交通：搭 AREX 到首爾站（約 43 分鐘，₩11,000）
    - 16:30 **明洞逛街** 🛍️：買美妝、換錢

    **晚上**
    - 18:30–20:00 **明洞餃子**（本店）
    - 💰 餐費：約 12,000 韓元

    ---

    ### 📍 Day 2：古宮與韓屋巡禮
    1. **10:00–11:30｜景福宮 (Gyeongbokgung Palace)** – 穿韓服免費入場，看守門將換崗
    2. **12:00 午餐：土俗村蔘雞湯**
    3. 13:30 → 北村韓屋村 → 益善洞
       - 步行約 15 分鐘
    4. 晚餐：廣藏市場（綠豆煎餅、麻藥飯捲）

    > 小提醒：景福宮每週二休館，記得先查。

    需要我再幫你調整嗎？😊
    """

private let LINE_CHAT: String = """
    第一天先去景福宮，中午吃土俗村，下午北村跟益善洞，晚上廣藏市場
    第二天早上聖水 Onion
    然後首爾林
    記得帶護照喔
    D3 樂天世界 玩整天
    晚上石村湖散步
    第七天 南怡島
    最後一天 明洞買伴手禮
    """

private let ONLY_DATES: String = """
    1/15（五）
    上午 10:30 仁寺洞
    下午2點 國立中央博物館
    1/16（六）
    延南洞咖啡街
    弘大
    望遠市場
    漢江公園吃泡麵
    1/17 (日) 10:00 DDP
    1/17 14:00 某某咖啡
    """

private let MIXED: String = """
    DAY 1 (Fri)
    Morning: Gyeongbokgung Palace
    Lunch at Tosokchon
    2pm Bukchon Hanok Village
    Day 2
    10am N Seoul Tower
    Café Onion Anguk https://maps.app.goo.gl/abc
    聖水選物店
    https://naver.me/xyz
    Day 3-4 自由活動
    週日 江南某烤肉
    """

private let TABLE: String = """
    | 天數 | 上午 | 下午 | 晚上 |
    |---|---|---|---|
    | Day 1 | 景福宮 | 北村 | 廣藏市場 |
    | Day 2 | 聖水洞 | 首爾林 | 自由活動 |
    """

final class PasteTripTests: XCTestCase {
    /* ---------- 工具 ---------- */

    private func read(_ text: String, from: Int = 1) -> PasteRead {
        return readPaste(text, start: "2027-01-15", days: 5, from: from)
    }

    private func stops(_ r: PasteRead) -> [PasteStop] {
        return r.lines.compactMap { (x: PasteLine) -> PasteStop? in
            if case .stop(let s) = x { return s }
            return nil
        }
    }

    private func unsure(_ r: PasteRead) -> [String] {
        return r.lines.compactMap { (x: PasteLine) -> String? in
            if case .unsure(let raw, _, _) = x { return raw }
            return nil
        }
    }

    /// 「2 am 景福宮」這種短寫，比對用
    private func short(_ r: PasteRead) -> [String] {
        return stops(r).map { (s: PasteStop) -> String in
            "\(s.day) \(s.part?.rawValue ?? "-") \(s.place ?? s.name)"
        }
    }

    /// 站都清空的一趟，結果才不會跟著隨機排法變
    private func state() -> AppState {
        var d: AppState = AppState()
        var t: Trip = generate(
            TripDraft(city: "seoul", base: .C, start: "2027-01-15", days: 5, arrive: .am, leave: .pm, people: 2),
            defaultSettings())
        for i in t.slots.indices { t.slots[i].items = [] }
        d.trip = t
        // app 裡每一趟一開就有代號（AppStore.act 會補）。這裡先補，復原前後才能整趟逐欄比
        syncAIUsed(&d)
        return d
    }

    private func put(_ d: inout AppState, _ id: String, _ day: Int, _ part: Part, lock: Bool? = nil) throws {
        var t: Trip = try XCTUnwrap(d.trip)
        let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.id == id }, "資料包裡沒有 \(id)")
        var it: Stop = planToStop(p, "測試")
        it.lock = lock
        let si: Int = try XCTUnwrap(slotAt(t, day, part))
        t.slots[si].items.append(it)
        d.trip = t
    }

    private func names(_ d: AppState, _ day: Int, _ part: Part) throws -> [String] {
        let t: Trip = try XCTUnwrap(d.trip)
        let si: Int = try XCTUnwrap(slotAt(t, day, part))
        return t.slots[si].items.map { (it: Stop) -> String in it.n }
    }

    /* ---------- 每一行都有著落 ---------- */

    func test每個有字的行都在結果裡找得到() {
        for text in [CHATGPT, LINE_CHAT, ONLY_DATES, MIXED, TABLE] {
            let all: String = read(text).lines.map { (x: PasteLine) -> String in pasteText(x) }.joined(separator: "\n")
            for line in text.components(separatedBy: "\n") {
                let one: String = line.trimmingCharacters(in: .whitespaces)
                let words: Bool = one.contains { (c: Character) -> Bool in c.isLetter || c.isNumber }
                if words { XCTAssertTrue(all.contains(one), "這一行不見了：\(one)") }
            }
        }
    }

    /* ---------- 五種寫法 ---------- */

    func testChatGPT的條列() throws {
        let r: PasteRead = read(CHATGPT)
        XCTAssertEqual(
            short(r),
            ["1 pm p10", "1 eve 明洞餃子（本店）", "2 am p0", "2 pm p4a", "2 pm p2", "2 pm p7", "2 eve p9"])
        let palace: PasteStop = try XCTUnwrap(stops(r).first { (s: PasteStop) -> Bool in s.place == "p0" })
        XCTAssertEqual(palace.clock, "10:00–11:30", "時刻要留著")
        let asks: [String] = unsure(r)
        for part in ["仁川機場", "AREX", "餐費", "步行約 15 分鐘", "小提醒", "古宮與韓屋巡禮", "需要我再幫你調整嗎"] {
            XCTAssertTrue(asks.contains { (x: String) -> Bool in x.contains(part) }, "「\(part)」要讓使用者決定")
        }
        XCTAssertTrue(r.notes.isEmpty, "Day 1 就是 1/15，日期對得上")
    }

    func testLINE的流水帳() {
        let r: PasteRead = read(LINE_CHAT)
        XCTAssertEqual(
            short(r),
            [
                "1 - p0", "1 pm p4a", "1 pm p2", "1 pm p7", "1 eve p9", "2 am 聖水 Onion", "2 am p25", "3 - p27",
                "3 eve p29", "7 - p51", "5 - 明洞買伴手禮",
            ])
        XCTAssertEqual(unsure(r), ["記得帶護照喔"])
        XCTAssertEqual(pasteOverLine(r.lines, 5), "這趟只有 5 天。第 7 天的先放順路有空再去。")
    }

    func test接著去的跟前一句的時段_沒講的不猜() {
        XCTAssertEqual(short(read("第二天早上聖水，然後去首爾林")), ["2 am p23", "2 am p25"], "同一行")
        XCTAssertEqual(short(read("第二天早上聖水\n然後首爾林")), ["2 am p23", "2 am p25"], "下一行接著講")
        XCTAssertEqual(short(read("第二天早上聖水\n首爾林")), ["2 am p23", "2 - p25"], "沒說接著去，不假裝知道是上午")
        XCTAssertEqual(short(read("第二天聖水\n然後首爾林")), ["2 - p23", "2 - p25"], "前一句也沒寫時段")
    }

    func test只有日期() {
        let r: PasteRead = read(ONLY_DATES)
        XCTAssertEqual(
            short(r),
            ["1 am p8", "1 pm p44", "2 - p18", "2 - p17", "2 - p19", "2 - 漢江公園吃泡麵", "3 am p39", "3 pm 某某咖啡"])
        XCTAssertEqual(
            stops(r).compactMap { (s: PasteStop) -> String? in s.clock }, ["10:30", "下午2點", "10:00", "14:00"])
        XCTAssertNil(pasteOverLine(r.lines, 5))
    }

    func test中英混雜和連結() throws {
        let r: PasteRead = read(MIXED)
        XCTAssertEqual(
            short(r),
            ["1 am p0", "1 pm p4a", "1 pm p2", "2 am p11", "2 am Café Onion Anguk", "2 am 聖水選物店", "3 - 江南某烤肉"])
        let onion: PasteStop = try XCTUnwrap(stops(r).first { (s: PasteStop) -> Bool in s.name.contains("Onion") })
        XCTAssertEqual(onion.link, "https://maps.app.goo.gl/abc")
        let shop: PasteStop = try XCTUnwrap(stops(r).first { (s: PasteStop) -> Bool in s.name == "聖水選物店" })
        XCTAssertEqual(shop.link, "https://naver.me/xyz", "下一行只有連結，接在上一站")
        XCTAssertEqual(unsure(r), ["Day 3-4 自由活動"], "一次講兩天的不猜")
    }

    func test表格一欄一個時段() {
        let r: PasteRead = read(TABLE)
        XCTAssertEqual(short(r), ["1 am p0", "1 pm p2", "1 eve p9", "2 am p23", "2 pm p25"])
        XCTAssertEqual(unsure(r), ["自由活動"])
    }

    /* ---------- 零碎的寫法 ---------- */

    func test時刻換成時段() {
        let cases: [(String, Part)] = [
            ("14:30 某某咖啡", .pm), ("9:00 某某咖啡", .am), ("2:00 某某咖啡", .pm), ("晚上7點半 某某咖啡", .eve),
            ("中午 12:00 某某咖啡", .pm), ("7pm 某某咖啡", .eve), ("某某咖啡 18:00", .eve), ("１０：３０ 某某咖啡", .am),
        ]
        for (text, part) in cases {
            let list: [PasteStop] = stops(read(text))
            XCTAssertEqual(list.count, 1, text)
            XCTAssertEqual(list.first?.name, "某某咖啡", text)
            XCTAssertEqual(list.first?.part, part, text)
            XCTAssertNotNil(list.first?.clock, text)
        }
    }

    func test頓號不亂拆_箭頭才拆() {
        XCTAssertEqual(short(read("廣藏市場、綠豆煎餅")), ["1 - 廣藏市場、綠豆煎餅"])
        XCTAssertEqual(short(read("景福宮、北村、益善洞")), ["1 - p0", "1 - p2", "1 - p7"], "每一個都認得才拆")
        XCTAssertEqual(short(read("景福宮 → 某某咖啡 → 益善洞")), ["1 - p0", "1 - 某某咖啡", "1 - p7"])
    }

    func test不是地點的不當成站() {
        for text in ["₩5,000", "地鐵 3 號線 → 安國站", "週二休館", "入住飯店", "D-7 買票", "第一天的飯店在明洞", "住宿：明洞 L7"] {
            XCTAssertTrue(stops(read(text)).isEmpty, "「\(text)」不是一站")
            XCTAssertEqual(unsure(read(text)), [text])
        }
    }

    func test沒寫第幾天的從打開的那天開始() {
        XCTAssertEqual(short(read("景福宮\n北村", from: 3)), ["3 - p0", "3 - p2"])
    }

    func test日期整份對不上先照順序放並且講() {
        let r: PasteRead = read("3/1 景福宮\n3/2 明洞")
        XCTAssertEqual(short(r), ["1 - p0", "2 - p10"])
        XCTAssertEqual(r.notes.count, 1)
        XCTAssertTrue(r.notes.first?.contains("日期對不上") == true)
        let clash: PasteRead = read("Day 1 1/17 景福宮")
        XCTAssertEqual(short(clash), ["1 - p0"], "第幾天和日期兜不起來，照第幾天")
        XCTAssertEqual(clash.notes.count, 1)
    }

    func test自己用文字傳出來的貼得回來() throws {
        var d: AppState = state()
        try put(&d, "p0", 2, .am)
        try put(&d, "p2", 2, .am)
        try put(&d, "p11", 3, .eve)
        let r: PasteRead = read(shareText(try XCTUnwrap(d.trip)))
        XCTAssertEqual(short(r), ["2 am p0", "2 am p2", "3 eve p11"])
    }

    func test太長() {
        XCTAssertFalse(pasteTooLong(CHATGPT))
        XCTAssertTrue(pasteTooLong(Array(repeating: "景福宮", count: PASTE_LINES_MAX + 1).joined(separator: "\n")))
        XCTAssertTrue(pasteTooLong(String(repeating: "長", count: PASTE_CHARS_MAX + 1)))
    }

    func test常見叫法的代號都還在() {
        let ids: Set<String> = Set<String>(PLACES.map { (p: Place) -> String in p.id })
        for id in PASTE_ALIAS.keys { XCTAssertTrue(ids.contains(id), "資料包沒有 \(id)") }
    }

    /* ---------- 使用者決定、排進去 ---------- */

    func test看不懂的要選完_選當成一站才加() throws {
        let r: PasteRead = read("第 2 天\n景福宮\n記得去阿姨說的店\n交通：地鐵")
        XCTAssertEqual(pasteOpen(r.lines, [:]), [2, 3])
        let picks: [Int: Bool] = [2: true, 3: false]
        XCTAssertTrue(pasteOpen(r.lines, picks).isEmpty)
        var d: AppState = state()
        let said: String? = applyPaste(&d, pasteChosen(r.lines, picks))
        XCTAssertEqual(said, "加了 2 站。")
        let all: [String] = allItems(try XCTUnwrap(d.trip)).map { (x: Found) -> String in x.it.n }
        XCTAssertTrue(all.contains("記得去阿姨說的店"))
        XCTAssertTrue(pasteChosen(r.lines, [1: false, 2: false, 3: false]).isEmpty, "讀懂的也可以不要")
    }

    func test原本排的不動_重複的不加_超過的放順路_一次復原() throws {
        var d: AppState = state()
        try put(&d, "p9", 3, .pm, lock: true)
        let before: AppState = d
        let r: PasteRead = read("第 2 天\n上午 10:00 景福宮\n下午 廣藏市場\n下午 某某咖啡\n第 6 天\n北村\n第 7 天\n南怡島")
        XCTAssertEqual(pasteOverLine(r.lines, 5), "這份有 7 天，這趟只有 5 天。第 6、7 天的先放順路有空再去。")
        let said: String? = applyPaste(&d, pasteChosen(r.lines, [:]))
        XCTAssertEqual(said, "加了 2 站，2 站放進順路有空再去，1 站本來就有，沒有重複加。")
        XCTAssertEqual(try names(d, 2, .am), ["景福宮"])
        XCTAssertEqual(findItem(try XCTUnwrap(d.trip), "p0")?.it.clock, "10:00", "時刻另外記，不黏在站名後面")
        XCTAssertEqual(try names(d, 2, .pm), ["某某咖啡"])
        XCTAssertEqual(d.trip?.pool, ["北村韓屋村", "南怡島"])
        let kept: Found = try XCTUnwrap(findItem(try XCTUnwrap(d.trip), "p9"))
        XCTAssertEqual(kept.s.day, 3)
        XCTAssertEqual(kept.it.lock, true, "鎖住的還是鎖住的")
        _ = applyUndo(&d, undoSnap(before, swap: false))
        XCTAssertEqual(d.trip, before.trip, "一次復原整包退掉")
    }

    func test在路上的時段改排同一天別的時段並且講() throws {
        var d: AppState = state()
        let done: [PasteDone] = pasteRun(&d, pasteChosen(read("第 1 天\n上午 某某咖啡").lines, [:]))
        XCTAssertEqual(done.count, 1)
        XCTAssertEqual(done.first?.spot, PasteSpot.slot(day: 1, part: .pm))
        XCTAssertEqual(done.first?.note, "上午你在路上，改排下午")
    }

    func test沒寫時段的照順序分() throws {
        var d: AppState = state()
        _ = applyPaste(&d, pasteChosen(read("Day 2 景福宮 → 北村 → 益善洞 → 某某咖啡").lines, [:]))
        XCTAssertEqual(try names(d, 2, .am), ["景福宮", "北村韓屋村"])
        XCTAssertEqual(try names(d, 2, .pm), ["益善洞韓屋巷"])
        XCTAssertEqual(try names(d, 2, .eve), ["某某咖啡"])
    }

    func test旅途中過了的天不塞到別天() throws {
        var d: AppState = state()
        let now: TripNow = TripNow(day: 3, part: .pm, clock: "14:00")
        let said: String? = applyPaste(&d, pasteChosen(read("第 2 天\n某某咖啡\n第 3 天\n景福宮").lines, [:]), now)
        XCTAssertEqual(said, "加了 1 站，1 站放進順路有空再去。")
        XCTAssertEqual(d.trip?.pool, ["某某咖啡"])
        XCTAssertEqual(try names(d, 3, .pm), ["景福宮"])
    }

    func test貼進來的站重排那天不會被換掉() throws {
        var d: AppState = state()
        _ = applyPaste(&d, pasteChosen(read("第 2 天\n上午 10:00 景福宮\n下午 某某咖啡").lines, [:]))
        XCTAssertEqual(dayHeld(try XCTUnwrap(d.trip), 2, [:]).count, 2)
    }

    func testLookupNameDropsClock() {
        XCTAssertEqual(pasteLookupName("景福宮 10:00–11:30"), "景福宮")
        XCTAssertEqual(pasteLookupName("Cafe Onion 下午2點"), "Cafe Onion")
        XCTAssertEqual(pasteLookupName("廣藏市場"), "廣藏市場")
    }
}
