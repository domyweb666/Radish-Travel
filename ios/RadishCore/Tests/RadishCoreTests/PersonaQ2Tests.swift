// 客群模擬第二批 Q2：認過敏的字、同行的人、輪椅和懷孕、從哪裡出發、各國資料。
import XCTest

@testable import RadishCore

private func q2Trip(_ cc: String, wish: String? = nil, tweaks: [Tweak]? = nil, lat: Double = 10, lng: Double = 20) -> Trip {
    var d: TripDraft = TripDraft(start: "2027-03-02", days: 3, arrive: .am, leave: .eve, people: 2)
    d.setCity(CityInfo(key: "x-q2", name: "某城", country: "某國", lat: lat, lng: lng, cc: cc))
    d.wish = wish
    d.tweaks = tweaks
    return blankTrip(d)
}

private func q2Ids(_ t: Trip) -> [String] {
    return checklistOf(t).map { (r: CheckItem) -> String in r.id }
}

final class PersonaQ2Tests: XCTestCase {
    override func tearDown() {
        HomeFrom.phone = "TW"
        HomeFrom.picked = nil
        super.tearDown()
    }

    /// 一句話、認出哪幾種、有沒有講到有人過敏
    func testAllergySentences() {
        let list: [(String, [String], Bool)] = [
            ("對花生過敏", ["花生"], true),
            ("3 歲的對花生和蛋嚴重過敏", ["花生", "蛋"], true),
            ("花生，蛋，都過敏", ["花生", "蛋"], true),
            ("海鮮過敏", ["蝦蟹", "貝類", "魚"], true),
            ("對花生過敏，愛吃魚", ["花生"], true),
            ("對花生過敏、蛋可以", ["花生"], true),
            ("對花生過敏、蛋也是", ["花生", "蛋"], true),
            ("花生、蛋過敏", ["花生", "蛋"], true),
            ("小孩花生、蛋過敏", ["花生", "蛋"], true),
            ("愛吃蛋、對花生過敏", ["花生"], true),
            ("愛吃蛋但對花生過敏", ["花生"], true),
            ("有過敏，花生和蛋", ["花生", "蛋"], true),
            ("過敏：花生、蛋", ["花生", "蛋"], true),
            ("不吃蛋，會過敏", ["蛋"], true),
            ("阿妹對蝦蟹敏感", ["蝦蟹"], true),
            ("食物敏感：花生", ["花生"], true),
            ("不能碰花生", ["花生"], true),
            ("蝦、蟹都不能碰", ["蝦蟹"], true),
            ("一個花生過敏、一個孕婦不吃生魚片", ["花生"], true),
            ("寶貝花生過敏", ["花生"], true),
            ("有人過敏，不知道哪一種", [], true),
            ("沒有過敏", [], false),
            ("愛吃蛋。沒有過敏", [], false),
            ("沒有人過敏", [], false),
            ("我們都沒有過敏", [], false),
            ("不過敏", [], false),
            ("喜歡吃海鮮，沒有食物過敏", [], false),
            ("想吃海鮮，沒有人過敏", [], false),
            ("沒有人對花生過敏", [], false),
            ("沒有海鮮過敏", [], false),
            ("沒有花生、蛋過敏", [], false),
            ("喜歡吃海鮮", [], false),
            ("皮膚敏感", [], false),
            ("花粉過敏，愛吃魚", [], false),
            ("沒有什麼不能碰的", [], false),
        ]
        for x in list {
            XCTAssertEqual(Set<String>(allergyWords(in: x.0)), Set<String>(x.1), x.0)
            XCTAssertEqual(saysAllergy(x.0), x.2, x.0)
        }
    }

    func testDiets() {
        XCTAssertEqual(dietWords(in: "兩個吃素、一個孕婦、一個不吃牛"), [.veg, .noBeef, .pregnant])
        XCTAssertEqual(dietWords(in: "沒有人吃素，沒有懷孕，不吃素"), [])
        let t: Trip = q2Trip("JP", wish: "同事有人吃素、一個孕婦")
        XCTAssertEqual(tripDietLine(t), "這趟有人：吃素、懷孕（生食、酒）")
        XCTAssertTrue(tripVeg(t, defaultSettings()))
        XCTAssertNil(tripDietLine(q2Trip("JP")))
    }

