import XCTest

/// 調整這天半頁（介面重新規劃片 3，2026-12-24）。app 在 Sheets/DaySheet.swift、Components/RainRow.swift、ReplanDayRow.swift。
/// 重排這一天先列出會換掉誰、排順序在 test03、test10、test11。
/// 六個動作各按一次、每次用標題旁的復原退回；下雨沒得換；訂好的站不拿；東京、回來後、過去的天各少哪幾樣。
/// 每一種改法的規則在 RadishCore 的 PlanEditsTests、ReplanDayTests、RainSwapTests，換了哪幾站的標記在 FeelUITests。
/// 進法（openDaySheet、showDay、undoFromTitle）在 SceneShared.swift；場景 day-adjust、day-booked 是東京的，在 App/UITestScenes+Tokyo.swift；
/// 手機換室內、手機重排會換掉站、整趟換一版只有首爾有，用 seoul-day-adjust、seoul-day-indoor（App/UITestScenes+Trip.swift）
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

    /// 現在開的場景第 2 天原本的三站，照順序。openAdjust、openSeoulAdjust 會換
    private var dayTwo: [String] = []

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

    /// 東京，場景 day-adjust：第 2 天淺草寺、上野公園、新宿黃金街，還沒動過
    private func openAdjust(_ extra: [String] = []) {
        dayTwo = ["stop-row-tk-asakusa", "stop-row-tk-ueno", "stop-row-tk-golden"]
        openDayTwo("day-adjust", extra)
    }

    /// 首爾，場景 seoul-day-adjust：第 2 天景福宮、首爾林、弘大的夜晚，還沒動過
    private func openSeoulAdjust(_ extra: [String] = []) {
        dayTwo = ["stop-row-p0", "stop-row-p25", "stop-row-p21"]
        openDayTwo("seoul-day-adjust", extra)
    }

    private func openDayTwo(_ scene: String, _ extra: [String]) {
        openScene(scene, extra)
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

    /// 半頁那幾列由上到下照這個順序
    private func inOrder(_ ids: [String], file: StaticString = #filePath, line: UInt = #line) {
        var last: CGFloat = -1
        for id in ids {
            let box: CGRect = see(id, file: file, line: line).frame
            if !placed(box) { continue }
            XCTAssertGreaterThan(box.minY, last, "\(id) 排的位置不對", file: file, line: line)
            last = box.minY
        }
    }

    /// 重排之前列出來會換掉的站，換成清單那一列的識別碼（stop-row-站代號）
    private func replanGone(file: StaticString = #filePath, line: UInt = #line) -> [String] {
        see("replan-go", file: file, line: line)
        let head: String = "replan-gone-"
        let rule: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@", head)
        var out: [String] = []
        for row in app.descendants(matching: .any).matching(rule).allElementsBoundByIndex {
            let id: String = "stop-row-" + row.identifier.dropFirst(head.count)
            if !out.contains(id) { out.append(id) }
        }
        return out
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
        // 由上到下：只動這天的五列、重排這一天
        let rows: [String] = ["day-light", "day-rain", "day-order", "day-swap-half", "day-swap-day", "day-replan"]
        inOrder(rows)
        XCTAssertTrue(byId("day-light").label.contains("淺草寺"), "排輕一點要先講是哪一站：\(byId("day-light").label)")
        XCTAssertFalse(isThere("trip-shuffle"), "東京沒有哪一版可以換，不該有整趟換一版")
        pause()
        shot("出發前")
        closeSheetAndWait()
        noUndo("只是打開看，不該多一步復原")

        // 首爾最下面多一列整趟換一版，下雨那一列先講會換掉幾站
        openSeoulAdjust()
        openDaySheet(2)
        inOrder(rows + ["trip-shuffle"])
        XCTAssertTrue(byId("day-light").label.contains("景福宮"), "排輕一點要先講是哪一站：\(byId("day-light").label)")
        // 景福宮（露天名單上的）和首爾林（戶外）兩站
        XCTAssertTrue(byId("day-rain").label.contains("會換掉 2 站"), "下雨那一列要先講換幾站：\(byId("day-rain").label)")
        XCTAssertTrue(
            byId("trip-shuffle").label.contains("鎖住、訂好的站不會動"), byId("trip-shuffle").label)
        pause()
        shot("出發前-首爾")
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
        seeSaid("第 2 天的主要景點「淺草寺」先放到下次再來")
        waitStops(["stop-row-tk-ueno", "stop-row-tk-golden"], "排輕一點要拿掉淺草寺，其他兩站不動")
        shot("排輕一點-第2天")
        undoToStart("排輕一點")

        openDaySheet(2)
        tapId("day-swap-half", inSheet: true)
        daySheetGone()
        seeSaid("第 2 天上午和下午對調了")
        waitStops(["stop-row-tk-ueno", "stop-row-tk-asakusa", "stop-row-tk-golden"], "上午和下午沒有對調，或動到晚上了")
        shot("上午下午對調")
        undoToStart("上午下午對調")

        // 沒接 AI、手機自己換室內的只有首爾
        openSeoulAdjust()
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
        XCTAssertFalse(stopIds().contains("stop-row-tk-asakusa"), "整天對調之後，淺草寺還在第 2 天")
        showDay(3)
        see("stop-row-tk-asakusa")
        shot("整天對調-第3天")
        showDay(2)
        undoToStart("整天對調")

        // 沒接 AI 時，重排會換掉站、整趟換一版都只有首爾有
        openSeoulAdjust()

        openDaySheet(2)
        tapId("day-replan", inSheet: true)
        // 先列出會換掉哪幾站，按先不要什麼都不變
        let gone: [String] = replanGone()
        shot("重排這一天-先列出來")
        tapId("replan-cancel", inSheet: true)
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("replan-go") }, "按了先不要，那一張沒有收掉")
        closeSheetAndWait()
        waitStops(dayTwo, "按了先不要，第 2 天卻變了")
        noUndo("按了先不要，不該多一步復原")

        openDaySheet(2)
        tapId("day-replan", inSheet: true)
        XCTAssertFalse(gone.isEmpty, "沒有列出會換掉哪幾站")
        let listed: [String] = replanGone()
        tapId("replan-go", inSheet: true)
        daySheetGone()
        seeSaid("第 2 天重排好了")
        pause()
        let left: [String] = stopIds()
        for id in listed {
            XCTAssertFalse(left.contains(id), "列了會換掉 \(id)，換好卻還在：\(left)")
        }
        for id in dayTwo where !listed.contains(id) {
            XCTAssertTrue(left.contains(id), "\(id) 不見了，換之前沒有列：\(listed)")
        }
        pause()
        XCTAssertNotEqual(stopIds(), dayTwo, "講重排好了，第 2 天卻跟原本一樣")
        shot("重排這一天")
        undoToStart("重排這一天")

        // 半頁先收，大約 0.4 秒後清單才翻、提示條才出來
        openDaySheet(2)
        tapId("trip-shuffle", inSheet: true)
        daySheetGone()
        // 會拿掉站就先列出來；剛好只移位置的版本不會問
        var said: String = "站，條件一樣"
        if has("replan-go", 8) {
            // 標題講拿掉幾站、換上幾站，換完的提示條要是同一組數字
            let title: XCUIElement = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "拿掉 ")).firstMatch
            XCTAssertTrue(title.waitForExistence(timeout: 5), "標題沒有講拿掉幾站")
            said = title.label + "，條件一樣"
            shot("整趟換一版-先列出來")
            tapId("replan-go", inSheet: true)
        }
        seeSaid(said)
        pause(2)
        shot("整趟換一版")
        undoToStart("整趟換一版")
    }

    /* ---------- 排順序（2026-12-26） ---------- */

    /// 按住那一站右邊系統的把手，拖到另一列的上緣。to 是那一列的識別碼
    /// calm：拖慢一點、停久一點再放，機器慢的時候也跟得上
    private func dragHandle(
        _ id: String, above to: String, calm: Bool = false, file: StaticString = #filePath, line: UInt = #line
    ) {
        let from: CGRect = see(id, file: file, line: line).frame
        let target: CGRect = see(to, file: file, line: line).frame
        let origin: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
        // 把手在清單最右邊：離螢幕右緣是半頁的邊距加把手的一半
        let x: CGFloat = app.frame.maxX - 42
        let a: XCUICoordinate = origin.withOffset(CGVector(dx: x, dy: from.midY))
        let b: XCUICoordinate = origin.withOffset(CGVector(dx: x, dy: target.minY))
        a.press(forDuration: 0.6, thenDragTo: b, withVelocity: calm ? XCUIGestureVelocity(rawValue: 100) : .slow, thenHoldForDuration: calm ? 2 : 0.5)
        pause()
    }

    /// 上野公園從下午拖到上午、排在淺草寺前面，按好才套上去，一步復原
    func test10排順序_拖到別的時段再復原() {
        openAdjust()
        openDaySheet(2)
        tapId("day-order", inSheet: true)
        see("order-go")
        for part in ["am", "pm", "eve"] { see("order-head-\(part)") }
        pause()
        shot("排順序")
        dragHandle("order-stop-tk-ueno", above: "order-stop-tk-asakusa")
        let moved: Bool = waitUntil(timeout: 10) {
            self.byId("order-stop-tk-ueno").frame.minY < self.byId("order-stop-tk-asakusa").frame.minY
        }
        XCTAssertTrue(moved, "上野公園沒有排到淺草寺前面")
        XCTAssertTrue(byId("order-head-pm").label.contains("空著"), "下午搬空了：\(byId("order-head-pm").label)")
        shot("排順序-拖好了")
        byId("order-go").tap()
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("order-go") }, "按了好，半頁沒有收掉")
        seeSaid("第 2 天的順序排好了")
        waitStops(["stop-row-tk-ueno", "stop-row-tk-asakusa", "stop-row-tk-golden"], "清單沒有照排好的順序")
        undoToStart("排順序")
    }

    /// 同一站上下各拖四次，每次都要真的排過去，不能卡在半空（2026-12-28 三次中兩次）
    func test13排順序_連拖八次() {
        dragEightTimes(calm: false)
    }

    /// 跟上一條一樣，只是拖慢一點、停久一點再放
    func test14排順序_慢慢連拖八次() {
        dragEightTimes(calm: true)
    }

    /// 一打開就往下拖：淺草寺從上午拖到晚上的標題那裡，要離開上午
    func test15排順序_一打開就往下拖() {
        openAdjust()
        openDaySheet(2)
        tapId("day-order", inSheet: true)
        see("order-go")
        pause()
        dragHandle("order-stop-tk-asakusa", above: "order-head-eve", calm: true)
        let moved: Bool = waitUntil(timeout: 10) {
            self.byId("order-stop-tk-asakusa").frame.minY > self.byId("order-stop-tk-ueno").frame.minY
        }
        shot("排順序-往下拖好了")
        XCTAssertTrue(moved, "淺草寺沒有排到上野公園後面")
    }

    private func dragEightTimes(calm: Bool) {
        openAdjust()
        openDaySheet(2)
        tapId("day-order", inSheet: true)
        see("order-go")
        pause()
        let isAbove: () -> Bool = {
            self.byId("order-stop-tk-ueno").frame.minY < self.byId("order-stop-tk-asakusa").frame.minY
        }
        var stuck: [Int] = []
        for n in 1...8 {
            let up: Bool = !isAbove()
            dragHandle("order-stop-tk-ueno", above: up ? "order-stop-tk-asakusa" : "order-head-eve", calm: calm)
            if !waitUntil(timeout: 10, { isAbove() == up }) {
                stuck.append(n)
                shot("排順序-第\(n)次沒排過去")
            }
        }
        XCTAssertTrue(stuck.isEmpty, "8 次裡第 \(stuck) 次沒排過去")
    }

    /// 沒拖過就按好：只關掉，不多一步復原。順便拍深色大字
    func test11排順序_沒變就不動_深色大字() {
        openAdjust(bigDark)
        openDaySheet(2)
        tapId("day-order", inSheet: true)
        see("order-go")
        pause()
        shot("深色大字-排順序")
        byId("order-go").tap()
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("order-go") }, "按了好，半頁沒有收掉")
        noUndo("沒有變，不該多一步復原")
        waitStops(dayTwo, "沒有拖過，順序卻變了")
    }

    /* ---------- 做不了的時候 ---------- */

    /// 第 2 天是美術館、星空圖書館、南大門市場（吃的），沒有下雨會想換掉的站：按了只講原因，半頁留著，不多一步復原
    func test04下雨沒得換_只講原因() {
        openScene("seoul-day-indoor")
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

    /// 東京第 2 天上午澀谷天空（標訂好了）、下午淺草寺，都是主要景點：先不去的是淺草寺；只剩訂好的主要景點，那一列就不出現
    func test05排輕一點不拿訂好的站() {
        openScene("day-booked")
        showDay(2)
        waitStops(["stop-row-tk-sky", "stop-row-tk-asakusa"], "場景的第 2 天不是澀谷天空、淺草寺")
        openDaySheet(2)
        let light: String = see("day-light").label
        XCTAssertTrue(light.contains("淺草寺"), "要先不去的應該是淺草寺：\(light)")
        XCTAssertFalse(light.contains("澀谷天空"), "澀谷天空訂好了，不能拿：\(light)")
        pause()
        shot("訂好的在前面")
        tapId("day-light", inSheet: true)
        daySheetGone()
        waitStops(["stop-row-tk-sky"], "排輕一點之後，要剩下訂好的澀谷天空")
        openDaySheet(2)
        XCTAssertFalse(isThere("day-light"), "只剩訂好的那一站，不該還有排輕一點")
        pause()
        shot("只剩訂好的")
        closeSheetAndWait()
        undoFromTitle()
        waitStops(["stop-row-tk-sky", "stop-row-tk-asakusa"], "復原之後淺草寺沒有回來")
    }

    /* ---------- 哪些城市、哪些天沒有 ---------- */

    func test06東京有下雨_沒有整趟換一版() {
        openScene("tokyo", ["-uitest-places"])
        openDaySheet(2)
        see("day-swap-half")
        see("day-replan")
        see("day-rain")
        XCTAssertFalse(isThere("trip-shuffle"), "東京沒有哪一版可以換，不該有整趟換一版")
        pause()
        shot("東京")
        // 三站都是自己加的，不能換：按了只講原因，行程不動，也不多一步復原
        tapId("day-rain", inSheet: true)
        seeSaid("這天的站都換不動")
        XCTAssertFalse(isThere("rain-ask-go"), "沒有站可以換，不該開請 AI 換的那一張")
        shot("東京-下雨換不動")
        closeSheetAndWait()
        noUndo("什麼都沒換，不該多出一步復原")
    }

    /// AI 排的行程、叫得到 AI：已經有「請 AI 重排」，不放整趟換一版；別列照舊
    func test12AI排的沒有整趟換一版() {
        openScene("whole-done", ["-uitest-dest", "key", "-uitest-agreed"])
        openDaySheet(2)
        see("day-replan")
        XCTAssertFalse(isThere("trip-shuffle"), "有請 AI 重排了，不該再有整趟換一版")
        pause()
        shot("AI排的")

        // 東京本來就沒有整趟換一版。首爾沒接 AI 時有，接了要收掉
        openScene("seoul-plan", ["-uitest-dest", "key", "-uitest-agreed"])
        openDaySheet(2)
        see("day-replan")
        XCTAssertFalse(isThere("trip-shuffle"), "首爾接了 AI，不該再有整趟換一版")
        shot("首爾接了AI")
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
        pause()
        shot("旅途中的今天")
        closeSheetAndWait()
        showDay(3)
        see("day-adjust-3")
        showDay(1)
        XCTAssertFalse(isThere("day-adjust-1"), "第 1 天過了，不該有調整這天")
        pause()
        shot("旅途中-過去的天")

        // 有去過的站：整趟重排會把去過的紀錄洗掉，不給換。東京本來就沒有這一列，用首爾看
        openScene("seoul-trip")
        pause(2)
        openDaySheet(2)
        see("day-replan")
        XCTAssertFalse(isThere("trip-shuffle"), "有去過的站，不該有整趟換一版")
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
        bring("day-replan", inSheet: true)
        pause()
        shot("深色大字-半頁-最下面")

        // 首爾最下面多一列整趟換一版
        openSeoulAdjust(bigDark)
        openDaySheet(2)
        bring("trip-shuffle", inSheet: true)
        pause()
        shot("深色大字-半頁-首爾-最下面")
    }
}
