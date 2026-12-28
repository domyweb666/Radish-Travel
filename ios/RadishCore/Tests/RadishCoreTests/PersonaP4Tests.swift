// 2026-12-29 客群模擬 P4：試算表整塊貼、每一站都能標要先訂、自己寫的幾點到和備註。
// 試算表的樣本是計畫控那份 28 站（.claude/tmp/persona/4-計畫控東京.sheet.txt），欄和欄之間是 Tab。
import XCTest

@testable import RadishCore

private let SHEET: String = """
    2027/3 東京六天（自己一個人）
    時間\t地點\t日文\t備註\t訂位
    Day 1\t3/5(五)\t抵達、上野
    14:30\t飯店放行李\t三井ガーデンホテル上野\t\t
    15:30\t阿美橫町\tアメ横商店街\t買堅果、不要超過一小時\t
    17:00\t湯島天神\t湯島天満宮\t梅花季到 3/8\t
    18:30\t鳥椿\t鳥椿 鶯谷朝顔通り店\t親子鍋，現金\t18:30 訂位 1 人
    20:30\t上野酒場\tカドクラ\t站著喝，太累就跳過\t
    Day 2\t3/6(六)\t淺草、藏前
    08:00\t淺草寺\t浅草寺\t早上人少\t
    09:30\t龜十\t亀十\t銅鑼燒，排隊約 30 分鐘\t
    11:00\t合羽橋道具街\tかっぱ橋道具街\t買刀，刻字要等\t
    12:30\t午餐\t駒形どぜう 本店\t泥鰍鍋\t12:30
    14:30\t藏前\t蔵前\t\t
    14:30\tKakimori\tカキモリ\t訂製筆記本，11:00-18:00\t
    16:00\t菊屋橋咖啡\tfrom afar 倉庫01\t\t
    19:00\t晴空塔\t東京スカイツリー\t夜景，票先買好\t19:00 已付
    Day 3\t3/7(日)\t代官山、涉谷
    10:00\t代官山蔦屋書店\t代官山 蔦屋書店\tT-SITE\t
    11:30\t舊朝倉家住宅\t旧朝倉家住宅\t週一休\t
    13:00\t午餐\tとんかつ とんき 目黒本店\t16:00 才開，再確認\t
    15:00\t涉谷 SKY\t渋谷スカイ\t15:20 入場，提前 10 分鐘\t15:20 已付
    17:30\tBar\tBar Ishino Hana\t\t
    19:30\t晚餐\t焼鳥 鳥しき\t吧台\t19:30 訂 1 人
    Day 4\t3/8(一)\t六本木
    10:00\t森美術館\t森美術館\t52F\t
    13:00\t國立新美術館\t国立新美術館\t週二休\t
    18:00\t晚餐\tすし匠 齋藤\t主廚發辦\t18:00 訂 1 人
    Day 5\t3/9(二)\t築地、秋葉原
    07:30\t築地場外市場\t築地場外市場\t玉子燒、海膽\t
    11:00\tteamLab Planets\tチームラボプラネッツ 豊洲\t要脫鞋\t11:00 已付
    14:00\t秋葉原\t秋葉原ラジオ会館\t模型\t
    18:00\t神田藪蕎麥\tかんだやぶそば\t\t
    Day 6\t3/10(三)\t回程
    09:00\t東京車站\t東京駅 グランスタ\t買伴手禮\t
    11:00\t搭 N'EX 去成田\t成田エクスプレス\t14:25 起飛\t
    """

final class PersonaP4Tests: XCTestCase {
    /* ---------- 工具 ---------- */

    /// 沒有資料包的城市
    private let city: CityInfo = CityInfo(
        key: "tokyo-test", name: "東京", country: "日本", lat: 35.68, lng: 139.76, cc: "JP")

    private func read(_ text: String) -> PasteRead {
        return readPaste(text, start: "2027-03-05", days: 6, city: city)
    }

    private func stops(_ r: PasteRead) -> [PasteStop] {
        return r.lines.compactMap { (x: PasteLine) -> PasteStop? in
            if case .stop(let s) = x { return s }
            return nil
        }
    }

