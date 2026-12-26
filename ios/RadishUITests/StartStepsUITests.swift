import XCTest

/// 開一趟的三步（介面重新規劃片 6，2026-12-24）。app 在 Screens/StartTrip.swift，外框在 Screens/StartSteps.swift，
/// 每一步的欄位在 Components/TripForm.swift。
///   第一步 去哪、哪幾天　第二步 幾點到、住哪、幾個人（先幫忙選好）　第三步 選牌（首爾才有，片 12）
/// 第三步這裡只看走得到、切得走、排得出來；選牌本身（留牌、換三張、格子表、選到一半）在 CardPickUITests。
/// 片 6 的膠囊版（跟誰去、步調、吃）是 START_CARDS 關掉時的退路，只有 test04、test09 帶 -uitest-no-cards 走它。
/// 找、捲、點和 fillStart、startNext、startBack、tapStartBar、skipCards、barAboveTabs 在 SceneShared.swift。
/// 別的檔已經走過的不在這裡重複：
///   第一步沒選日期按下一步 → FirstOpenUITests
///   東京只有兩步、選東京再換回首爾 → AnyCityUITests（要帶 -uitest-places）
///   回去改條件落在第一步、想去的不想去的那一格 → SceneStartUITests 18
/// 第一趟（還沒設過平常的我）從空白開；第二趟起用場景 start；下次再來有站的用場景 start-wanted（App/UITestScenes+Start.swift）
final class StartStepsUITests: SceneUITestCase {
    /// 每條測試的檔名不一樣，流水號相同也不會互蓋
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "StartSteps-" + method
    }

    /// 第三步走膠囊那一版
    private let noCards: [String] = ["-uitest-no-cards"]
    private let big: [String] = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]

    /* ---------- 進法 ---------- */

    /// 從空白開：還沒設過平常的我，是第一趟
    private func openFirst(_ extra: [String] = []) {
        launch(reset: true, extra)
        seeTabBar(timeout: 40)
        seeStartStep(1, timeout: 20)
    }

    /// 第一步選首爾（選過就不動）、點出發日和回來那天：三天後去，共 5 天
    private func pickDates(file: StaticString = #filePath, line: UInt = #line) {
        pickCityIfNone(file: file, line: line)
        tapDay(dayISO(3), file: file, line: line)
        tapDay(dayISO(7), file: file, line: line)
        let picked: Bool = waitUntil(timeout: 5) { self.byId("trip-range").label.contains("共 5 天") }
        XCTAssertTrue(picked, "日期沒選上：\(byId("trip-range").label)", file: file, line: line)
    }

    /// 這幾顆膠囊都選著。捲到畫面外的也查得到
    private func chosen(_ ids: [String], _ when: String, file: StaticString = #filePath, line: UInt = #line) {
        for id in ids {
            XCTAssertTrue(see(id, file: file, line: line).isSelected, "\(when)，\(id) 沒有選著", file: file, line: line)
        }
    }

    /// 排好了：這趟出來了，是 5 天，開一趟釘在下面那一條收掉
    private func seePlanned(file: StaticString = #filePath, line: UInt = #line) {
        see("day-tab-1", timeout: 20, file: file, line: line)
        see("day-tab-5", file: file, line: line)
        XCTAssertFalse(isThere("day-tab-6"), "應該只有 5 天", file: file, line: line)
        let gone: Bool = waitUntil(timeout: 5) { !self.isThere("start-bar") }
        XCTAssertTrue(gone, "排好了，開一趟釘在下面那一條還在", file: file, line: line)
    }

    /* ---------- 三步走完 ---------- */

    func test01首爾三步走完_第一趟() {
        openFirst()
        // 第一步：去哪、哪幾天
        XCTAssertTrue(see("start-title").label.contains("哪幾天"), byId("start-title").label)
        XCTAssertTrue(see("city-other").label.contains("還沒選"), "城市不該有預選：\(byId("city-other").label)")
        XCTAssertFalse(isThere("start-back"), "第一步沒有返回")
        XCTAssertFalse(isThere("start-go"), "第一步不該有幫我排")
        XCTAssertFalse(isThere("start-missing"), "還沒按下一步，不該先講還沒選什麼")
        pickDates()
        XCTAssertTrue(see("city-other").label.contains("首爾"), byId("city-other").label)
        XCTAssertTrue(see("start-note").label.contains("三題"), byId("start-note").label)
        pause()
        shot("第一步-選好日期")

        // 第二步：四題都先給一個答案，幫忙選的旁邊會寫
        startNext(to: 2)
        XCTAssertTrue(see("start-title").label.contains("住哪一帶"), byId("start-title").label)
        see("start-back")
        chosen(["arrive-pm", "leave-pm", "base-none", "people-2"], "第二步先幫忙選的")
        XCTAssertTrue(see("arrive-guess").label.contains("先幫你選下午"), byId("arrive-guess").label)
        XCTAssertTrue(see("leave-guess").label.contains("先幫你選下午"), byId("leave-guess").label)
        XCTAssertTrue(see("people-guess").label.contains("先幫你選的"), byId("people-guess").label)
        XCTAssertTrue(see("base-note").label.contains("先當作住"), byId("base-note").label)
        XCTAssertTrue(byId("start-next").exists, "首爾的第二步後面還有一步")
        XCTAssertFalse(isThere("start-go"), "首爾的第二步還不能排")
        XCTAssertFalse(isThere("card-keep"), "選牌在第三步")
        pause()
        shot("第二步-先幫你選的")
        // 自己點過那一題，旁邊那句就收掉；沒點的那一題還寫著
        tapId("arrive-am")
        let gone: Bool = waitUntil(timeout: 5) { !self.isThere("arrive-guess") }
        XCTAssertTrue(gone, "自己選了幾點到，「先幫你選下午」還在")
        XCTAssertTrue(byId("leave-guess").exists, "幾點走沒動過，「先幫你選下午」不該不見")
        tapId("base-C")
        XCTAssertFalse(isThere("start-missing"), "都有答案，不該講還沒選什麼")
        pause()
        shot("第二步-自己改了兩題")

        // 第三步：選牌的第一輪、還有想去的不想去的。第一趟也不問步調和吃
        startNext(to: 3)
        XCTAssertTrue(see("start-title").label.contains("主要景點"), byId("start-title").label)
        XCTAssertTrue(see("start-aside").label.contains("4 輪"), byId("start-aside").label)
        for id in ["card-info", "card-grid", "start-wish"] {
            see(id)
        }
        for id in ["kind-solo", "pace-mid", "lean-local"] {
            XCTAssertFalse(isThere(id), "選牌版不問 \(id)")
        }
        XCTAssertFalse(isThere("start-settings"), "第一趟不放「先去改平常的我」")
        XCTAssertFalse(isThere("start-wanted"), "下次再來是空的，不該講會先排")
        XCTAssertFalse(isThere("arrive-am"), "幾點到在第二步")
        XCTAssertFalse(isThere("start-next"), "第三步是最後一步")
        XCTAssertFalse(isThere("start-go"), "牌還沒選完，不該先放幫我排")
        for id in ["card-keep", "card-redeal", "start-skip"] {
            barAboveTabs(id)
        }
        pause()
        shot("第三步")
        drag(0.5, 0.15)
        pause(0.6)
        shot("第三步-往下捲")

        skipCards()
        seePlanned()
        see("planned-card")
        // 2026-12-24 片 5：出發前剛排好的首爾停在「整趟」，不是第 1 天
        XCTAssertTrue(byId("day-tab-all").isSelected, "剛排好要停在整趟")
        see("all-day-1")
        XCTAssertFalse(isThere("day-head-1"), "停在整趟，不該還排著第 1 天的清單")
        pause()
        shot("三步走完-排好了")
    }

    /* ---------- 返回、切分頁：選的都還在 ---------- */

    func test02中途返回_選的都還在() {
        openFirst()
        pickDates()
        startNext(to: 2)
        let basics: [String] = ["arrive-eve", "leave-am", "base-D", "people-4"]
        for id in basics {
            tapId(id)
        }
        startNext(to: 3)
        see("card-keep")

        // 按兩次返回：回到第一步，日期還在，也沒有被當成沒選
        startBack(to: 2)
        chosen(basics, "回到第二步")
        startBack(to: 1)
        XCTAssertFalse(isThere("start-back"), "第一步沒有返回")
        let range: String = see("trip-range").label
        XCTAssertTrue(range.contains("共 5 天"), "回到第一步，日期不見了：\(range)")
        XCTAssertFalse(isThere("start-missing"), "日期還在，不該講還沒選")
        pause()
        shot("回到第一步-日期還在")

        // 再前進：到離、住哪、幾個人都還選著，自己選的不寫先幫你選
        startNext(to: 2)
        chosen(basics, "再前進到第二步")
        XCTAssertFalse(isThere("arrive-guess"), "自己選的幾點到，不該寫先幫你選下午")
        XCTAssertFalse(isThere("leave-guess"), "自己選的幾點走，不該寫先幫你選下午")
        XCTAssertFalse(isThere("people-guess"), "自己選的人數，不該寫先幫你選的")
        pause()
        shot("再前進-第二步還選著")
        startNext(to: 3)
        see("card-keep")
    }

    func test03切到別的分頁再回來還在同一步() {
        openScene("start")
        seeStartStep(1)
        pickDates()
        startNext(to: 2)
        tapId("base-G")
        openTab("me")
        openTab("trip")
        seeStartStep(2)
        chosen(["base-G"], "切分頁回來")
        see("start-next")
        pause()
        shot("切分頁回來-還在第二步")

        startNext(to: 3)
        openTab("today")
        openTab("trip")
        seeStartStep(3)
        barAboveTabs("card-keep")
        barAboveTabs("start-skip")
        pause()
        shot("切分頁回來-還在第三步")
        // 回第一步，日期也還在
        startBack(to: 2)
        startBack(to: 1)
        XCTAssertTrue(see("trip-range").label.contains("共 5 天"), byId("trip-range").label)
    }

    /* ---------- 膠囊版（退路） ---------- */

    /// 第一趟：四題都在、選的留著、親子遊帶動人數，最後按「都不選，直接排」
    func test04膠囊版第一趟_選了再按都不選直接排() {
        openFirst(noCards)
        pickDates()
        startNext(to: 2)
        chosen(["people-2"], "第二步先幫忙選的")
        startNext(to: 3)
        XCTAssertTrue(see("start-title").label.contains("想怎麼玩"), byId("start-title").label)
        XCTAssertFalse(isThere("card-keep"), "帶了 -uitest-no-cards，不該是選牌")
        chosen(["pace-mid", "lean-local"], "第一趟沒動過的步調和吃")
        XCTAssertFalse(isThere("kind-note"), "第一趟還沒有哪一套平常的我可以講")
        barAboveTabs("start-go")
        barAboveTabs("start-skip")
        let style: [String] = ["kind-family", "pace-slow", "lean-street"]
        for id in style {
            tapId(id)
        }
        chosen(style, "點了之後")
        XCTAssertTrue(see("kind-people").label.contains("三四個人"), byId("kind-people").label)
        pause()
        shot("膠囊版-選了膠囊")
        // 跟誰去帶動人數：回第二步看得到換了、還是寫先幫你選的；自己點過就不再幫忙選
        startBack(to: 2)
        chosen(["people-4"], "選了親子遊")
        see("people-guess")
        tapId("people-2")
        let gone: Bool = waitUntil(timeout: 5) { !self.isThere("people-guess") }
        XCTAssertTrue(gone, "自己選了人數，「先幫你選的」還在")
        startNext(to: 3)
        chosen(style, "回上一步再前進")
        XCTAssertFalse(isThere("kind-people"), "人數自己選過了，第三步不該還說先幫你選")
        let skip: XCUIElement = see("start-skip")
        XCTAssertTrue(skip.label.contains("都不選"), skip.label)
        tapStartBar("start-skip")
        seePlanned()
        see("planned-card")
    }

    /* ---------- 下次再來的站這趟先排 ---------- */

    func test05下次再來的站第三步講會先排() {
        openScene("start-wanted")
        seeStartStep(1)
        XCTAssertFalse(isThere("start-wanted"), "那一句在第三步，第一步不講")
        pickDates()
        startNext(to: 2)
        XCTAssertFalse(isThere("start-wanted"), "那一句在第三步，第二步不講")
        startNext(to: 3)
        // 識別碼掛在整張卡上，卡裡的字才有 label：連字一起認
        let rule: NSPredicate = NSPredicate(
            format: "identifier == %@ AND label CONTAINS %@", "start-wanted", "國立中央博物館")
        let said: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(said.waitForExistence(timeout: 10), "第三步沒講下次再來的國立中央博物館這趟會先排")
        XCTAssertTrue(said.label.contains("會先排"), said.label)
        pause()
        shot("第三步-下次再來會先排")
        skipCards()
        seePlanned()
        seeText("排進去了", timeout: 10)
        pause()
        shot("下次再來的排進去了")
    }

    /* ---------- 第二趟：照平常的我 ---------- */

    func test06第二趟第三步照平常的我() {
        openScene("start")
        seeStartStep(1)
        pickDates()
        startNext(to: 2)
        startNext(to: 3)
        see("card-keep")
        see("start-wish")
        pause()
        shot("第二趟-第三步")
        // 先去改平常的我：切到「我」；回來還在第三步，發的還是同一手
        let info: String = see("card-info").label
        tapId("start-settings")
        let onMe: Bool = waitUntil(timeout: 8) { self.tabButton("me").isSelected }
        XCTAssertTrue(onMe, "按了先去改平常的我，沒有切到「我」")
        openTab("trip")
        seeStartStep(3)
        XCTAssertEqual(see("card-info").label, info, "什麼都沒改，回來牌不該變")
    }

    /// 膠囊版第二趟：步調和吃不再問，跟誰去下面講照哪一套，按「幫我排」
    func test09膠囊版第二趟_照平常的我幫我排() {
        openScene("start", noCards)
        seeStartStep(1)
        pickDates()
        startNext(to: 2)
        startNext(to: 3)
        XCTAssertFalse(isThere("pace-mid"), "平常的我設過了，不該再問步調")
        XCTAssertFalse(isThere("lean-local"), "平常的我設過了，不該再問吃")
        XCTAssertTrue(see("start-note").label.contains("平常的我"), byId("start-note").label)
        XCTAssertTrue(see("kind-note").label.contains("個人遊"), byId("kind-note").label)
        see("start-settings")
        // 選了還沒設過的那一種：直說先照現在這一套
        tapId("kind-family")
        let told: Bool = waitUntil(timeout: 5) { self.byId("kind-note").label.contains("還沒設過") }
        XCTAssertTrue(told, "親子遊還沒設過，要講先照現在這一套：\(byId("kind-note").label)")
        pause()
        shot("膠囊版-第二趟選了還沒設過的親子遊")
        tapStartBar("start-go")
        seePlanned()
    }

    /* ---------- 深色、大字 ---------- */

    /// 三步各截一張，第二、三步再往下捲一張。選了幾輪之後的樣子在 CardPickUITests
    private func walk(_ title: String, _ extra: [String]) {
        openFirst(extra)
        pause()
        shot("\(title)-第一步")
        pickDates()
        barAboveTabs("start-next")
        pause()
        shot("\(title)-第一步選好日期")
        startNext(to: 2)
        barAboveTabs("start-next")
        pause()
        shot("\(title)-第二步")
        drag(0.68, 0.24)
        pause(0.6)
        shot("\(title)-第二步-往下捲")
        startNext(to: 3)
        for id in ["card-keep", "card-redeal", "start-skip"] {
            barAboveTabs(id)
        }
        pause()
        shot("\(title)-第三步")
        // 大字時下面那一條很高，從畫面中間開始拖才不會拖到它
        drag(0.5, 0.15)
        pause(0.6)
        shot("\(title)-第三步-往下捲")
        skipCards()
        seePlanned()
    }

    func test07深色() {
        walk("深色", ["-uitest-dark"])
    }

    func test08大字() {
        walk("大字", big)
    }
}
