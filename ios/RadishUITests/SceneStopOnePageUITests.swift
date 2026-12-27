import XCTest

/// 場景測試：一站頁收成一屏（2026-12-24 介面重新規劃片 7，Screens/StopScreen.swift、StopMoreScreen.swift）。
/// 還沒去的站第一屏五塊：標題（stop-title）、要先訂的卡（stop-book）、三列（stop-open、stop-stay、stop-leg）、
/// 兩顆並排（stop-swap、stop-move）、進第二層的那一列（stop-detail）。右上角「改」（stop-menu-open）開改這一站。
/// 2026-12-25：給司機看和找路（stop-show、stop-naver，首爾以外是 apple-route）不分是不是今天都在第一屏，其他天的接在「怎麼去」下面；
/// 今天的站「今天這站」那張卡多一顆記一筆（stop-today-spend）。
/// 第二層：記一筆（今天的站不放，2026-12-26）、照片、來源、其他地圖、全年的開放、訂之前要知道的。
/// 找、捲、點在 SceneShared.swift（openStopDetail、openStopMenu、closeSheetAndWait）。
/// 多半用場景 seoul-checked（要先訂、來源只有首爾有）：第 2 天上午景福宮（p0，不用先訂）、下午昌德宮與後苑（p6，要先訂、有訂票頁）
final class SceneStopOnePageUITests: SceneUITestCase {
    /// 開場景 seoul-checked，進昌德宮與後苑（p6）的一站頁
    private func openGarden(_ extra: [String] = []) {
        openScene("seoul-checked", extra)
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p6")
        see("stop-title")
        pause()
    }

    /// 這幾個識別碼現在都要在（不管有沒有捲到畫面外）
    private func mustHave(_ ids: [String], _ where_: String, file: StaticString = #filePath, line: UInt = #line) {
        for id in ids {
            XCTAssertTrue(has(id, 3), "\(where_)沒有 \(id)", file: file, line: line)
        }
    }

    /// 這幾個識別碼現在都不該在
    private func mustLack(_ ids: [String], _ where_: String, file: StaticString = #filePath, line: UInt = #line) {
        for id in ids {
            XCTAssertFalse(isThere(id), "\(where_)不該有 \(id)", file: file, line: line)
        }
    }

    /// 這趟清單裡名字含 title 的那一列（代號開頭是 head）
    private func rowNamed(_ head: String, _ title: String) -> XCUIElement {
        let rule: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", head, title)
        return app.descendants(matching: .any).matching(rule).firstMatch
    }

    /* ---------- 要先訂、還沒訂的站 ---------- */

    /// 第一屏該有的都在、拿掉的都不在；右上角、換一個、移到別天三個入口各開一次
    func test70要先訂的站_第一屏與三個入口() {
        openGarden()
        shot("一站-要先訂-第一屏")
        let head: String = byId("stop-title").label
        XCTAssertTrue(head.contains("第 2 天"), "標題下面沒有寫第幾天：\(head)")
        let title: String = see("stop-book-title").label
        XCTAssertTrue(title.contains("要先訂"), "還沒標訂好，卡的標題要寫要先訂：\(title)")
        mustHave(
            [
                "stop-book", "stop-checked", "stop-book-open", "stop-book-time", "stop-open", "stop-stay", "stop-leg",
                "stop-show", "stop-naver", "stop-swap", "stop-move", "stop-detail", "stop-menu-open",
            ], "要先訂的站第一屏")
        // 鎖住、這站不去搬到右上角；來源、花的、照片搬到第二層；還沒出發沒有拔起來；不是今天的站沒有卡上的記一筆
        mustLack(
            [
                "stop-lock", "stop-remove", "stop-open-year", "stop-book-opened", "stop-book-more",
                "stop-source", "stop-spend-open", "stop-add-photo", "stop-pull", "stop-today-spend",
            ], "要先訂的站第一屏")
        XCTAssertEqual(byId("stop-book-time").label, "訂好了，填時間")
        XCTAssertTrue(byId("stop-move").label.contains("移到別天"), "移動那顆要寫移到別天：\(byId("stop-move").label)")
        XCTAssertEqual(byId("stop-detail").label, "記一筆、照片、來源")

        // 右上角「改」：改這一站，念法跟站列那顆一樣
        XCTAssertTrue(byId("stop-menu-open").label.hasPrefix("改這一站："), byId("stop-menu-open").label)
        openStopMenu()
        mustHave(
            ["stop-menu-swap", "stop-menu-move", "stop-menu-book", "stop-menu-lock", "stop-menu-drop"], "改這一站半頁")
        shot("一站-右上角開改這一站")
        closeSheetAndWait()

        // 換一個（2026-12-24 片 10 改成選牌）：有牌就有「換成這張」，一張都沒有也要講為什麼沒有
        tapId("stop-swap")
        see("stop-swap-when")
        XCTAssertTrue(
            has("stop-swap-confirm") || has("stop-swap-none", 1), "換一個的半頁沒有牌，也沒有講為什麼沒有")
        pause()
        shot("一站-換一個")
        closeSheetAndWait()

        // 移到別天
        tapId("stop-move")
        see("move-go")
        pause()
        shot("一站-移到別天")
        closeSheetAndWait()
        see("stop-title")
    }

