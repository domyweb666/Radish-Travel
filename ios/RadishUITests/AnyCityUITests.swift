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
        let closed: Bool = waitUntil(timeout: 10) { !self.isThere("city-search") }
        XCTAssertTrue(closed, "選了城市，搜尋的半頁沒有收掉")
        let note: XCUIElement = see("city-note")
        // 2026-12-30 起叫得到 AI 的不先講沒有資料，講 AI 會照他填的排；叫不到的照舊講從空白開始
        XCTAssertTrue(note.label.contains("AI 會照你填的") || note.label.contains("從空白開始"), note.label)
        XCTAssertTrue(see("city-other").label.contains("東京"), "去哪那一列要換成選到的城市")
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

    private func closeSheet(_ id: String) {
        tapButton("關閉")
        let closed: Bool = waitUntil(timeout: 10) { !self.isThere(id) }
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

    /* ---------- 沒有預選，首爾要自己選 ---------- */

    func test01沒選城市不能下一步_選首爾照舊排() {
        openScene("start")
        // 2026-12-24 起「去哪」是一整列（識別碼沿用 city-other），上面寫現在選的城市
        let city: String = see("city-other").label
        XCTAssertTrue(city.contains("還沒選"), "沒動過，去哪那一列要寫還沒選：\(city)")
        XCTAssertFalse(city.contains("首爾"), "首爾不該預選：\(city)")
        XCTAssertFalse(isThere("city-note"), "還沒選城市，不該說沒有資料")
        pause()
        shot("開一趟-還沒選城市")
        // 只選日期不夠：講缺去哪，停在第一步
        tapDay(dayISO(3))
        tapDay(dayISO(7))
        tapStartBar("start-next")
        let missing: String = see("start-missing").label
        XCTAssertTrue(missing.contains("去哪"), missing)
        XCTAssertFalse(missing.contains("到的那天"), "日期選好了，不該還說缺：\(missing)")
        XCTAssertFalse(isThere("start-step-2"), "城市還沒選，不該走到下一步")
        pause()
        shot("開一趟-沒選城市按下一步")
        // 半頁裡首爾那一列也沒有打勾
        tapId("city-other")
        see("city-search")
        XCTAssertFalse(see("city-seoul").isSelected, "還沒選，首爾那一列不該是選著的")
        tapId("city-seoul", inSheet: true)
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("city-search") }, "點了首爾，搜尋的半頁沒有收掉")
        XCTAssertTrue(see("city-other").label.contains("首爾"), "去哪那一列要換成首爾")
        XCTAssertFalse(isThere("city-note"), "首爾不該說沒有資料")
        let gone: Bool = waitUntil(timeout: 5) { !self.isThere("start-missing") }
        XCTAssertTrue(gone, "都選好了，還沒選那一行還在")
        startNext(to: 2)
        startNext(to: 3)
        startGo()
        see("planned-card")
        XCTAssertTrue(app.staticTexts.matching(named("首爾 5 天")).firstMatch.exists, "標題不是首爾 5 天")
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
        pause()
        shot("開一趟-選好東京")
        // 每個城市都三步。住哪一帶在第二步，到了第二步才查得出有沒有
        fillStart(from: 3, to: 5, picks: ["arrive-am", "leave-pm", "people-2"], toLast: false)
        XCTAssertFalse(isThere("base-C"), "東京不問住哪一帶")
        XCTAssertFalse(isThere("start-go"), "東京的第二步後面還有一步")
        startNext(to: 3)
        see("who-elders")
        see("start-wish")
        let go: XCUIElement = see("start-go")
        XCTAssertEqual(go.label, "先開一趟空的", "沒接 AI 的東京是開空的，按鈕要照實寫")
        XCTAssertTrue(go.isEnabled, "必填的都填了，還是不能按")
        tapStartBar("start-go")

        // 空白三天
        see("day-tab-1", timeout: 20)
        seeText("開好了，從加一站開始", timeout: 6)
        shot("東京-剛開好")
        see("day-tab-3")
        XCTAssertFalse(isThere("day-tab-4"), "只有三天")
        XCTAssertFalse(isThere("planned-card"), "沒有排東西，剛排好那張卡不該出現")
        XCTAssertTrue(app.staticTexts.matching(named("東京 3 天")).firstMatch.exists, "標題不是東京 3 天")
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

        // 改成四天，整趟重排：那一站還在，只有一個。日期在這趟的設定自己一列（2026-12-24 片 4，原本是更多裡的行程設定）
        openTripSettings()
        tapId("set-row-dates")
        see("settings-save")
        XCTAssertTrue(
            anyElements(containing: "更遠的再開一趟").firstMatch.exists, "改日期那張要講換城市要開新的一趟")
        XCTAssertFalse(isThere("city-other"), "排好的這趟不能換城市")
        scan("這趟的設定-日期")
        tapDay(dayISO(3), inSheet: true)
        tapDay(dayISO(6), inSheet: true)
        bring("settings-days", inSheet: true)
        tapId("settings-save", inSheet: true)
        // 存完半頁收掉，人還在這趟的設定那一頁
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("settings-save") }, "存了，半頁沒有收掉")
        pause()
        goBack()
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
        undoFromTitle()
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("day-tab-4") }, "復原之後還是四天")
        tapId("day-tab-2")
        XCTAssertTrue(hasStop("測試拉麵店"), "復原之後那一站不見了")
        XCTAssertFalse(isThere("day-blank-2-pm"), "那一站要回到第 2 天下午")
        shot("東京-復原")
    }

    func test03東京重排這一天_只換順序_復原() {
        openScene("tokyo", places)
        let names: [String] = ["淺草寺", "澀谷天空", "上野公園"]
        tapId("day-tab-2")
        XCTAssertTrue(hasStop("澀谷天空", 10))
        XCTAssertEqual(order(names), names, "場景的順序")
        shot("重排前")
        openDaySheet(2)
        tapId("day-replan", inSheet: true)
        see("notice-undo", timeout: 10)
        pause()
        let now: [String] = order(names)
        XCTAssertEqual(now.sorted(), names.sorted(), "重排不能多也不能少")
        if now.count == 3 {
            XCTAssertNotEqual(now[1], "澀谷天空", "西邊那站不該夾在中間")
        }
        shot("重排這一天")
        undoFromTitle()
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
        see("day-nearby-2")
        toTop()
        tapId("day-tab-all")
        see("all-day-1")
        scan("整趟", drags: 1)
        tapId("day-tab-2")

        // 調整這天：下雨每個城市都有；沒有哪一版可以換
        openDaySheet(2)
        see("day-rain")
        XCTAssertFalse(isThere("trip-shuffle"), "東京從空白開始，沒有整趟換一版")
        scan("調整這天")
        closeSheet("day-sheet-when")
        pause()
        openTripSettings()
        see("set-row-style")
        scan("這趟的設定", drags: 1)
        tapId("set-share")
        see("share-text")
        scan("傳給旅伴")
        closeSheet("share-text")
        pause()
        goBack()
        tapId("day-add-2")
        see("add-name")
        scan("自己加一站")
        closeSheet("add-name")

        // 2026-12-24 起旅程須知改叫準備：最上層一頁（先辦這幾件、五列），每一列各推進一頁
        openPrep()
        scan("準備", drags: 1)
        // 東京只算得出吃喝（和機票），花費那一列照實寫只算了什麼、是估的
        let cost: String = see("prep-row-cost").label
        XCTAssertTrue(cost.contains("吃喝"), "花費那一列沒有寫只算了吃喝：\(cost)")
        XCTAssertTrue(cost.contains("每人"), "花費那一列沒有寫是每人的：\(cost)")
        XCTAssertTrue(cost.contains("估"), "花費那一列沒有寫是估的：\(cost)")
        // 點進去只有一句還沒有資料的，在外面就先講
        XCTAssertTrue(byId("prep-row-back").label.contains("還沒有資料"), "回程沒有先講還沒有資料")
        XCTAssertFalse(byId("prep-row-notes").label.contains("還沒有資料"), "日本的當地須知查過了")
        // openGuide 每次都先回準備最上層，不用自己捲回去
        for part in ["行李箱", "代購", "須知", "回程", "花費"] {
            openGuide(part)
            scan("準備-\(part)", drags: part == "代購" || part == "回程" ? 0 : 2)
        }
        // 日本多一條選填的 Visit Japan Web，有來源
        openGuide("行李箱")
        see("check-c3")
        bring("check-x_vjw")
        // 回程和退稅是從韓國回來的，東京直說沒有，不放韓國的退稅單
        openGuide("回程")
        see("back-no-pack")
        XCTAssertFalse(isThere("back-refund"), "東京不該有韓國的退稅單")
        openGuide("須知")
        see("sos-119")
        XCTAssertFalse(isThere("notes-no-pack"), "日本的緊急電話查過了，不該說沒有資料")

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
        see("stop-title")
        // 淺草寺排在今天：找路在第一屏「今天這站」那一塊
        see("apple-route")
        XCTAssertFalse(isThere("stop-naver"), "東京不用 Naver 找路")
        scan("一站頁", drags: 2)
        // 第二層不再放找路（2026-12-25 起都在第一屏），也不該有首爾才有的字
        openStopDetail()
        XCTAssertFalse(isThere("apple-route"), "找路在第一屏，第二層不再放一次")
        XCTAssertFalse(isThere("stop-naver"), "東京不用 Naver 找路（第二層）")
        scan("一站頁-第二層", drags: 1)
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
        XCTAssertTrue(app.staticTexts.matching(named("東京 3 天")).firstMatch.waitForExistence(timeout: 10), "標題不是東京 3 天")
        tapId("day-tab-2")
        XCTAssertTrue(hasStop("淺草寺", 10), "東京第 2 天沒看到淺草寺")
        XCTAssertFalse(isThere("stop-row-p28"), "首爾的站跑到東京")
        XCTAssertFalse(isThere("stop-row-p29"), "首爾的站跑到東京")
        see("day-nearby-2")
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
        XCTAssertTrue(app.staticTexts.matching(named("首爾 5 天")).firstMatch.waitForExistence(timeout: 10), "沒有切到首爾那趟")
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

    /// 2026-12-24 起開一趟拆三步：城市在第一步換，住處在第二步。2026-12-26 起每個城市都是三步
    func test09第一次打開選東京_換城市清掉住處() {
        launch(reset: true, places)
        seeTabBar(timeout: 40)
        seeStartStep(1, timeout: 20)
        pickTokyo(shots: false)
        // 還沒選日期就按下一步：只講日期。住處可以不填，那一行不能提到住
        tapStartBar("start-next")
        let missing: XCUIElement = see("start-missing")
        XCTAssertTrue(missing.label.contains("到的那天"), missing.label)
        XCTAssertFalse(missing.label.contains("住"), missing.label)
        tapDay(dayISO(3))
        tapDay(dayISO(5))
        startNext(to: 2)
        see("start-next")
        XCTAssertFalse(isThere("start-go"), "東京的第二步後面還有一步")
        XCTAssertFalse(isThere("base-C"), "東京不問住哪一帶")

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

        // 回第一步換回首爾：首爾在搜尋半頁最上面那一列（還沒打字才有）
        startBack(to: 1)
        tapId("city-other")
        see("city-search")
        tapId("city-seoul", inSheet: true)
        let closed: Bool = waitUntil(timeout: 10) { !self.isThere("city-search") }
        XCTAssertTrue(closed, "點了首爾，搜尋的半頁沒有收掉")
        XCTAssertTrue(see("city-other").label.contains("首爾"), "去哪那一列要換回首爾")
        XCTAssertFalse(isThere("city-note"), "換回首爾，不該還說沒有資料")
        XCTAssertTrue(see("trip-range").label.contains("共 3 天"), "換城市不該動到選好的日期")
        pause()
        shot("換回首爾")
        // 首爾的第二步問住哪一帶，住處清掉了
        startNext(to: 2)
        see("base-C")
        XCTAssertTrue(byId("start-next").exists, "首爾的第二步後面還有一步")
        XCTAssertFalse(isThere("stay-remove"), "換了城市，住處要清掉")
        startNext(to: 3)
        see("start-wish")
        // 再換回東京：住處也不該回來
        startBack(to: 2)
        startBack(to: 1)
        pickTokyo(shots: false)
        startNext(to: 2)
        XCTAssertTrue(byId("stay-pick").waitForExistence(timeout: 5))
        XCTAssertFalse(isThere("stay-remove"), "再換回東京，住處也不該回來")
        XCTAssertFalse(isThere("base-C"), "換回東京，不該還問住哪一帶")
        see("start-next")
    }

    /// 東京跟首爾一樣三步。叫不到 AI、手機也沒資料：第三步先講會開空的，按了真的是空白的，也講原因
    func test10東京也是三步_叫不到AI開空白的並講原因() {
        openScene("start", places)
        seeStartStep(1)
        pickTokyo(shots: false)
        let note: String = see("start-note").label
        XCTAssertTrue(note.contains("三題"), "東京一樣三題：\(note)")
        XCTAssertFalse(note.contains("幫你把整趟排好"), "叫不到 AI，不該說會排好：\(note)")
        tapDay(dayISO(3))
        tapDay(dayISO(5))
        pause()
        shot("東京-第一步")
        startNext(to: 2)
        let title: String = see("start-title").label
        XCTAssertTrue(title.contains("住哪裡"), "東京沒有哪一帶可以選，大標要問住哪裡：\(title)")
        for id in ["arrive-pm", "leave-pm", "people-2"] {
            XCTAssertTrue(see(id).isSelected, "第二步應該先幫忙選 \(id)")
        }
        for id in ["arrive-guess", "leave-guess", "people-guess"] {
            see(id)
        }
        see("stay-pick")
        XCTAssertFalse(isThere("base-none"), "東京不問住哪一帶")
        see("start-next")
        XCTAssertFalse(isThere("start-go"), "東京的第二步後面還有一步")
        pause()
        shot("東京-第二步")
        // 回上一步：日期還在
        startBack(to: 1)
        XCTAssertTrue(see("trip-range").label.contains("共 3 天"), "回到第一步，日期不見了")
        startNext(to: 2)
        // 不改先幫忙選的，走到第三步
        startNext(to: 3)
        see("who-kids")
        see("start-wish")
        let why: String = see("start-note").label
        XCTAssertTrue(why.contains("現在沒接 AI") && why.contains("空的"), "沒有先講會開一趟空的：\(why)")
        XCTAssertEqual(see("start-go").label, "先開一趟空的", "上面說開空的，按鈕要一樣")
        pause()
        shot("東京-第三步")
        startGo()
        seeText("現在沒接 AI，沒辦法幫你排", timeout: 6)
        see("day-tab-3")
        XCTAssertFalse(isThere("day-tab-4"), "只有三天")
        XCTAssertFalse(isThere("planned-card"), "沒有排東西，剛排好那張卡不該出現")
        XCTAssertFalse(isThere("whole-start-card"), "叫不到 AI，不該有幫我排那張")
        for d in 1...3 {
            tapId("day-tab-\(d)")
            see("day-head-\(d)")
            let rows: XCUIElementQuery = app.descendants(matching: .any).matching(
                NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-"))
            XCTAssertEqual(rows.count, 0, "第 \(d) 天應該是空的")
        }
        shot("東京-開了空白的")
    }

    /// 叫得到 AI 時選東京：講 AI 會幫忙排，不再寫從空白開始（2026-12-25 新手走查）；叫不到的照舊寫
    func test11東京叫得到AI_不寫從空白開始() {
        openScene("start", places + ["-uitest-dest", "key", "-uitest-agreed"])
        pickTokyo(shots: false)
        let withAI: String = see("city-note").label
        XCTAssertTrue(withAI.contains("AI 會照你填的"), withAI)
        XCTAssertTrue(withAI.contains("估的"), "估的要寫估的：\(withAI)")
        XCTAssertFalse(withAI.contains("空白"), "叫得到 AI，不該寫從空白開始：\(withAI)")
        XCTAssertFalse(withAI.contains("還沒有整理好的資料"), "叫得到 AI，不該先講沒有資料：\(withAI)")
        pause()
        shot("東京-叫得到AI")
        openScene("start", places)
        pickTokyo(shots: false)
        let noAI: String = see("city-note").label
        XCTAssertTrue(noAI.contains("從空白開始"), noAI)
    }

    /* ---------- 深色、大字 ---------- */

    /// 選城市、這趟、一站頁、準備、須知各截一張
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
        see("stop-title")
        // 還沒出發，不是今天的站，找路也在第一屏（2026-12-25）
        see("apple-route")
        scan("\(title)-一站頁", drags: 1)
        openStopDetail()
        scan("\(title)-一站頁-第二層")
        openPrep()
        scan("\(title)-準備")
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
