import XCTest

/// 開一趟的三步（介面重新規劃片 6，2026-12-24）。app 在 Screens/StartTrip.swift，外框在 Screens/StartSteps.swift，
/// 每一步的欄位在 Components/TripForm.swift。
///   第一步 去哪、哪幾天　第二步 幾點到、住哪、幾個人（先幫忙選好）　第三步 跟誰去、特別想要什麼（都可以跳過）
/// 2026-12-26 選牌和膠囊版退場，每個城市都是這三步。這裡都沒接 AI，首爾按「幫我排」是手機排；叫得到 AI 的在 WholePlanUITests。
/// 選牌選到一半的舊存檔用場景 cards-half、cards-old（App/UITestScenes+Cards.swift）。
/// 找、捲、點和 fillStart、startNext、startBack、tapStartBar、startGo、barAboveTabs 在 SceneShared.swift。
/// 別的檔已經走過的不在這裡重複：
///   第一步沒選日期按下一步 → FirstOpenUITests
///   東京走完三步、選東京再換回首爾 → AnyCityUITests（要帶 -uitest-places）
///   回去改條件落在第一步、想去的不想去的那一格 → SceneStartUITests 18
/// 第一趟（還沒設過平常的我）從空白開；第二趟起用場景 start；下次再來有站的用場景 seoul-start-wanted（App/UITestScenes+Start.swift）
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

    /// 這幾顆都選著。捲到畫面外的也查得到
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
        // 2026-12-30 起旁邊只寫「先幫你選的」：到的那天是今天會先選一早就到，不一定是下午
        XCTAssertTrue(see("arrive-guess").label.contains("先幫你選的"), byId("arrive-guess").label)
        XCTAssertTrue(see("leave-guess").label.contains("先幫你選的"), byId("leave-guess").label)
        XCTAssertTrue(see("people-guess").label.contains("先幫你選的"), byId("people-guess").label)
        XCTAssertTrue(see("base-note").label.contains("先當作住"), byId("base-note").label)
        XCTAssertTrue(byId("start-next").exists, "首爾的第二步後面還有一步")
        XCTAssertFalse(isThere("start-go"), "首爾的第二步還不能排")
        XCTAssertFalse(isThere("who-elders"), "跟誰去在第三步")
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

        // 第三步：跟誰去、這趟特別想要的。沒接 AI，先講會用手機排
        startNext(to: 3)
        XCTAssertTrue(see("start-title").label.contains("跟誰去"), byId("start-title").label)
        XCTAssertTrue(see("start-note").label.contains("現在沒接 AI"), byId("start-note").label)
        for id in ["who-elders", "who-kids", "start-wish"] {
            see(id)
        }
        for id in ["card-keep", "card-grid", "start-skip", "kind-solo", "pace-mid", "lean-local"] {
            XCTAssertFalse(isThere(id), "選牌和膠囊版退場了，不該還有 \(id)")
        }
        XCTAssertFalse(isThere("start-rescued"), "沒有選到一半的牌，不該講放在下次再來")
        XCTAssertFalse(isThere("start-wanted"), "下次再來是空的，不該講會先排")
        XCTAssertFalse(isThere("arrive-am"), "幾點到在第二步")
        XCTAssertFalse(isThere("start-next"), "第三步是最後一步")
        XCTAssertTrue(see("start-go").label.contains("幫我排"), byId("start-go").label)
        barAboveTabs("start-go")
        pause()
        shot("第三步")
        drag(0.5, 0.15)
        pause(0.6)
        shot("第三步-往下捲")

        startGo()
        seePlanned()
        see("planned-card")
        XCTAssertTrue(see("planned-by").label.contains("手機排的"), byId("planned-by").label)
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
        see("start-go")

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
        see("start-go")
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
        let who: [String] = ["who-friends", "who-kids"]
        for id in who {
            tapId(id)
        }
        see("who-kid-age")
        openTab("today")
        openTab("trip")
        seeStartStep(3)
        chosen(who, "切分頁回來")
        see("who-kid-age")
        barAboveTabs("start-go")
        pause()
        shot("切分頁回來-還在第三步")
        // 回上一步再前進，跟誰去也還在；回第一步，日期也還在
        startBack(to: 2)
        startNext(to: 3)
        chosen(who, "回上一步再前進")
        startBack(to: 2)
        startBack(to: 1)
        XCTAssertTrue(see("trip-range").label.contains("共 5 天"), byId("trip-range").label)
    }

    /* ---------- 下次再來的站這趟先排 ---------- */

    func test05下次再來的站第三步講會先排() {
        openScene("seoul-start-wanted")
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
        startGo()
        seePlanned()
        seeText("排進去了", timeout: 10)
        pause()
        shot("下次再來的排進去了")
    }

    /* ---------- 第二趟 ---------- */

    /// 平常的我設過了，第三步還是同一頁，只是跳過就照平常的我
    func test06第二趟第三步照平常的我() {
        openScene("start")
        seeStartStep(1)
        pickDates()
        startNext(to: 2)
        startNext(to: 3)
        see("who-elders")
        see("start-wish")
        XCTAssertTrue(see("start-note").label.contains("平常的我"), byId("start-note").label)
        pause()
        shot("第二趟-第三步")
        startGo()
        seePlanned()
        see("planned-card")
    }

    /* ---------- 選牌選到一半的舊存檔（2026-12-26 選牌退場） ---------- */

    /// 「我」那一頁寫下次再來有幾站
    private func seeLater(_ count: Int, _ when: String, file: StaticString = #filePath, line: UInt = #line) {
        openTab("me")
        let later: String = see("me-row-later", file: file, line: line).label
        XCTAssertTrue(later.contains("\(count) 站"), "\(when)，下次再來不是 \(count) 站：\(later)", file: file, line: line)
    }

    /// 開一趟最上面講牌放到哪了。識別碼和字不一定在同一個元件上，連字一起認
    private func seeRescued(_ count: Int, file: StaticString = #filePath, line: UInt = #line) {
        let rule: NSPredicate = NSPredicate(
            format: "identifier == %@ AND label CONTAINS %@", "start-rescued", "你選的 \(count) 站放在「下次再來」")
        let said: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(said.waitForExistence(timeout: 10), "沒有講選的牌放在下次再來", file: file, line: line)
    }

    /// 更新前留了兩張：兩張都在下次再來，前兩步填的帶進來，重開不會再放一次
    func test09選牌選到一半的舊檔_牌在下次再來() {
        openScene("cards-half")
        seeStartStep(3, timeout: 20)
        seeRescued(2)
        see("who-elders")
        XCTAssertFalse(isThere("card-keep"), "選牌退場了，不該還在選牌")
        see("start-wanted")
        pause()
        shot("舊檔-第三步")

        seeLater(2, "更新之後")
        tapId("me-row-later")
        let rule: NSPredicate = NSPredicate(format: "label CONTAINS %@", "你選牌留下來的")
        let rows: XCUIElementQuery = app.staticTexts.matching(rule)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 10), "下次再來沒有選牌留下來的站")
        XCTAssertEqual(rows.count, 2, "留了兩張，下次再來要有兩站")
        pause()
        shot("舊檔-下次再來")
        goBack()

        // 前兩步填的也帶進來了
        openTab("trip")
        seeStartStep(3)
        startBack(to: 2)
        chosen(["arrive-am", "leave-pm", "base-C", "people-2"], "舊檔帶進來")
        startBack(to: 1)
        XCTAssertTrue(see("city-other").label.contains("首爾"), byId("city-other").label)
        XCTAssertTrue(see("trip-range").label.contains("共 5 天"), byId("trip-range").label)

        // 存檔晚一點才寫，等它寫完再關
        pause(2)
        app.terminate()
        launch(reset: false)
        seeTabBar(timeout: 40)
        seeStartStep(1, timeout: 20)
        XCTAssertFalse(isThere("start-rescued"), "放過了，重開不該再講一次")
        seeLater(2, "重開之後")
    }

    /// 出發日過了的也先救牌：回第一步重選日期
    func test10選牌選到一半_出發日過了_牌也在下次再來() {
        openScene("cards-old")
        seeStartStep(1, timeout: 20)
        seeRescued(2)
        see("start-expired")
        XCTAssertTrue(see("city-other").label.contains("首爾"), byId("city-other").label)
        pause()
        shot("舊檔過期-第一步")
        seeLater(2, "出發日過了")
    }

    /* ---------- 深色、大字 ---------- */

    /// 三步各截一張，第二、三步再往下捲一張。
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
        barAboveTabs("start-go")
        pause()
        shot("\(title)-第三步")
        // 大字時下面那一條很高，從畫面中間開始拖才不會拖到它
        drag(0.5, 0.15)
        pause(0.6)
        shot("\(title)-第三步-往下捲")
        startGo()
        seePlanned()
    }

    func test07深色() {
        walk("深色", ["-uitest-dark"])
    }

    func test08大字() {
        walk("大字", big)
    }
}