    /// 2026-12-25 新手走查：先看到要做什麼和按鈕，其他幾句和核對到哪裡排在按鈕下面，一句都沒少
    func test83要先訂的卡_按鈕在細節前面() {
        openGarden()
        let title: CGRect = see("stop-book-title").frame
        let open: CGRect = see("stop-book-open").frame
        let time: CGRect = see("stop-book-time").frame
        let checked: CGRect = see("stop-checked").frame
        XCTAssertLessThan(title.minY, open.minY, "卡的標題要在打開訂票頁上面")
        XCTAssertGreaterThanOrEqual(checked.minY, time.maxY, "核對到哪裡要排在按鈕下面")
        let foreigner: XCUIElement = anyElements(containing: "收海外 Visa").firstMatch
        XCTAssertTrue(foreigner.waitForExistence(timeout: 5), "外國人訂不訂得到那一句不見了")
        XCTAssertGreaterThanOrEqual(foreigner.frame.minY, time.maxY, "外國人訂不訂得到要排在按鈕下面")
        shot("一站-要先訂-按鈕在前面")
    }

    /// 卡上的「訂好了，填時間」：先標訂好，再用滾輪選時間；卡的標題換成「訂好了 18:30」。按復原時間退掉
    func test71要先訂的站_訂好了填時間再復原() {
        openGarden()
        tapId("stop-book-time")
        // 還沒標訂好：半頁先給「標成訂好了」，標了同一張接著填時間
        tapId("book-time-mark", inSheet: true)
        see("book-time-save")
        // 時間用系統的滾輪選（24 小時制）：第一個輪幾點、第二個輪幾分，不用打字
        let hour: XCUIElement = app.pickerWheels.element(boundBy: 0)
        XCTAssertTrue(hour.waitForExistence(timeout: 8), "訂的時間沒有時間滾輪")
        pause()
        shot("一站-訂的時間")
        hour.adjust(toPickerWheelValue: "18")
        app.pickerWheels.element(boundBy: 1).adjust(toPickerWheelValue: "30")
        pause()
        tapId("book-time-save", inSheet: true)
        let closed: Bool = waitUntil(timeout: 10) { !self.isThere("book-time-save") }
        XCTAssertTrue(closed, "選了時間按存起來，訂的時間那一頁沒有收掉")
        let title: XCUIElement = see("stop-book-title")
        let saved: Bool = waitUntil(timeout: 8) { title.label == "訂好了 18:30" }
        XCTAssertTrue(saved, "存了時間，卡的標題沒有寫訂好了 18:30：\(title.label)")
        XCTAssertEqual(byId("stop-book-time").label, "改時間")
        pause()
        shot("一站-訂好了")

        // 提示條的復原：退掉的是記時間那一步，訂好了還在
        see("notice-undo").tap()
        let undone: Bool = waitUntil(timeout: 8) { self.byId("stop-book-title").label == "訂好了" }
        XCTAssertTrue(undone, "按了復原，記的時間沒有退掉：\(byId("stop-book-title").label)")
        XCTAssertEqual(byId("stop-book-time").label, "填時間")
        pause()
        shot("一站-訂好了-時間復原之後")
    }