    /// 蛋奶選了什麼就送什麼，存檔帶著，四套共用
    func testVegEggsSaved() throws {
        var d: AppState = AppState()
        d.settings.avoid = ["吃素"]
        d.settings.vegEggs = .yes
        XCTAssertTrue(settingsSummary(d.settings).contains("吃素，蛋和奶可以"))
        let back: AppState = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.settings.vegEggs, .yes)
        _ = switchKind(&d, .family)
        XCTAssertEqual(d.settings.vegEggs, .yes)
    }

    /// 坐輪椅記在平常的我；懷孕只跟著下一趟
    func testCardBodyTags() {
        var d: AppState = AppState()
        let shown: TravelPicks = travelPicks(d)
        var p: TravelPicks = shown
        p.tags = [.wheelchair, .pregnant]
        putTravelCard(&d, p, shown: shown)
        XCTAssertEqual(d.settings.body, [.wheelchair])
        XCTAssertTrue(travelPicks(d).tags.contains(.pregnant))
        var t: Trip = q2Trip("JP")
        takeNextTweaks(&d, &t)
        XCTAssertEqual(t.tweaks, [.pregnant])
        XCTAssertEqual(t.planTweaks, [.pregnant])
        XCTAssertNil(d.nextTweaks)
        XCTAssertFalse(travelPicks(d).tags.contains(.pregnant), "下一趟不會再帶著")

        let st: Settings = tripSettings(d.settings, t.tweaks)
        XCTAssertTrue(st.body.contains(.stairs), "坐輪椅的也避開階梯")
        let line: String = settingsSummary(st, pack: false)
        XCTAssertTrue(line.contains("坐輪椅（"), line)
        XCTAssertTrue(line.contains("懷孕（"), line)
        XCTAssertFalse(line.contains("不爬長階梯"), line)
        XCTAssertFalse(settingsSummary(d.settings, pack: false).contains("懷孕"))
        let sent: [String: Any] = serverPlanInput(t, d.settings)
        XCTAssertNil(sent["tweaks"], "後端不認得這一種，整包會被退回")
    }

    func testWheelchairLegHasNoMinutes() {
        var st: Settings = defaultSettings()
        st.body = [.wheelchair]
        let l: Leg? = legRough(GeoPt(lat: 35.0, lng: 139.0), GeoPt(lat: 35.004, lng: 139.0), st)
        XCTAssertEqual(l?.mode, LEG_ROLL)
        XCTAssertFalse(legText(l).contains("分鐘"), legText(l))
    }

    func testBodyCards() {
        for cc in ["KR", "JP", "TH", "VN", "FR", "DE", "IT", "ES", "TW", "CN", "US"] {
            for k in BodyCard.allCases { XCTAssertFalse(bodyCard(k, cc: cc).text.isEmpty, cc) }
        }
        XCTAssertNil(bodyCard(.wheelchair, cc: "US").en)
        XCTAssertNotNil(bodyCard(.pregnant, cc: "TH").en)
    }

    /// 卡片的入口：四種有一種就有，都沒有就沒有
    func testWhoHasCards() {
        let plain: Settings = defaultSettings()
        XCTAssertFalse(tripHasCards(q2Trip("JP"), plain))
        XCTAssertFalse(tripHasCards(nil, plain))
        XCTAssertTrue(tripHasCards(q2Trip("JP", tweaks: [.pregnant]), plain))
        XCTAssertTrue(tripHasCards(q2Trip("JP", wish: "同事有人吃素"), plain))
        var chair: Settings = plain
        chair.body = [.wheelchair]
        XCTAssertTrue(tripHasCards(q2Trip("JP"), chair))
        XCTAssertNil(eatWarnText(q2Trip("JP"), chair), "只有坐輪椅，不講食材")
    }

    /// 司機那一句每一國都有，沒準備的用英文
    func testDriverWheelchair() {
        for cc in ["KR", "JP", "TH", "ID", "MY", "TW", "CN"] {
            XCTAssertNotEqual(driverWheelchair(q2Trip(cc).cityNow), DRIVER_WHEELCHAIR_EN, cc)
        }
        XCTAssertEqual(driverWheelchair(q2Trip("US").cityNow), DRIVER_WHEELCHAIR_EN)
    }

    /* ---------- 從哪裡出發 ---------- */

    func testHongKongToTaiwan() {
        HomeFrom.phone = "HK"
        let ids: [String] = q2Ids(q2Trip("TW"))
        XCTAssertTrue(ids.contains("c3"))
        XCTAssertTrue(ids.contains("c5"))
        XCTAssertTrue(ids.contains("x_twhk"))
        XCTAssertFalse(settingsSummary(defaultSettings()).isEmpty)
        XCTAssertTrue(settingsSummary(defaultSettings()).contains("從香港出發"))
        HomeFrom.picked = "TW"
        XCTAssertFalse(q2Ids(q2Trip("TW")).contains("c3"))
        XCTAssertFalse(settingsSummary(defaultSettings()).contains("出發"))
    }

    func testOtherPassportsSeeNoTaiwanRules() {
        HomeFrom.phone = "MY"
        let jp: [CheckItem] = checklistOf(q2Trip("JP"))
        XCTAssertFalse(jp.contains { (r: CheckItem) -> Bool in r.text.contains("領事事務局") || r.text.contains("台灣") })
        XCTAssertTrue(jp.contains { (r: CheckItem) -> Bool in r.id == "x_entry" })
        XCTAssertFalse(q2Ids(q2Trip("MY")).contains("c3"), "在自己住的地方玩")
        XCTAssertTrue(q2Ids(q2Trip("TW")).contains("x_twac"))
        XCTAssertTrue(entryLinks(q2Trip("JP")).isEmpty)
        let seoul: [CheckItem] = checklistOf(generate(
            TripDraft(start: "2027-03-02", days: 3, arrive: .am, leave: .eve, people: 2), defaultSettings()))
        XCTAssertFalse(seoul.contains { (r: CheckItem) -> Bool in r.text.contains("台灣") })
    }

    /// 選了從哪裡出發：存檔帶著，舊檔沒有這一欄也讀得回來，復原只退這一項
    func testHomeSavedAndUndone() throws {
        var d: AppState = AppState()
        XCTAssertNil(try JSONDecoder().decode(AppState.self, from: Data("{}".utf8)).home)
        d.home = "HK"
        let back: AppState = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.home, "HK")

        var snap: UndoSnap = undoSnap(d, swap: false)
        snap.homeWas = HomeWas(code: d.home)
        d.home = "SG"
        d.settings.allergy = ["蛋"]
        applyUndo(&d, snap)
        XCTAssertEqual(d.home, "HK")
        XCTAssertEqual(d.settings.allergy, ["蛋"], "別的設定不動")

        // 本來沒選過的，退回照手機
        var first: UndoSnap = undoSnap(d, swap: false)
        first.homeWas = HomeWas(code: nil)
        applyUndo(&d, first)
        XCTAssertNil(d.home)

        // 別的步驟退回去，不動從哪裡出發
        let other: UndoSnap = undoSnap(d, swap: false)
        d.home = "MO"
        applyUndo(&d, other)
        XCTAssertEqual(d.home, "MO")
    }

    /* ---------- 各國資料 ---------- */

    /// 來源那一頁列的跟畫面上的一樣：馬來西亞觀光稅、峇里島觀光稅
    func testSourcesCoverTaxes() throws {
        let my: LocalFacts = try XCTUnwrap(localFacts("MY"))
        XCTAssertNotNil(stayTaxLine("MY"))
        XCTAssertTrue(localSources(my).contains { (x: Fact) -> Bool in x.text.contains("觀光稅") })
        let id: LocalFacts = try XCTUnwrap(localFacts("ID"))
        let bali: Trip = q2Trip("ID", lat: -8.5, lng: 115.26)
        XCTAssertTrue(localSources(id, bali).contains { (x: Fact) -> Bool in x.text.contains("峇里島觀光稅") })
        XCTAssertNil(stayTaxLine("JP"), "沒查的不講")
    }

    func testIndonesiaAndBali() {
        XCTAssertEqual(localFacts("ID")?.fire, "113")
        XCTAssertEqual(localFacts("MY")?.fire, "999")
        let bali: [String] = q2Ids(q2Trip("ID", lat: -8.5, lng: 115.26))
        XCTAssertTrue(bali.contains("x_balitax"))
        XCTAssertTrue(bali.contains("x_nyepi"), "3/2 到 3/4，寧靜日 3/8 前後一週內要講")
        XCTAssertFalse(q2Ids(q2Trip("ID", lat: -6.2, lng: 106.8)).contains("x_balitax"))
    }

    /// 選填的不算沒辦完
    func testOptionalNotCounted() {
        let t: Trip = q2Trip("JP")
        var checks: [String: Bool] = [:]
        for r in checklistOf(t) where r.opt != true { checks[r.id] = true }
        XCTAssertNil(checks["x_vjw"])
        XCTAssertEqual(checkLeft(t, checks).todo, 0)
        XCTAssertTrue(prepSteps(t, checks, "2027-02-01").isEmpty)
    }
}
