import XCTest

/// 調整這天半頁（介面重新規劃片 3，2026-12-24）。app 在 Sheets/DaySheet.swift、Components/RainRow.swift、ReplanDayRow.swift。
/// 六個動作各按一次、每次用標題旁的復原退回；下雨沒得換；訂好的站不拿；東京、回來後、過去的天各少哪幾樣。
/// 每一種改法的規則在 RadishCore 的 PlanEditsTests、ReplanDayTests、RainSwapTests，換了哪幾站的標記在 FeelUITests。
/// 進法（openDaySheet、showDay、undoFromTitle）在 SceneShared.swift；場景 day-adjust、day-booked、day-indoor 在 App/UITestScenes+Trip.swift
final class DaySheetUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "DaySheet-" + method
    }

    private let bigDark: [String] = [
        "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
    ]

    /// 場景 day-adjust 第 2 天的三站，照順序
    private let dayTwo: [String] = ["stop-row-p0", "stop-row-p25", "stop-row-p21"]

    /* ---------- 小工具 ---------- */

    /// 現在看的這一天由上到下是哪幾站（stop-row-站代號）
    private func stopIds() -> [String] {
        let rule: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-")
        let rows: XCUIElementQuery = app.descendants(matching: .any).matching(rule)
        var out: [String] = []
        for row in rows.allElementsBoundByIndex {
            let id: String = row.identifier
            if !out.contains(id) { out.append(id) }
        }
        return out
    }

    /// 等這一天的站變成這幾個、這個順序
    private func waitStops(
        _ want: [String], _ why: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        pause()
        let ok: Bool = waitUntil(timeout: 10) { self.stopIds() == want }
        XCTAssertTrue(ok, "\(why)：\(stopIds())", file: file, line: line)
    }

    /// 等畫面上有含這段字的東西。提示條的字用這個認
    private func seeSaid(_ part: String, file: StaticString = #filePath, line: UInt = #line) {
        let hit: XCUIElement = anyElements(containing: part).firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 12), "沒看到「\(part)」", file: file, line: line)
    }

    /// 等調整這天半頁自己收掉
    private func daySheetGone(file: StaticString = #filePath, line: UInt = #line) {
        let gone: Bool = waitUntil(timeout: 10) { !self.isThere("day-sheet-when") }
        XCTAssertTrue(gone, "做完了，調整這天半頁沒有收掉", file: file, line: line)
    }

    /// 沒有東西可以復原：標題旁邊沒有那一顆
    private func noUndo(_ why: String, file: StaticString = #filePath, line: UInt = #line) {
        let gone: Bool = waitUntil(timeout: 6) { !self.isThere("trip-undo") }
        XCTAssertTrue(gone, why, file: file, line: line)
    }

    /// 復原一次就回到場景原本的三站，而且沒有多留一步
    private func undoToStart(_ what: String, file: StaticString = #filePath, line: UInt = #line) {
        undoFromTitle(file: file, line: line)
        waitStops(dayTwo, "\(what)按了復原，第 2 天沒有回到原本的樣子", file: file, line: line)
        noUndo("\(what)只做了一次，復原之後不該還有下一步", file: file, line: line)
    }

    /// 開場景 day-adjust，切到第 2 天，還沒動過
    private func openAdjust(_ extra: [String] = []) {
        openScene("day-adjust", extra)
        showDay(2)
        waitStops(dayTwo, "場景的第 2 天不是固定的那三站")
        noUndo("還沒動過，標題旁邊不該有復原")
    }

    /// 「整天跟別天對調」右邊那顆選單。識別碼掛在整列上，文字也帶著，要點的是按鈕，用念出來的字找
    private func openSwapDayMenu(file: StaticString = #filePath, line: UInt = #line) {
        bring("day-swap-day", inSheet: true, file: file, line: line)
        tapButton("整天跟別天對調：選一天", file: file, line: line)
        pause()
    }

    /* ---------- 半頁有什麼 ---------- */

    func test01半頁的排法_出發前() {
        openAdjust()
        openDaySheet(2)
        let title: XCUIElement = app.staticTexts.matching(named("調整第 2 天")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 8), "半頁的標題沒有寫是第幾天")
        let when: String = see("day-sheet-when").label
        XCTAssertTrue(when.contains("3 站"), "副標沒有寫這天幾站：\(when)")
        XCTAssertTrue(see("day-sheet-tip").label.contains("右邊的「改」"), "沒有講刪一站、換一站要去哪裡按")
        // 由上到下：只動這天的四列、重排這一天、整趟換一版
        let ids: [String] = [
            "day-light", "day-rain", "day-swap-half", "day-swap-day", "day-replan", "trip-shuffle",
        ]
        var last: CGFloat = -1
        for id in ids {
            let box: CGRect = see(id).frame
            if !placed(box) { continue }
            XCTAssertGreaterThan(box.minY, last, "\(id) 排的位置不對")
            last = box.minY
        }
        XCTAssertTrue(byId("day-light").label.contains("景福宮"), "排輕一點要先講是哪一站：\(byId("day-light").label)")
        // 景福宮（露天名單上的）和首爾林（戶外）兩站
        XCTAssertTrue(byId("day-rain").label.contains("會換掉 2 站"), "下雨那一列要先講換幾站：\(byId("day-rain").label)")
        XCTAssertTrue(
            byId("trip-shuffle").label.contains("鎖住、訂好的站不會動"), byId("trip-shuffle").label)
        pause()
        shot("出發前")
        closeSheetAndWait()
        noUndo("只是打開看，不該多一步復原")
    }

    /* ---------- 六個動作，各按一次、各退一次 ---------- */

    /// 不是今天的天也能排輕一點，提示條要照實講是第幾天
    func test02排輕一點_下雨_上午下午對調_各自復原() {
        openAdjust()

        openDaySheet(2)
        tapId("day-light", inSheet: true)
        daySheetGone()
        seeSaid("第 2 天的主要景點「景福宮」先放到下次再來")
        waitStops(["stop-row-p25", "stop-row-p21"], "排輕一點要拿掉景福宮，其他兩站不動")
        shot("排輕一點-第2天")
        undoToStart("排輕一點")

        openDaySheet(2)
        tapId("day-rain", inSheet: true)
        see("rain-go")
        pause()
        shot("下雨-先列出來")
        byId("rain-go").tap()
        daySheetGone()
        seeSaid("換上的都在室內")
        pause()
        let dry: [String] = stopIds()
        XCTAssertFalse(dry.contains("stop-row-p25"), "下雨換室內，首爾林還在：\(dry)")
        XCTAssertFalse(dry.contains("stop-row-p0"), "下雨換室內，景福宮還在：\(dry)")
        XCTAssertTrue(dry.contains("stop-row-p21"), "弘大的夜晚不是會換的站，不該動：\(dry)")
        XCTAssertEqual(dry.count, 3, "一站換一站，站數不該變：\(dry)")
        shot("下雨-換好了")
        undoToStart("下雨換室內")

        openDaySheet(2)
        tapId("day-swap-half", inSheet: true)
        daySheetGone()
        seeSaid("第 2 天上午和下午對調了")
        waitStops(["stop-row-p25", "stop-row-p0", "stop-row-p21"], "上午和下午沒有對調，或動到晚上了")
        shot("上午下午對調")
        undoToStart("上午下午對調")
    }

    func test03整天對調_重排這天_整趟換一版_各自復原() {
        openAdjust()

        openDaySheet(2)
        openSwapDayMenu()
        shot("整天對調-選一天")
        // 後面那個空白是選單的寫法「第 3 天 1/10（日）」，天數切換和標題寫的是「第 3 天，」「第 3 天・」
        tapButton(containing: "第 3 天 ")
        daySheetGone()
        seeSaid("第 2 天跟第 3 天對調了")
        pause()
        XCTAssertFalse(stopIds().contains("stop-row-p0"), "整天對調之後，景福宮還在第 2 天")
        showDay(3)
        see("stop-row-p0")
        shot("整天對調-第3天")
        showDay(2)
        undoToStart("整天對調")

        openDaySheet(2)
        tapId("day-replan", inSheet: true)
        daySheetGone()
        seeSaid("第 2 天重排好了")
        pause()
        XCTAssertNotEqual(stopIds(), dayTwo, "講重排好了，第 2 天卻跟原本一樣")
        shot("重排這一天")
        undoToStart("重排這一天")

        // 半頁先收，大約 0.4 秒後清單才翻、提示條才出來
        openDaySheet(2)
        tapId("trip-shuffle", inSheet: true)
        daySheetGone()
        seeSaid("站，條件一樣")
        pause(2)
        shot("整趟換一版")
        undoToStart("整趟換一版")
    }

    /* ---------- 做不了的時候 ---------- */

    /// 第 2 天是美術館、星空圖書館、南大門市場（吃的），沒有下雨會想換掉的站：按了只講原因，半頁留著，不多一步復原
    func test04下雨沒得換_只講原因() {
        openScene("day-indoor")
        showDay(2)
        let before: [String] = stopIds()
        openDaySheet(2)
        XCTAssertFalse(byId("day-rain").label.contains("會換掉"), "沒得換，不該寫會換掉幾站")
        tapId("day-rain", inSheet: true)
        seeSaid("這天沒有我會幫你換的站，行程沒動")
        XCTAssertFalse(isThere("rain-go"), "沒得換，不該開確認那一張")
        XCTAssertTrue(byId("day-sheet-when").exists, "沒得換，半頁要留著")
        XCTAssertFalse(isThere("notice-undo"), "什麼都沒動，提示條不該有復原")
        pause()
        shot("下雨-沒得換")
        closeSheetAndWait()
        noUndo("沒得換，不該多出一步復原")
        XCTAssertEqual(stopIds(), before, "沒得換，行程不該動")
    }

    /// 第 2 天上午昌德宮（標訂好了）、下午景福宮：先不去的是景福宮；只剩訂好的主要景點，那一列就不出現
    func test05排輕一點不拿訂好的站() {
        openScene("day-booked")
        showDay(2)
        waitStops(["stop-row-p6", "stop-row-p0"], "場景的第 2 天不是昌德宮、景福宮")
        openDaySheet(2)
        let light: String = see("day-light").label
        XCTAssertTrue(light.contains("景福宮"), "要先不去的應該是景福宮：\(light)")
        XCTAssertFalse(light.contains("昌德宮"), "昌德宮訂好了，不能拿：\(light)")
        pause()
        shot("訂好的在前面")
        tapId("day-light", inSheet: true)
        daySheetGone()
        waitStops(["stop-row-p6"], "排輕一點之後，要剩下訂好的昌德宮")
        openDaySheet(2)
        XCTAssertFalse(isThere("day-light"), "只剩訂好的那一站，不該還有排輕一點")
        pause()
        shot("只剩訂好的")
        closeSheetAndWait()
        undoFromTitle()
        waitStops(["stop-row-p6", "stop-row-p0"], "復原之後景福宮沒有回來")
    }

    /* ---------- 哪些城市、哪些天沒有 ---------- */

    func test06東京沒有下雨和整趟換一版() {
        openScene("tokyo", ["-uitest-places"])
        openDaySheet(2)
        see("day-swap-half")
        see("day-replan")
        XCTAssertFalse(isThere("day-rain"), "東京沒有室內點的資料，不該有下雨那一列")
        XCTAssertFalse(isThere("trip-shuffle"), "東京沒有哪一版可以換，不該有整趟換一版")
        pause()
        shot("東京")
    }

    func test07回來後沒有調整這天() {
        openScene("done")
        for d in [1, 5] {
            showDay(d)
            XCTAssertFalse(isThere("day-adjust-\(d)"), "已經回來了，第 \(d) 天不該有調整這天")
        }
        pause()
        shot("回來後")
    }

    /// 旅途中第 2 天：第 1 天過了沒有那一顆，今天和之後的天有
    func test08旅途中過去的天沒有_今天有() {
        openScene("trip")
        // 旅途中打開會自己把天數捲到頂，等它捲完
        pause(2)
        openDaySheet(2)
        // 有去過的站：整趟重排會把去過的紀錄洗掉，不給換
        XCTAssertFalse(isThere("trip-shuffle"), "有去過的站，不該有整趟換一版")
        pause()
        shot("旅途中的今天")
        closeSheetAndWait()
        showDay(3)
        see("day-adjust-3")
        showDay(1)
        XCTAssertFalse(isThere("day-adjust-1"), "第 1 天過了，不該有調整這天")
        pause()
        shot("旅途中-過去的天")
    }

    /* ---------- 大字 ---------- */

    func test09深色大字() {
        openAdjust(bigDark)
        bring("day-adjust-2")
        let head: CGRect = see("day-head-2").frame
        let button: CGRect = byId("day-adjust-2").frame
        XCTAssertGreaterThan(button.minY, head.midY, "大字放不下一排，調整這天要換到標題下面")
        pause()
        shot("深色大字-標題列")
        openDaySheet(2)
        shot("深色大字-半頁")
        bring("day-swap-day", inSheet: true)
        pause()
        shot("深色大字-半頁-對調")
        bring("trip-shuffle", inSheet: true)
        pause()
        shot("深色大字-半頁-最下面")
    }
}