    /// 第二層：記一筆、照片、來源、其他地圖、全年的開放、訂之前要知道的都在；返回回到第一屏
    func test72要先訂的站_第二層() {
        openGarden()
        openStopDetail()
        shot("一站-第二層")
        let name: String = byId("stop-detail-name").label
        XCTAssertTrue(name.contains("昌德宮"), "第二層沒有寫是哪一站：\(name)")
        let rule: NSPredicate = NSPredicate(
            format: "identifier == %@ AND label == %@", "screen-title", "記一筆、照片、來源")
        let titled: Bool = app.descendants(matching: .any).matching(rule).firstMatch.waitForExistence(timeout: 5)
        XCTAssertTrue(titled, "第二層的大標題要跟第一屏那一列同一句")
        mustHave(
            [
                "stop-spend-open", "stop-add-photo", "stop-source", "stop-other-maps",
                "stop-open-all", "stop-book-detail",
            ], "要先訂的站第二層")
        // 這一頁沒有別的地方講核對到哪天，來源那一列要連日期一起寫（跟一站頁同一種寫法）
        let source: String = byId("stop-source").label
        let dated: Bool = source.range(
            of: "(看過官方頁|二手資料) [0-9]{4}/[0-9]{1,2}/[0-9]{1,2}", options: .regularExpression) != nil
        XCTAssertTrue(dated, "來源那一列沒有寫哪天看的：\(source)")
        // 打開訂票頁只在第一屏那張卡上；給司機看、找路 2026-12-25 起在第一屏，這裡不再放一次
        mustLack(["stop-book-open", "stop-detail", "stop-show", "stop-naver"], "要先訂的站第二層")
        for index in 1...2 {
            drag(0.66, 0.25)
            pause(0.5)
            shot("一站-第二層-往下捲\(index)")
        }
        goBack()
        see("stop-title")
        XCTAssertFalse(isThere("stop-detail-name"), "按了返回，還停在第二層")
    }

    /// 右上角 → 這站不去 → 只是這次不想：半頁收掉、一站頁自己退回這趟，那一列不見；復原後回來。
    /// 半頁是根層開的，拿掉站的同一刻一站頁退回上一頁（StopScreen 的 onChange），這條看兩個有沒有撞在一起
    func test73這站不去從一站頁走再復原() {
        openGarden()
        openStopMenu()
        let dropText: String = see("stop-menu-drop").label
        XCTAssertTrue(dropText.contains("以後都不排"), "下一步還要選，沒有先講：\(dropText)")
        tapId("stop-menu-drop", inSheet: true)
        // 資料包的站可以選以後不排：先問只這次還是以後不排
        see("stop-drop-once")
        pause()
        shot("一站-這站不去-問只這次還是以後")
        tapId("stop-drop-once", inSheet: true)
        let left: Bool = waitUntil(timeout: 10) { !self.isThere("stop-title") }
        XCTAssertTrue(left, "這站拿掉了，一站頁沒有退回上一頁")
        see("day-tab-2")
        let dropped: Bool = waitUntil(timeout: 10) { !self.isThere("stop-row-p6") }
        XCTAssertTrue(dropped, "這站不去之後，這天的清單還有它")
        XCTAssertTrue(byId("stop-row-p0").exists, "別的站不該跟著不見")
        pause()
        shot("一站-這站不去之後回到這趟")
        see("notice-undo").tap()
        XCTAssertTrue(has("stop-row-p6", 8), "按了復原，那一站沒有回來")
        pause()
        shot("一站-這站不去-復原之後")
    }

    /* ---------- 其他幾種站 ---------- */

    /// 不用先訂、沒有怎麼訂資料的站：沒有那張卡，核對到哪裡寫在標題下面；沒有卡的站不用捲就看到最下面
    func test74一般的站() {
        openScene("seoul-checked")
        openPalace()
        shot("一站-一般")
        let more: XCUIElement = see("stop-detail")
        let moreBottom: CGFloat = more.frame.maxY
        let fits: Bool = placed(more.frame) && moreBottom <= bottomLimit(false)
        mustLack(["stop-book", "stop-book-title", "stop-book-time", "stop-book-open"], "不用先訂的站")
        mustHave(
            ["stop-checked", "stop-open", "stop-stay", "stop-leg", "stop-swap", "stop-move", "stop-menu-open"],
            "不用先訂的站第一屏")
        XCTAssertEqual(more.label, "記一筆、照片、來源")
        openStopMenu()
        XCTAssertFalse(isThere("stop-menu-book"), "不用先訂的站，改這一站不該有訂好了那一列")
        mustHave(["stop-menu-swap", "stop-menu-move", "stop-menu-lock", "stop-menu-drop"], "改這一站半頁")
        closeSheetAndWait()
        XCTAssertTrue(fits, "不用先訂的站，第一屏要不用捲就看到最下面那一列：下緣在 \(moreBottom)")
    }