    private func own(_ id: String, _ name: String) -> Stop {
        return Stop(id: id, n: name, kr: "", a: nil, s: .S, c: .sight, lat: nil, lng: nil, mine: true)
    }

    private func state(_ items: [Stop]) throws -> AppState {
        var t: Trip = blankTrip(
            TripDraft(city: "seoul", base: .C, start: "2027-03-05", days: 4, arrive: .am, leave: .eve, people: 1))
        let si: Int = try XCTUnwrap(slotAt(t, 2, .am))
        t.slots[si].items = items
        var d: AppState = AppState()
        d.trip = t
        return d
    }

    /* ---------- 貼試算表 ---------- */

    func test試算表整塊貼_28站的時間和店名都對_不用再問() throws {
        let r: PasteRead = read(SHEET)
        let got: [String] = stops(r).map { (s: PasteStop) -> String in
            return "\(s.day) \(s.part?.rawValue ?? "-") \(s.clock ?? "-") \(s.name)"
        }
        XCTAssertEqual(
            got,
            [
                "1 pm 14:30 飯店放行李",
                "1 pm 15:30 阿美橫町",
                "1 pm 17:00 湯島天神",
                "1 eve 18:30 鳥椿",
                "1 eve 20:30 上野酒場",
                "2 am 08:00 淺草寺",
                "2 am 09:30 龜十",
                "2 am 11:00 合羽橋道具街",
                "2 pm 12:30 駒形どぜう 本店",
                "2 pm 14:30 藏前",
                "2 pm 14:30 Kakimori",
                "2 pm 16:00 菊屋橋咖啡",
                "2 eve 19:00 晴空塔",
                "3 am 10:00 代官山蔦屋書店",
                "3 am 11:30 舊朝倉家住宅",
                "3 pm 13:00 とんかつ とんき 目黒本店",
                "3 pm 15:00 涉谷 SKY",
                "3 pm 17:30 Bar Ishino Hana",
                "3 eve 19:30 焼鳥 鳥しき",
                "4 am 10:00 森美術館",
                "4 pm 13:00 國立新美術館",
                "4 eve 18:00 すし匠 齋藤",
                "5 am 07:30 築地場外市場",
                "5 am 11:00 teamLab Planets",
                "5 pm 14:00 秋葉原",
                "5 eve 18:00 神田藪蕎麥",
                "6 am 09:00 東京車站",
                "6 am 11:00 搭 N'EX 去成田",
            ])
        XCTAssertEqual(pasteOpen(r.lines, [:]), [], "標題列、欄名那一列都不用問")
    }

    func test試算表的備註和訂位() throws {
        let all: [PasteStop] = stops(read(SHEET))
        func memo(_ name: String) -> String? {
            return all.first { (s: PasteStop) -> Bool in s.name == name }?.memo
        }
        XCTAssertEqual(memo("龜十"), "亀十・銅鑼燒，排隊約 30 分鐘", "有逗號的備註不能丟")
        XCTAssertEqual(memo("阿美橫町"), "アメ横商店街・買堅果、不要超過一小時")
        XCTAssertEqual(memo("駒形どぜう 本店"), "午餐・泥鰍鍋")
        let booked: [String] = all.compactMap { (s: PasteStop) -> String? in
            return s.bookAt.map { (at: String) -> String in "\(s.name) \(at)" }
        }
        XCTAssertEqual(
            booked,
            [
                "鳥椿 18:30", "駒形どぜう 本店 12:30", "晴空塔 19:00", "涉谷 SKY 15:20", "焼鳥 鳥しき 19:30", "すし匠 齋藤 18:00",
                "teamLab Planets 11:00",
            ])
    }

