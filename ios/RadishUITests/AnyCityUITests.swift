import XCTest

/// 任何城市都能開一趟（2026-12-23，docs/通用城市-2026-12-23/01-實作分工.md 第 6 節）。
/// 選城市和加站都帶 -uitest-places：城市固定回東京，加一站在東京那趟給「測試拉麵店」，不打網路。
/// 場景 tokyo、tokyo-day、tokyo-seoul 在 App/UITestScenes+City.swift。找、捲、點在 SceneShared.swift。
/// 規則（重排一站都不少、首爾的地點排不進去）在 RadishCoreTests/AnyCityTests.swift，這裡走畫面
final class AnyCityUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "AnyCity-" + method
    }

    private let places: [String] = ["-uitest-places"]
    private let big: [String] = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
    /// 只有首爾那趟才會出現的字
    private let seoulWords: [String] = [
        "Naver", "₩", "K-ETA", "入境卡", "地鐵", "住哪一帶", "明洞", "韓", "首爾",
    ]

    /* ---------- 日期 ---------- */

    /// 今天往後第幾天的 'YYYY-MM-DD'（西元、模擬器當地時區）
    private func dayISO(_ offset: Int) -> String {
        var cal: Calendar = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone.current
        let date: Date = cal.date(byAdding: .day, value: offset, to: Date()) ?? Date()
        let formatter: DateFormatter = DateFormatter()
        formatter.calendar = cal
        formatter.timeZone = TimeZone.current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// 月曆上點某一天，不在這個月就往後翻一頁
    private func tapDay(_ iso: String, inSheet: Bool = false) {
        if !has("cal-\(iso)", 3) {
            tapId("cal-next", inSheet: inSheet)
        }
        tapId("cal-\(iso)", inSheet: inSheet)
    }

    /* ---------- 選東京 ---------- */

    private func pickTokyo(shots: Bool) {
        tapId("city-other")
        see("city-search")
        let field: XCUIElement = fieldById("city-search")
        if shots { shot("去哪個城市-空的") }
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "點了搜尋框，鍵盤沒有出來")
        field.typeText("東京")
        if !has("city-row-0", 5) {
            // 中文打不進去就改打英文
            fieldById("city-search").typeText("Tokyo")
        }
        let row: XCUIElement = see("city-row-0")
        XCTAssertTrue(row.label.contains("東京"), row.label)
        XCTAssertTrue(row.label.contains("日本"), "第二行要寫國家：\(row.label)")
        if shots { shot("去哪個城市-找到東京") }
        row.tap()
        let closed: Bool = waitUntil(timeout: 10) { !self.byId("city-search").exists }
        XCTAssertTrue(closed, "選了城市，搜尋的半頁沒有收掉")
        let note: XCUIElement = see("city-note")
        XCTAssertTrue(note.label.contains("還沒有整理好的資料"), note.label)
        XCTAssertTrue(see("city-other").label.contains("東京"), "那一顆要換成選到的城市")
    }

    /* ---------- 看站 ---------- */

    private func stopRows(_ title: String) -> XCUIElementQuery {
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-", title)
        return app.descendants(matching: .any).matching(rule)
    }

    private func hasStop(_ title: String, _ seconds: TimeInterval = 5) -> Bool {
        return stopRows(title).firstMatch.waitForExistence(timeout: seconds)
    }

    /// 這一天由上到下是哪幾站。names 是要認的名字
    private func order(_ names: [String]) -> [String] {
        let all: XCUIElementQuery = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-"))
        var out: [String] = []
        for row in all.allElementsBoundByIndex {
            let label: String = row.label
            guard let hit = names.first(where: { (n: String) -> Bool in label.contains(n) }) else { continue }
            if !out.contains(hit) { out.append(hit) }
        }
        return out
    }

    private func openMore() {
        toTop()
        see("open-more").tap()
        see("more-add")
    }

    private func closeSheet(_ id: String) {
        tapButton("關閉")
        let closed: Bool = waitUntil(timeout: 10) { !self.byId(id).exists }
        XCTAssertTrue(closed, "按了關閉，半頁沒有收掉")
    }

    /* ---------- 沒有首爾的字 ---------- */

    private func noSeoul(_ page: String, file: StaticString = #filePath, line: UInt = #line) {
        let rules: [NSPredicate] = seoulWords.map { (w: String) -> NSPredicate in
            return NSPredicate(format: "label CONTAINS %@", w)
        }
        let rule: NSCompoundPredicate = NSCompoundPredicate(orPredicateWithSubpredicates: rules)
        let hit: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        if hit.exists {
            XCTFail("東京那趟的\(page)有首爾才有的字：\(hit.label)", file: file, line: line)
        }
    }

    /// 看一頁：截圖、找字，往下捲幾次再看
    private func scan(_ page: String, drags: Int = 0, file: StaticString = #filePath, line: UInt = #line) {
        pause()
        shot(page)
        noSeoul(page, file: file, line: line)
        for index in 0..<drags {
            drag(0.68, 0.24)
            shot("\(page)-往下捲\(index + 1)")
            noSeoul(page, file: file, line: line)
        }
    }

    /* ---------- 首爾照舊 ---------- */

    func test01不碰城市直接開首爾() {
        openScene("start")
        XCTAssertTrue(see("city-other").label.contains("其他城市"))
        XCTAssertFalse(byId("city-note").exists, "首爾不該說沒有資料")
        pause()
        shot("開一趟-沒動過就是首爾")
        tapDay(dayISO(3))
        tapDay(dayISO(7))
        for id in ["arrive-am", "leave-pm", "base-C", "people-2"] {
            tapId(id)
        }
        let go: XCUIElement = see("start-go")
        XCTAssertTrue(go.label.contains("幫我排"), go.label)
        XCTAssertTrue(go.isEnabled, "必填的都填了，幫我排還是不能按")
        go.tap()
        see("day-tab-1", timeout: 20)
        see("planned-card")
        XCTAssertTrue(app.staticTexts["首爾 5 天"].firstMatch.exists, "標題不是首爾 5 天")
        tapId("day-tab-2")
        let packStop: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-p")
        let stop: XCUIElement = app.descendants(matching: .any).matching(packStop).firstMatch
        XCTAssertTrue(stop.waitForExistence(timeout: 10), "首爾第 2 天沒有排資料包的站")
        see("day-nearby-2")
        shot("首爾照舊排好")
    }

    /* ---------- 東京：從空白開始 ---------- */

    func test02選東京_空白三天_加一站_重排_復原() {
        openScene("start", places)
        pickTokyo(shots: true)
        XCTAssertFalse(byId("base-C").exists, "東京不問住哪一帶")
        XCTAssertFalse(byId("start-wish").exists, "東京不問想怎麼玩")
        pause()
        shot("開一趟-選好東京")
        tapDay(dayISO(3))
        tapDay(dayISO(5))
        for id in ["arrive-am", "leave-pm", "people-2"] {
            tapId(id)
        }
        let go: XCUIElement = see("start-go")
        XCTAssertTrue(go.label.contains("開一趟"), go.label)
        XCTAssertTrue(go.isEnabled, "必填的都填了，開一趟還是不能按")
        go.tap()

        // 空白三天
        see("day-tab-1", timeout: 20)
        seeText("開好了，從加一站開始", timeout: 6)
        shot("東京-剛開好")
        see("day-tab-3")
        XCTAssertFalse(byId("day-tab-4").exists, "只有三天")
        XCTAssertFalse(byId("planned-card").exists, "沒有排東西，剛排好那張卡不該出現")
        XCTAssertTrue(app.staticTexts["東京 3 天"].firstMatch.exists, "標題不是東京 3 天")
        for d in 1...3 {
            tapId("day-tab-\(d)")
            see("day-head-\(d)")
            let rows: XCUIElementQuery = app.descendants(matching: .any).matching(
                NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-"))
            XCTAssertEqual(rows.count, 0, "第 \(d) 天應該是空的")
        }

        // 第 2 天下午加一站
        tapId("day-tab-2")
        tapId("day-blank-2-pm")
        see("add-name")
        fieldById("add-name").tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "點了打字框，鍵盤沒有出來")
        // 最後按完成收鍵盤，候選才不會被蓋住
        fieldById("add-name").typeText("ramen\n")
        waitTyped("add-name", "ramen")
        _ = waitUntil(timeout: 5) { !self.app.keyboards.firstMatch.exists }
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "add-hit-", "測試拉麵店")
        let hit: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 10), "候選裡沒有東京的測試拉麵店")
        shot("加一站-東京的候選")
        noSeoul("加一站的候選")
        bring(hit.identifier, inSheet: true).tap()
        let title: String = see("add-go").label
        XCTAssertTrue(title.contains("第 2 天下午"), title)
        tapId("add-go", inSheet: true)
        XCTAssertTrue(hasStop("測試拉麵店", 10), "加了一站，第 2 天沒看到")
        pause()
        shot("東京-加了一站")

        // 改成四天，整趟重排：那一站還在，只有一個
        openMore()
        tapId("more-settings", inSheet: true)
        see("settings-save")
        XCTAssertTrue(
            anyElements(containing: "要去別的城市，開新的一趟。").firstMatch.exists, "行程設定要講換城市要開新的一趟")
        XCTAssertFalse(byId("city-other").exists, "排好的這趟不能換城市")
        scan("行程設定")
        tapDay(dayISO(3), inSheet: true)
        tapDay(dayISO(6), inSheet: true)
        bring("settings-regen", inSheet: true)
        tapId("settings-save", inSheet: true)
        see("day-tab-4", timeout: 15)
        var found: Int = 0
        for d in 1...4 {
            tapId("day-tab-\(d)")
            see("day-head-\(d)")
            if hasStop("測試拉麵店", 2) { found += 1 }
        }
        XCTAssertEqual(found, 1, "重排之後那一站要剛好出現一次")
        shot("東京-整趟重排成四天")

        // 復原：三天，站在原本的位置
        undoFromMore()
        XCTAssertTrue(waitUntil(timeout: 10) { !self.byId("day-tab-4").exists }, "復原之後還是四天")
        tapId("day-tab-2")
        XCTAssertTrue(hasStop("測試拉麵店"), "復原之後那一站不見了")
        XCTAssertFalse(byId("day-blank-2-pm").exists, "那一站要回到第 2 天下午")
        shot("東京-復原")
    }

    func test03東京重排這一天_只換順序_復原() {
        openScene("tokyo", places)
        let names: [String] = ["淺草寺", "澀谷天空", "上野公園"]
        tapId("day-tab-2")
        XCTAssertTrue(hasStop("澀谷天空", 10))
        XCTAssertEqual(order(names), names, "場景的順序")
        shot("重排前")
        openMore()
        tapId("more-replan-day", inSheet: true)
        see("notice-undo", timeout: 10)
        pause()
        let now: [String] = order(names)
        XCTAssertEqual(now.sorted(), names.sorted(), "重排不能多也不能少")
        if now.count == 3 {
            XCTAssertNotEqual(now[1], "澀谷天空", "西邊那站不該夾在中間")
        }
        shot("重排這一天")
        undoFromMore()
        XCTAssertTrue(waitUntil(timeout: 10) { self.order(names) == names }, "復原之後順序沒有回來")
        shot("重排這一天-復原")
    }

    /* ---------- 東京：逐頁看 ---------- */

    func test04東京逐頁沒有首爾的字_出發前() {
        openScene("tokyo", places)
        see("day-tab-1")
        tapId("day-tab-2")
        see("day-head-2")
        scan("這趟", drags: 2)
        XCTAssertFalse(byId("day-nearby-2").exists, "東京沒有附近還有什麼")
        toTop()
        tapId("day-tab-all")
        see("all-day-1")
        scan("整趟", drags: 1)
        tapId("day-tab-2")

        openMore()
        XCTAssertFalse(byId("more-rain").exists, "東京沒有下雨換室內")
        scan("更多", drags: 1)
        tapId("more-share", inSheet: true)
        see("share-text")
        scan("傳給旅伴")
        closeSheet("share-text")
        tapId("day-add-2")
        see("add-name")
        scan("自己加一站")
        closeSheet("add-name")

        for part in ["檢查這趟", "須知", "幫買", "花費"] {
            openGuide(part)
            scan("旅程須知-\(part)", drags: part == "幫買" ? 0 : 2)
            // 下一段的按鈕在最上面，捲回去才點得到
            for _ in 0..<4 { drag(0.3, 0.8) }
        }
        openGuide("須知")
        let blank: XCUIElement = anyElements(containing: "還沒有整理好的資料").firstMatch
        XCTAssertTrue(blank.waitForExistence(timeout: 10), "須知要直說這裡還沒有整理好的資料")

        // 記一筆：只有台幣。金額格的代號跟首爾那趟一樣
        openGuide("花費")
        bring("spend-krw")
        fieldById("spend-krw").tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "點了金額格，鍵盤沒有出來")
        fieldById("spend-krw").typeText("300")
        waitTyped("spend-krw", "300")
        // 整格掛了 spend-krw，裡面那顆的識別碼會被它蓋掉，用字找
        tapButton("收鍵盤")
        _ = waitUntil(timeout: 5) { !self.app.keyboards.firstMatch.exists }
        tapId("spend-add")
        let paid: XCUIElement = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "spend-row-", "300")).firstMatch
        XCTAssertTrue(paid.waitForExistence(timeout: 10), "記了一筆，沒看到那一列")
        XCTAssertTrue(paid.label.contains("NT$"), "要記成台幣：\(paid.label)")
        scan("花費-記了一筆")

        openTab("ask")
        see("chat-input")
        scan("問AI旅程")
        openTab("today")
        scan("今日-出發前", drags: 1)
    }

    func test05東京旅途中_今日和一站頁() {
        openScene("tokyo-day", places)
        openTab("today")
        scan("今日-旅途中", drags: 2)
        openTab("trip")
        tapId("day-tab-2")
        let row: XCUIElement = stopRows("淺草寺").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "第 2 天沒看到淺草寺")
        tapId(row.identifier)
        see("apple-route")
        XCTAssertFalse(byId("stop-naver").exists, "東京不用 Naver 找路")
        scan("一站頁", drags: 2)
    }

    /* ---------- 兩趟 ---------- */

    /// 「我的旅行」。上次停在那一頁的話，切到「我」就已經在了
    private func seeTrips() {
        openTab("me")
        if has("trip-card-current", 2) { return }
        openTrips()
        see("trip-card-current")
    }

    private func checkTokyo() {
        XCTAssertTrue(app.staticTexts["東京 3 天"].firstMatch.waitForExistence(timeout: 10), "標題不是東京 3 天")
        tapId("day-tab-2")
        XCTAssertTrue(hasStop("淺草寺", 10), "東京第 2 天沒看到淺草寺")
        XCTAssertFalse(byId("stop-row-p28").exists, "首爾的站跑到東京")
        XCTAssertFalse(byId("stop-row-p29").exists, "首爾的站跑到東京")
        XCTAssertFalse(byId("day-nearby-2").exists, "東京沒有附近還有什麼")
        noSeoul("這趟")
    }

    func test06東京和首爾切來切去不混() {
        openScene("tokyo-seoul", places)
        see("day-tab-1")
        checkTokyo()
        shot("東京那趟")

        seeTrips()
        pause()
        shot("我的旅行-兩個城市")
        tapId("trip-card-uitest-seoul")
        XCTAssertTrue(app.staticTexts["首爾 5 天"].firstMatch.waitForExistence(timeout: 10), "沒有切到首爾那趟")
        tapId("day-tab-2")
        see("stop-row-p28")
        see("stop-row-p29")
        XCTAssertFalse(hasStop("淺草寺", 1), "東京的站跑到首爾")
        see("day-nearby-2")
        shot("首爾那趟")

        // 切回東京：放一邊時代號是新的，用名字找
        seeTrips()
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND identifier != %@ AND label CONTAINS %@", "trip-card-",
            "trip-card-current", "東京 3 天")
        let card: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "其他排好的裡沒有東京那趟")
        tapId(card.identifier)
        checkTokyo()
        XCTAssertEqual(order(["淺草寺", "澀谷天空", "上野公園"]), ["淺草寺", "澀谷天空", "上野公園"])
        shot("切回東京")
    }

    /* ---------- 開一趟換來換去 ---------- */

    func test09第一次打開選東京不問四題_換城市清掉住處() {
        launch(reset: true, places)
        seeTabBar(timeout: 40)
        see("start-first")
        pickTokyo(shots: false)
        XCTAssertFalse(byId("start-first").exists, "東京不問第一次那四題")
        // 住處可以不填：還沒填那一行不能提到住
        let missing: XCUIElement = see("start-missing")
        XCTAssertFalse(missing.label.contains("住"), missing.label)

        tapId("stay-pick")
        see("stay-name")
        fieldById("stay-name").tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "點了住宿名稱，鍵盤沒有出來")
        fieldById("stay-name").typeText("Test Inn\n")
        waitTyped("stay-name", "Test Inn")
        tapId("stay-name-only", inSheet: true)
        see("stay-remove")
        bring("stay-pick")
        XCTAssertTrue(byId("stay-pick").label.contains("Test Inn"), byId("stay-pick").label)
        pause()
        shot("東京-填了住處")

        tapId("city-seoul")
        see("base-C")
        see("start-first")
        XCTAssertFalse(byId("city-note").exists, "換回首爾，不該還說沒有資料")
        XCTAssertFalse(byId("stay-remove").exists, "換了城市，住處要清掉")
        pause()
        shot("換回首爾")
        pickTokyo(shots: false)
        XCTAssertTrue(byId("stay-pick").waitForExistence(timeout: 5))
        XCTAssertFalse(byId("stay-remove").exists, "再換回東京，住處也不該回來")
    }

    /* ---------- 深色、大字 ---------- */

    /// 選城市、這趟、一站頁、須知各截一張
    private func tour(_ title: String, _ extra: [String]) {
        openScene("start", places + extra)
        pickTokyo(shots: true)
        pause()
        shot("\(title)-開一趟選好東京")
        openScene("tokyo", places + extra)
        tapId("day-tab-2")
        XCTAssertTrue(hasStop("淺草寺", 10))
        scan("\(title)-這趟", drags: 2)
        toTop()
        tapId(stopRows("淺草寺").firstMatch.identifier)
        see("apple-route")
        scan("\(title)-一站頁", drags: 1)
        openGuide("須知")
        scan("\(title)-須知")
    }

    func test07深色() {
        tour("深色", ["-uitest-dark"])
    }

    func test08大字() {
        tour("大字", big)
    }
}