    /// 排在今天的站：「今天這站」那一塊在第一屏（交通、找路、拔起來、記一筆），交通、找路和拔起來都只出現一次；第二層不再放找路和記一筆。
    /// 東京、首爾各走一次：找路東京是 Apple 地圖、首爾是 Naver
    func test75今天的站() {
        let cities: [(scene: String, name: String, route: String)] = [
            (scene: "trip", name: "東京", route: "apple-route"),
            (scene: "seoul-trip", name: "首爾", route: "stop-naver"),
        ]
        for city in cities {
            openScene(city.scene)
            openTab("today")
            tapId("next-detail")
            see("stop-title")
            pause()
            shot("一站-今天-\(city.name)")
            mustHave(
                ["stop-pull", "stop-show", city.route, "stop-today-spend", "stop-move", "stop-detail", "stop-menu-open"],
                "\(city.name)今天的站第一屏")
            XCTAssertEqual(idQuery("stop-leg").count, 1, "\(city.name)今天的站，交通只在「今天這站」那一塊寫一次")
            XCTAssertEqual(idQuery("stop-pull").count, 1, "\(city.name)今天的站，拔起來只有一顆")
            XCTAssertEqual(idQuery("stop-show").count, 1, "\(city.name)今天的站，給司機看只有一顆")
            XCTAssertEqual(idQuery(city.route).count, 1, "\(city.name)今天的站，找路只有一顆")
            let detail: String = byId("stop-detail").label
            XCTAssertFalse(detail.contains("記一筆"), "上面已經有記一筆，最下面那一列不該再寫：\(detail)")
            openStopDetail()
            mustHave(["stop-add-photo"], "\(city.name)今天的站第二層")
            mustLack(["stop-spend-open", "stop-show", city.route], "\(city.name)今天的站第二層")
            shot("一站-今天-\(city.name)-第二層")
        }
    }

    /// 自己加的、只記名字的站：沒有要先訂的卡、沒有來源，開放那一列講要自己查，有「查它在哪」。
    /// 東京、首爾各走一次：來源、訂票、Naver 東京本來就沒有，不該出現的要在首爾看才算數
    func test76自己加的站() {
        let cities: [(scene: String, name: String, route: String)] = [
            (scene: "stop-own", name: "東京", route: "apple-route"),
            (scene: "seoul-stop-own", name: "首爾", route: "stop-naver"),
        ]
        for city in cities {
            openScene(city.scene)
            tapId("day-tab-2")
            pause()
            let row: XCUIElement = rowNamed("stop-row-m", "測試用的小店")
            XCTAssertTrue(row.waitForExistence(timeout: 10), "\(city.name)第 2 天沒看到自己加的那一站")
            tapId(row.identifier)
            see("stop-title")
            pause()
            shot("一站-自己加的-\(city.name)")
            let first: String = "\(city.name)自己加的站第一屏"
            mustLack(["stop-book", "stop-stay", "stop-leg", "stop-checked", "stop-show", city.route], first)
            mustHave(["stop-open", "stop-locate", "stop-swap", "stop-move", "stop-detail", "stop-menu-open"], first)
            let open: String = byId("stop-open").label
            XCTAssertTrue(open.contains("還沒查到"), "自己加的站，開放那一列要講還沒查到：\(open)")
            XCTAssertEqual(byId("stop-detail").label, "記一筆、照片")
            openStopDetail()
            shot("一站-自己加的-\(city.name)-第二層")
            let second: String = "\(city.name)自己加的站第二層"
            mustHave(["stop-spend-open", "stop-add-photo"], second)
            // 沒有位置、沒有核對資料：找路、來源、全年的開放、訂之前要知道的都不出現
            mustLack(["stop-source", "stop-show", city.route, "stop-open-all", "stop-book-detail"], second)
        }
    }

    /// 這天休館的站：不開那一句在標題下面（算得出修法時跟移過去的主鈕同一塊）
    func test77這天休館的站() {
        openScene("seoul-closed")
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p0")
        see("stop-title")
        see("stop-closed")
        pause()
        shot("一站-這天休館")
        if has("stop-fix-block", 2) {
            see("stop-fix")
        }
        mustHave(["stop-open", "stop-move", "stop-detail", "stop-menu-open"], "這天休館的站第一屏")
    }