    func testLINE匯出的還是當成聊天() {
        let text: String = "[LINE] 與小明的聊天記錄\n儲存日期：2027/01/05 10:00\n\n2027/01/05（二）\n08:15\t小明\t第一天 淺草寺\n08:16\t小華\t第二天 上野公園"
        let got: [PasteStop] = stops(read(text))
        XCTAssertTrue(got.contains { (s: PasteStop) -> Bool in s.name == "淺草寺" && s.day == 1 && s.clock == nil })
        XCTAssertTrue(got.contains { (s: PasteStop) -> Bool in s.name == "上野公園" && s.day == 2 })
        XCTAssertFalse(got.contains { (s: PasteStop) -> Bool in s.name == "小明" })
        // 只複製中間幾則、沒有檔頭
        let part: String = "08:15\t小明\t淺草寺\n08:16\t小華\t上野公園\n08:17\t小明\t晴空塔\n08:18\t小華\t築地市場"
        XCTAssertEqual(
            stops(read(part)).map { (s: PasteStop) -> String in s.name }, ["淺草寺", "上野公園", "晴空塔", "築地市場"])
    }

    func test寫了幾點的行_逗號和不要後面當備註() throws {
        let got: [PasteStop] = stops(read("第 2 天\n09:30 龜十，排隊約 30 分鐘\n11:00 合羽橋 不要買太多"))
        XCTAssertEqual(got.map { (s: PasteStop) -> String in s.name }, ["龜十", "合羽橋"])
        XCTAssertEqual(got.map { (s: PasteStop) -> String? in s.memo }, ["排隊約 30 分鐘", "不要買太多"])
    }

    /* ---------- 要先訂 ---------- */

    func test自己加的和資料包的站都能標要先訂() throws {
        let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.b != true })
        var d: AppState = try state([own("m1", "羅浮宮"), planToStop(p, "測試")])
        XCTAssertEqual(bookLeftLine(try XCTUnwrap(d.trip), d.checks, today: "2027-03-05"), NO_BOOKS_LINE)
        for id in ["m1", p.id] { XCTAssertNotNil(setStopNeed(&d, id, true)) }
        let t: Trip = try XCTUnwrap(d.trip)
        XCTAssertEqual(bookPlan(t, d.checks, "2027-03-01").map { (r: BookRow) -> String in r.stop.id }, ["m1", p.id])
        XCTAssertEqual(bookLeftLine(t, d.checks, today: "2027-03-05"), "還沒標訂好 2 站")
        for id in ["m1", p.id] { d.checks[bookKey(id)] = true }
        XCTAssertEqual(bookLeftLine(t, d.checks, today: "2027-03-05"), "要訂的都好了")
        _ = setStopNeed(&d, p.id, false)
        XCTAssertFalse(needsBook(try XCTUnwrap(findItem(try XCTUnwrap(d.trip), p.id)).it))
    }

    /* ---------- 幾點到、備註 ---------- */

    func test移到別的時段時間清掉_備註留著() throws {
        var d: AppState = try state([own("m1", "羅浮宮")])
        XCTAssertNotNil(setStopNote(&d, "m1", clock: "10:00", memo: " 帶學生證 "))
        var t: Trip = try XCTUnwrap(d.trip)
        XCTAssertNil(moveItem(&t, "m1", 2, .am))
        XCTAssertEqual(findItem(t, "m1")?.it.clock, "10:00", "沒有移動就不清")
        XCTAssertNil(moveItem(&t, "m1", 3, .am))
        XCTAssertNil(findItem(t, "m1")?.it.clock)
        XCTAssertEqual(findItem(t, "m1")?.it.memo, "帶學生證")
        XCTAssertEqual(stopClockMinutes("10:00–11:30"), 600)
        XCTAssertEqual(stopClockMinutes("下午2點"), 840)
    }

    func test文字版帶著時間和備註_貼得回來() throws {
        var d: AppState = try state([own("m1", "羅浮宮"), own("m2", "奧賽")])
        _ = setStopNote(&d, "m1", clock: "10:00", memo: "帶學生證，週二休")
        let text: String = sharePlanText(
            sharePlan(try XCTUnwrap(d.trip), d.settings, made: "2027-03-01", withStay: false, withMemo: true))
        let back: PasteRead = readPaste(text, start: "2027-03-05", days: 4)
        let one: PasteStop = try XCTUnwrap(stops(back).first { (s: PasteStop) -> Bool in s.name == "羅浮宮" }, text)
        XCTAssertEqual(one.clock, "10:00")
        XCTAssertEqual(one.memo, "帶學生證，週二休")
    }
}
