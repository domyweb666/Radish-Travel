import XCTest

/// 這趟的設定（介面重新規劃片 4，2026-12-24；回來後的順路清單是片 5）。
/// app 在 Screens/TripSettingsScreen.swift、Sheets/TripSettingsSheet.swift、Components/PoolList.swift。
/// 別的檔已經走過的不在這裡重複：
///   由上到下的排法、深色大字的截圖、順路清單拿掉和排進這天 → SceneMoveUITests
///   改日期之後整趟重排、東京逐頁的字 → AnyCityUITests
///   貼一段行程排進來 → ScenePasteUITests　三種傳法 → SceneShareUITests
/// 進法（openTripSettings、openAddSheet、undoFromTitle）在 SceneShared.swift；場景 pool-done 在 App/UITestScenes+Trip.swift
final class TripSettingsUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "TripSettings-" + method
    }

    private let bigDark: [String] = [
        "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
    ]

    /* ---------- 小工具 ---------- */

    /// 那一頁的大標題（screen-title）是這幾個字
    private func seeTitle(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        let rule: NSPredicate = NSPredicate(format: "identifier == %@ AND label == %@", "screen-title", title)
        let hit: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 10), "大標題不是「\(title)」", file: file, line: line)
    }

    /// 半頁最上面的標題是這幾個字
    private func seeSheetTitle(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        let hit: XCUIElement = app.staticTexts.matching(named(title)).firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 10), "半頁的標題不是「\(title)」", file: file, line: line)
    }

    /// 等那一列念出來的字有這一段（列右邊寫現在的值，跟標題念在一起）
    private func waitRow(
        _ id: String, _ part: String, _ why: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        see(id, file: file, line: line)
        let ok: Bool = waitUntil(timeout: 10) {
            let row: XCUIElement = self.byId(id)
            return row.exists && row.label.contains(part)
        }
        XCTAssertTrue(ok, "\(why)：\(byId(id).label)", file: file, line: line)
    }

    /// 在表單半頁按存起來，等半頁收掉
    private func saveSheet(file: StaticString = #filePath, line: UInt = #line) {
        tapId("settings-save", inSheet: true, file: file, line: line)
        let gone: Bool = waitUntil(timeout: 10) { !self.isThere("settings-save") }
        XCTAssertTrue(gone, "按了存起來，半頁沒有收掉", file: file, line: line)
        pause(0.6)
    }

    /// 收起來之後：回到這趟分頁最上層，變成開一趟
    private func seeStartAgain(file: StaticString = #filePath, line: UInt = #line) {
        seeStartStep(1, file: file, line: line)
        XCTAssertTrue(tabButton("trip").isSelected, "收起來之後，不在這趟分頁", file: file, line: line)
        XCTAssertFalse(isThere("set-archive"), "收起來之後，還停在這趟的設定", file: file, line: line)
        XCTAssertFalse(isThere("open-settings"), "沒有這趟，不該還有這趟的設定", file: file, line: line)
    }

    /* ---------- 六列各開自己那一段 ---------- */

    func test01每一列開自己那一段() {
        openScene("plan")
        openTripSettings()
        waitRow("set-row-look", "東京 5 天", "沒取名字，要寫東京幾天")
        waitRow("set-row-ends", "中午前到、下午走", "幾點到、幾點走那一列沒有寫現在的")
        waitRow("set-row-stay", "還沒填", "沒填住宿名稱，要寫還沒填")
        waitRow("set-row-people", "兩個人", "幾個人那一列沒有寫兩個人")
        waitRow("set-row-style", "跟平常一樣", "沒選調整，要寫跟平常一樣")
        // inside 是那一段才有的；outside 是別段的，不該一起出來
        let rows: [(id: String, title: String, inside: [String], outside: [String])] = [
            (id: "set-row-look", title: "名字和封面", inside: [], outside: ["trip-range", "people-2", "tweak-easy"]),
            (
                id: "set-row-dates", title: "日期和天數", inside: ["trip-range", "settings-ends-where"],
                outside: ["arrive-am", "people-2", "tweak-easy"]
            ),
            (
                id: "set-row-ends", title: "幾點到、幾點走", inside: ["arrive-am", "leave-pm"],
                outside: ["trip-range", "stay-pick", "people-2", "tweak-easy"]
            ),
            (
                id: "set-row-stay", title: "住的地方", inside: ["stay-pick"],
                outside: ["trip-range", "arrive-am", "people-2", "tweak-easy"]
            ),
            (
                id: "set-row-people", title: "幾個人", inside: ["people-2", "people-4"],
                outside: ["trip-range", "arrive-am", "stay-pick", "tweak-easy"]
            ),
            (id: "set-row-style", title: "想怎麼玩", inside: ["tweak-easy"], outside: ["trip-range", "people-2"]),
        ]
        for row in rows {
            tapId(row.id)
            see("settings-save")
            seeSheetTitle(row.title)
            for id in row.inside { see(id) }
            for id in row.outside {
                XCTAssertFalse(isThere(id), "\(row.title)那一段不該有 \(id)")
            }
            pause()
            shot("\(row.id)-\(row.title)")
            closeSheetAndWait()
        }
        // 只是打開看：沒有多一步復原
        goBack()
        toTop()
        XCTAssertFalse(isThere("trip-undo"), "什麼都沒改，不該有復原")
    }

    /* ---------- 改了、復原 ---------- */

    func test02改幾個人再復原() {
        openScene("plan")
        openTripSettings()
        tapId("set-row-people")
        see("people-4")
        XCTAssertFalse(app.staticTexts["幾個人去"].exists, "半頁標題已經是幾個人，不該再有小標")
        tapId("people-4", inSheet: true)
        saveSheet()
        waitRow("set-row-people", "三四個人", "存了，那一列要寫選的那一顆的字")
        shot("改成三四個人")
        goBack()
        undoFromTitle()
        openTripSettings()
        waitRow("set-row-people", "兩個人", "復原之後沒有回到兩個人")
        shot("復原")
    }

    /// 幾點到、幾點走自己一列：改了照原本的規則提示只動頭尾兩天，存了能復原
    func test13改幾點走再復原() {
        openScene("plan")
        openTripSettings()
        tapId("set-row-ends")
        tapId("leave-eve", inSheet: true)
        see("settings-ends")
        XCTAssertFalse(isThere("settings-regen"), "只改幾點走，不該整趟重排")
        pause()
        shot("改成晚上走")
        saveSheet()
        waitRow("set-row-ends", "中午前到、晚上走", "存了，那一列沒有跟著改")
        waitRow("set-row-people", "兩個人", "只改幾點走，人數不該變")
        goBack()
        undoFromTitle()
        openTripSettings()
        waitRow("set-row-ends", "中午前到、下午走", "復原之後沒有回到下午走")
    }

    /// 住的地方自己一列：改住哪一帶照樣給「這趟不動」和「照新的重排」兩顆，存了能復原。
    /// 住哪一帶只有首爾有。test01 用東京，那幾格只出現在住的地方這一段，在這裡查
    func test14改住哪一帶再復原() {
        openScene("seoul-plan")
        openTripSettings()
        waitRow("set-row-look", "首爾 5 天", "沒取名字，要寫首爾幾天")
        waitRow("set-row-stay", "明洞一帶", "沒填住宿名稱，要寫住哪一帶")
        for (row, inside) in [("set-row-ends", "arrive-am"), ("set-row-people", "people-2")] {
            tapId(row)
            see(inside)
            XCTAssertFalse(isThere("base-C"), "\(row) 那一段不該有住哪一帶")
            closeSheetAndWait()
        }
        tapId("set-row-stay")
        see("base-C")
        see("stay-pick")
        for id in ["trip-range", "arrive-am", "people-2", "tweak-easy"] {
            XCTAssertFalse(isThere(id), "住的地方那一段不該有 \(id)")
        }
        pause()
        shot("首爾-住的地方")
        tapId("base-D", inSheet: true)
        see("settings-choice")
        see("settings-save-regen")
        saveSheet()
        let changed: Bool = waitUntil(timeout: 10) { !self.byId("set-row-stay").label.contains("明洞") }
        XCTAssertTrue(changed, "存了，住的地方沒有跟著改：\(byId("set-row-stay").label)")
        goBack()
        undoFromTitle()
        openTripSettings()
        waitRow("set-row-stay", "明洞一帶", "復原之後沒有回到明洞")
    }

    /// 改了這趟有什麼不一樣：給兩顆，存起來這趟不動、或照新的重排。沒接 AI 時只有首爾有第二顆（東京在 test08）
    func test03想怎麼玩_只存起來() {
        openScene("seoul-plan")
        openTripSettings()
        tapId("set-row-style")
        tapId("tweak-easy", inSheet: true)
        see("settings-choice")
        see("settings-save-regen")
        bring("settings-save-regen", inSheet: true)
        pause()
        shot("想怎麼玩-選了一個")
        saveSheet()
        waitRow("set-row-style", "想輕鬆一點", "存了，那一列沒有寫選了什麼")
        goBack()
        undoFromTitle()
        openTripSettings()
        waitRow("set-row-style", "跟平常一樣", "復原之後，選的還在")
    }

    /// 五天改成三天：先列出會換掉哪幾站。按先不要，改的還在表單上、行程沒動；按確定才存，一步復原。
    /// 用首爾看：東京放不下的會放進下次再來，不會列出來
    func test16改天數_先列出會換掉的站() {
        openScene("seoul-plan")
        openTripSettings()
        tapId("set-row-dates")
        see("settings-save")
        tapDay(dayISO(11), inSheet: true)
        tapDay(dayISO(13), inSheet: true)
        bring("settings-regen", inSheet: true)
        tapId("settings-save", inSheet: true)
        see("replan-go")
        let rule: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@", "replan-gone-")
        XCTAssertGreaterThan(app.descendants(matching: .any).matching(rule).count, 0, "沒有列出會換掉哪幾站")
        XCTAssertTrue(see("replan-note").label.contains("不會放進下次再來"), byId("replan-note").label)
        pause()
        shot("改天數-先列出來")
        tapId("replan-cancel", inSheet: true)
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("replan-go") }, "按了先不要，那一張沒有收掉")
        see("settings-regen")
        tapId("settings-save", inSheet: true)
        tapId("replan-go", inSheet: true)
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("settings-save") }, "按了確定，半頁沒有收掉")
        pause()
        goBack()
        see("day-tab-3")
        XCTAssertFalse(isThere("day-tab-4"), "改成三天，還有第 4 天")
        shot("改天數-重排好了")
        undoFromTitle()
        see("day-tab-5")
    }

    func test04取名字_標題跟著換() {
        openScene("plan")
        openTripSettings()
        tapId("set-row-look")
        see("settings-save")
        pause()
        // 這一段只有一格可以打字
        let field: XCUIElement = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 8), "名字和封面沒有取名字那一格")
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "點了取名字那一格，鍵盤沒有出來")
        // 最後按完成收鍵盤，存起來那一顆才不會被蓋住
        field.typeText("Kimchi\n")
        _ = waitUntil(timeout: 5) { !self.app.keyboards.firstMatch.exists }
        saveSheet()
        waitRow("set-row-look", "Kimchi", "存了，那一列沒有寫新的名字")
        goBack()
        seeTitle("Kimchi")
        shot("標題換了")
        undoFromTitle()
        seeTitle("東京 5 天")
    }

    /* ---------- 傳出去、貼進來、換一趟 ---------- */

    func test05傳給旅伴_貼行程_換一趟() {
        openScene("plan")
        openTripSettings()
        tapId("set-share")
        see("share-file")
        see("share-big")
        see("share-text")
        pause()
        shot("傳給旅伴看")
        closeSheetAndWait()

        tapId("set-paste")
        see("paste-text")
        pause()
        shot("貼上別處排好的行程")
        closeSheetAndWait()

        tapId("set-trips")
        seeTitle("我的旅行")
        see("trip-card-current")
        see("trips-new")
        pause()
        shot("換一趟")
        goBack()
        seeTitle("這趟的設定")

        // 存備份檔 2026-12-26 從這一頁拿掉了，只在「我」的備份。捲到最下面確認不在
        bring("set-archive")
        XCTAssertFalse(isThere("set-backup"), "這趟的設定不該再有存一份備份檔")
    }

    /* ---------- 收起來 ---------- */

    /// 一站都沒去過：放到我的旅行，提示條上按復原拿得回來
    /// 按復原之前要查開一趟那一頁對不對，雲端機器查完就超過 30 秒，所以提示條停久一點
    func test06收起來_用提示條復原() {
        openScene("plan", ["-uitest-notice-keep"])
        openTripSettings()
        bring("set-archive")
        XCTAssertTrue(anyElements(containing: "「我的旅行」找得回來").firstMatch.exists, "沒去過的那趟，下面要寫收到我的旅行")
        pause()
        shot("最下面")
        tapId("set-archive")
        seeStartAgain()
        let undo: XCUIElement = see("notice-undo")
        pause()
        shot("收起來之後")
        undo.tap()
        see("open-settings")
        see("day-tab-5")
        let back: Bool = waitUntil(timeout: 8) { !self.isThere("start-bar") }
        XCTAssertTrue(back, "復原了，還停在開一趟")
        seeTitle("東京 5 天")
        shot("復原")
    }

    /// 有去過的站：收進去過的地方。提示條過了，開一趟最下面那一顆也拿得回來
    func test07有去過的站收起來_從開一趟復原() {
        openScene("trip")
        openTripSettings()
        bring("set-archive")
        XCTAssertTrue(anyElements(containing: "「去過的地方」找得回來").firstMatch.exists, "有去過的站，下面要寫收到去過的地方")
        tapId("set-archive")
        seeStartAgain()
        bring("start-undo")
        pause()
        shot("開一趟的復原")
        tapId("start-undo")
        see("open-settings")
        see("day-tab-8")
        shot("復原")
    }

    /// 開新的一趟時，最下面那顆寫「回到哪天那趟」，不再寫「不排了」（2026-12-25）；按了回到原本那一趟
    func test15開新的一趟_回到原本那趟() {
        openScene("plan")
        openTripSettings()
        tapId("set-trips")
        // 現在這趟還沒走完，先問；按「先不要」留在這一頁、現在這趟還在（2026-12-26）
        tapId("trips-new")
        seeNewTripAsk().buttons["先不要"].tap()
        let closed: Bool = waitUntil(timeout: 10) { self.app.alerts.count == 0 }
        XCTAssertTrue(closed, "按了先不要，問的框沒有收掉")
        see("trip-card-current")
        tapId("trips-new")
        seeNewTripAsk().buttons["開新的一趟"].tap()
        seeStartStep(1)
        let back: XCUIElement = bring("start-return")
        XCTAssertTrue(back.label.hasPrefix("回到"), back.label)
        XCTAssertFalse(back.label.contains("不排了"), back.label)
        pause()
        shot("回到原本那趟")
        tapId("start-return")
        see("open-settings")
        see("day-tab-5")
        seeTitle("東京 5 天")
    }

    /* ---------- 東京、回來後 ---------- */

    /// 2026-12-26 起想怎麼玩每個城市都有。沒接 AI 時別的城市沒有東西能照著重排，只給存起來
    func test08東京也有想怎麼玩() {
        openScene("tokyo", ["-uitest-places"])
        openTripSettings()
        for id in [
            "set-row-look", "set-row-dates", "set-row-ends", "set-row-stay", "set-row-people", "set-row-style",
            "set-share", "set-archive",
        ] {
            see(id)
        }
        waitRow("set-row-style", "跟平常一樣", "沒選調整，要寫跟平常一樣")
        XCTAssertEqual(byId("set-row-stay").label, "住的地方，還沒填", "東京沒填住宿，右邊只寫還沒填，不該寫哪一帶")
        pause()
        shot("東京")
        tapId("set-row-stay")
        see("stay-pick")
        XCTAssertFalse(isThere("people-2"), "人數有自己的一列，不該在住的地方")
        XCTAssertFalse(isThere("base-C"), "東京沒有哪一帶可以選")
        pause()
        shot("東京-住的地方")
        closeSheetAndWait()
        tapId("set-row-style")
        tapId("tweak-easy", inSheet: true)
        see("settings-save")
        XCTAssertFalse(isThere("settings-save-regen"), "東京沒接 AI，不該有照新的重排")
        pause()
        shot("東京-想怎麼玩")
        saveSheet()
        waitRow("set-row-style", "想輕鬆一點", "存了，那一列沒有寫選了什麼")
    }

    /// 回來後沒有在這天加一站，順路清單改從這裡看、拿掉；不給排進第幾天
    func test09回來後_順路清單在這裡() {
        openScene("pool-done")
        XCTAssertFalse(isThere("day-add-1"), "已經回來了，不該有在這天加一站")
        openTripSettings()
        XCTAssertFalse(isThere("set-paste"), "已經回來了，不該有貼上行程")
        see("set-pool")
        bring("pool-remove-2")
        XCTAssertFalse(isThere("pool-plan-0"), "已經回來了，不該有排進第幾天")
        pause()
        shot("回來後-順路清單")
        tapId("pool-remove-0")
        let shorter: Bool = waitUntil(timeout: 8) { !self.isThere("pool-remove-2") }
        XCTAssertTrue(shorter, "拿掉一個，清單沒有變短")
        pause()
        shot("回來後-拿掉一個")
        goBack()
        undoFromTitle()
        openTripSettings()
        see("pool-remove-2")
        see("set-trips")
        see("set-archive")
    }

    /* ---------- 加一站半頁的順路清單 ---------- */

    /// 打字框空著才看得到；排進去的是打開半頁的那一天
    func test10加一站半頁_打字時順路清單收起來() {
        openScene("pool")
        // 旅途中打開會自己把天數捲到頂，等它捲完
        pause(2)
        openTripSettings()
        XCTAssertFalse(isThere("set-pool"), "還沒回來，順路清單在加一站半頁，不該放在這趟的設定")
        goBack()
        openAddSheet(3)
        XCTAssertTrue(see("pool-plan-0").label.contains("排進第 3 天"), byId("pool-plan-0").label)
        see("pool-remove-0")
        see("pool-remove-2")
        pause()
        shot("順路清單")
        let field: XCUIElement = fieldById("add-name")
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "點了打字框，鍵盤沒有出來")
        field.typeText("a")
        let hidden: Bool = waitUntil(timeout: 8) { !self.isThere("pool-remove-0") }
        XCTAssertTrue(hidden, "開始打字了，順路清單還在")
        shot("打了字")
        fieldById("add-name").typeText(XCUIKeyboardKey.delete.rawValue)
        see("pool-remove-0")
    }

    /* ---------- 更多退場 ---------- */

    func test11到處都沒有更多() {
        openScene("plan")
        XCTAssertFalse(isThere("open-more"), "這趟分頁還有更多")
        openTripSettings()
        XCTAssertFalse(isThere("open-more"), "這趟的設定還有更多")
        for key in ["today", "guide", "ask", "me"] {
            openTab(key)
            pause()
            XCTAssertFalse(isThere("open-more"), "\(key) 分頁還有更多")
        }
    }

    /* ---------- 大字 ---------- */

    /// 這趟的設定那一頁的深色大字在 SceneMoveUITests，這裡拍打開的半頁
    func test12深色大字_半頁() {
        openScene("plan", bigDark)
        openTripSettings()
        for id in ["set-row-dates", "set-row-ends", "set-row-stay", "set-row-people", "set-row-style"] {
            tapId(id)
            see("settings-save")
            pause()
            shot("深色大字-\(id)")
            bring("settings-save", inSheet: true)
            pause()
            shot("深色大字-\(id)-最下面")
            closeSheetAndWait()
        }
        // 住哪一帶那幾格只有首爾有，大字也要看一次
        openScene("seoul-plan", bigDark)
        openTripSettings()
        tapId("set-row-stay")
        see("base-C")
        pause()
        shot("深色大字-首爾-住的地方")
        bring("settings-save", inSheet: true)
        pause()
        shot("深色大字-首爾-住的地方-最下面")
        closeSheetAndWait()
    }
}