    /// 去過的站版面照舊：沒有右上角、沒有進第二層的那一列，寫一句和「按錯了」都在同一頁
    func test78去過的站() {
        openScene("trip")
        // 旅途中第 2 天打開會自己捲到今天，等它捲完再點第 1 天
        pause(3)
        tapId("day-tab-1")
        pause()
        let rows: XCUIElementQuery = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 15), "第 1 天的清單裡沒有站")
        tapId(rows.firstMatch.identifier)
        see("stop-title")
        pause()
        shot("一站-去過")
        mustHave(["visit-say", "stop-unpull"], "去過的站")
        mustLack(["stop-menu-open", "stop-detail", "stop-swap", "stop-move", "stop-pull"], "去過的站")
        bring("stop-unpull")
        shot("一站-去過-按錯了那一顆")
    }

    /// 東京（沒有整理好資料的城市）：換一個也在（沒接 AI 時打開講原因），找路在第一屏、用 Apple 地圖
    func test79東京的站() {
        openScene("tokyo", ["-uitest-places"])
        tapId("day-tab-2")
        pause()
        let row: XCUIElement = rowNamed("stop-row-", "淺草寺")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "第 2 天沒看到淺草寺")
        tapId(row.identifier)
        see("stop-title")
        pause()
        shot("一站-東京")
        mustLack(["stop-book", "stop-naver"], "東京的站第一屏")
        mustHave(["stop-open", "apple-route", "stop-swap", "stop-move", "stop-detail", "stop-menu-open"], "東京的站第一屏")
        XCTAssertEqual(byId("stop-detail").label, "記一筆、照片")
        openStopMenu()
        mustHave(["stop-menu-swap", "stop-menu-move", "stop-menu-lock", "stop-menu-drop"], "東京的改這一站半頁")
        closeSheetAndWait()
        openStopDetail()
        mustLack(["stop-naver", "stop-show", "stop-source", "apple-route"], "東京的站第二層")
        shot("一站-東京-第二層")
    }

    /* ---------- 2026-12-25 新手走查：找路不分今天、今天的站卡上記一筆 ---------- */

    /// 不是今天的站（還沒出發，第 2 天的景福宮）：第一屏就有給司機看和找路，接在「怎麼去」下面；按給司機看開得起來
    func test81不是今天的站_第一屏找路與給司機看() {
        openScene("seoul-checked")
        openPalace()
        mustHave(["stop-leg", "stop-show", "stop-naver"], "不是今天的站第一屏")
        XCTAssertEqual(byId("stop-show").label, "給司機看")
        XCTAssertEqual(byId("stop-naver").label, "用 Naver 找路")
        let way: CGRect = byId("stop-leg").frame
        let show: CGRect = bring("stop-show").frame
        if placed(way) && placed(show) {
            XCTAssertGreaterThanOrEqual(show.minY, way.maxY, "給司機看要接在怎麼去下面")
        }
        pause()
        shot("一站-不是今天-第一屏的找路")
        tapId("stop-show")
        see("driver-close")
        pause()
        shot("一站-不是今天-給司機看")
    }

    /// 排在今天的站：「今天這站」那張卡上的記一筆；關掉還在一站頁
    func test82今天的站_卡上記一筆() {
        openScene("trip")
        openTab("today")
        tapId("next-detail")
        see("stop-title")
        XCTAssertEqual(bring("stop-today-spend").label, "記一筆")
        pause()
        shot("一站-今天-卡上的記一筆")
        tapId("stop-today-spend")
        see("stop-spend-amount")
        pause()
        shot("一站-今天-記一筆打開")
        tapButton("關閉")
        let closed: Bool = waitUntil(timeout: 8) { !self.isThere("stop-spend-amount") }
        XCTAssertTrue(closed, "按了關閉，記一筆那一張還在")
        see("stop-title")
    }

    /* ---------- 深色、大字 ---------- */

    /// 大字不要求一屏放得下，只看字有沒有被切
    func test80深色大字_要先訂的站() {
        openGarden(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM", "-uitest-dark"])
        shot("深色大字-一站-要先訂")
        for index in 1...3 {
            drag(0.55, 0.15)
            shot("深色大字-一站-要先訂-往下捲\(index)")
        }
        openStopMenu()
        shot("深色大字-改這一站")
        closeSheetAndWait()
        openStopDetail()
        shot("深色大字-一站-要先訂-第二層")
        for index in 1...2 {
            drag(0.55, 0.15)
            shot("深色大字-一站-要先訂-第二層-往下捲\(index)")
        }
    }
}
