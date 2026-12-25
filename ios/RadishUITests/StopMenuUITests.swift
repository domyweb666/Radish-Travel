import XCTest

/// 改這一站（2026-12-24 介面重新規劃片 2，Sheets/StopMenuSheet.swift）：從這趟頁的站列進去。
/// 列右邊的「⋯」（stop-more-<站代號>）或長按那一列開半頁；換一個、移動、訂好了、鎖住、這站不去各走一次，
/// 都用標題旁的「復原」（trip-undo）退回來。從一站頁右上角進去的在 SceneStopOnePageUITests，三張牌的細節在 SwapCardsUITests。
/// 場景 lock：第 2 天上午 p28、下午明洞逛街（p10）、晚上 p29，都不用先訂、都沒鎖。
/// 場景 book、book-booked：第 2 天上午景福宮（p0，不用先訂）、下午昌德宮與後苑（p6，要先訂）
final class StopMenuUITests: SceneUITestCase {
    /* ---------- 走法 ---------- */

    /// 開場景，切到第 2 天
    private func openDayTwo(_ scene: String, _ extra: [String] = []) {
        openScene(scene, extra)
        showDay(2)
    }

    /// 按那一列右邊的「⋯」，等改這一站半頁出來
    private func openRowMenu(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        tapId("stop-more-\(id)", file: file, line: line)
        see("stop-menu-when", file: file, line: line)
        pause(0.6)
    }

    /// 等那個識別碼不見。先停一下讓半頁收完再問：正在收的時候問，慢的機器一次要十幾秒
    private func waitGone(_ id: String, _ message: String, file: StaticString = #filePath, line: UInt = #line) {
        pause()
        let gone: Bool = waitUntil(timeout: 10) { !self.isThere(id) }
        XCTAssertTrue(gone, message, file: file, line: line)
    }

    /// 按改這一站半頁裡會換成另一張半頁的那一列：舊的收掉、新的升起來，中間先不問畫面，再等新的那張的 next 出來
    private func openNext(_ id: String, _ next: String, file: StaticString = #filePath, line: UInt = #line) {
        tapId(id, inSheet: true, file: file, line: line)
        pause(2)
        see(next, file: file, line: line)
    }

    /// 等那一列念的字有（或沒有）這一段
    private func waitRow(
        _ id: String, has word: String, _ wanted: Bool = true, file: StaticString = #filePath, line: UInt = #line
    ) {
        let row: XCUIElement = see("stop-row-\(id)", file: file, line: line)
        let ok: Bool = waitUntil(timeout: 8) { row.exists && row.label.contains(word) == wanted }
        let now: String = row.exists ? row.label : "那一列不見了"
        XCTAssertTrue(ok, "\(id) 那一列\(wanted ? "要有" : "不該有")「\(word)」：\(now)", file: file, line: line)
    }

    /// 改這一站半頁裡那個鎖住的開關
    private func lockSwitch(file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        bring("stop-menu-lock", inSheet: true, file: file, line: line)
        let toggle: XCUIElement = app.switches["stop-menu-lock"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "改這一站沒看到鎖住的開關", file: file, line: line)
        return toggle
    }

    /// 從那一列開半頁，打開鎖住，關掉半頁
    private func lockFromRow(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        openRowMenu(id, file: file, line: line)
        let toggle: XCUIElement = lockSwitch(file: file, line: line)
        XCTAssertEqual(toggle.value as? String, "0", "預設不鎖", file: file, line: line)
        // 點右邊的開關本身，點到字不一定會切（跟 SceneLockUITests 同一個做法）
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        let on: Bool = waitUntil(timeout: 5) { (toggle.value as? String) == "1" }
        XCTAssertTrue(on, "點了鎖住，開關沒有打開", file: file, line: line)
        closeSheetAndWait(file: file, line: line)
    }

    /// 移站半頁點一格：格子在中間那塊捲，要整格在下面那塊字的上面才按
    private func pickMoveCell(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let cell: XCUIElement = see(id, file: file, line: line)
        let floor: CGFloat = see("move-summary", file: file, line: line).frame.minY
        for _ in 0..<6 {
            if cell.frame.maxY <= floor { break }
            drag(0.6, 0.48)
        }
        XCTAssertLessThanOrEqual(cell.frame.maxY, floor, "\(id) 沒有整格露出來", file: file, line: line)
        cell.tap()
        pause()
    }

    /// 訂的時間那一頁的兩個輪：第一個幾點、第二個幾分（24 小時制，沒有上午下午那一輪）
    private func timeWheel(_ at: Int, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let wheel: XCUIElement = app.pickerWheels.element(boundBy: at)
        XCTAssertTrue(wheel.waitForExistence(timeout: 8), "訂的時間沒有第 \(at + 1) 個輪", file: file, line: line)
        return wheel
    }

    /// 訂的時間那一頁：把滾輪轉到 hour 點 minute 分（都照輪上寫的字給，例 "18"、"30"）
    private func spinTime(_ hour: String, _ minute: String, file: StaticString = #filePath, line: UInt = #line) {
        timeWheel(0, file: file, line: line).adjust(toPickerWheelValue: hour)
        timeWheel(1, file: file, line: line).adjust(toPickerWheelValue: minute)
        pause()
    }

    /* ---------- 四件事各走一次 ---------- */

    /// 換一個：點牌只是選，按「換成這張」才換；復原後原本那一站回來
    func test01從列上換一個_復原() {
        openDayTwo("lock")
        XCTAssertTrue(byId("stop-row-p10").label.contains("明洞逛街"), "第 2 天下午不是明洞逛街")
        shot("改這一站-這趟一天")
        openRowMenu("p10")
        let when: String = byId("stop-menu-when").label
        XCTAssertTrue(when.contains("第 2 天") && when.contains("下午"), "沒有寫這一站排在哪：\(when)")
        XCTAssertFalse(isThere("stop-menu-book"), "不用先訂的站，不該有訂好了那一列")
        shot("改這一站-一般")
        openNext("stop-menu-swap", "stop-swap-confirm")
        pause()
        let rule: NSPredicate = NSPredicate(format: "identifier MATCHES %@", "stop-swap-p[0-9]+[a-z]?")
        let card: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(card.exists, "換一個沒有發牌")
        // 先選中的就是第一張
        let picked: String = card.identifier.replacingOccurrences(of: "stop-swap-", with: "")
        tapId("stop-swap-confirm", inSheet: true)
        waitGone("stop-swap-confirm", "按了換成這張，半頁沒有收掉")
        waitGone("stop-row-p10", "換掉之後，清單還有原本那一站")
        see("stop-row-\(picked)")
        pause()
        shot("改這一站-換了一個")
        undoFromTitle()
        see("stop-row-p10")
        waitGone("stop-row-\(picked)", "復原之後，換上去的那一站還在")
    }

    func test02從列上移到別天_復原() {
        openDayTwo("lock")
        openRowMenu("p10")
        openNext("stop-menu-move", "move-go")
        pause()
        pickMoveCell("move-3-am")
        shot("改這一站-移到第 3 天上午")
        see("move-go").tap()
        waitGone("move-go", "按了移過去，半頁沒有收掉")
        waitGone("stop-row-p10", "移走之後，第 2 天的清單還有它")
        showDay(3)
        waitRow("p10", has: "上午")
        shot("改這一站-移過去之後")
        undoFromTitle()
        waitGone("stop-row-p10", "復原之後，第 3 天還有它")
        showDay(2)
        waitRow("p10", has: "下午")
    }

    func test03從列上鎖住_復原() {
        openDayTwo("lock")
        waitRow("p10", has: "鎖住", false)
        lockFromRow("p10")
        waitRow("p10", has: "鎖住")
        waitRow("p28", has: "鎖住", false)
        bring("stop-row-p10")
        shot("改這一站-鎖住的小標")
        undoFromTitle()
        waitRow("p10", has: "鎖住", false)
    }

    /// 這站不去：資料包的站先問只這次還是以後不排。「算了」不動它，「只是這次不想」拿掉，復原回來
    func test04從列上這站不去_復原() {
        openDayTwo("lock")
        openRowMenu("p10")
        openNext("stop-menu-drop", "stop-drop-once")
        pause()
        shot("改這一站-這站不去")
        tapId("stop-drop-cancel", inSheet: true)
        waitGone("stop-drop-once", "按了算了，半頁沒有收掉")
        XCTAssertTrue(byId("stop-row-p10").exists, "按了算了，那一站不該不見")
        pause()

        openRowMenu("p10")
        openNext("stop-menu-drop", "stop-drop-once")
        tapId("stop-drop-once", inSheet: true)
        waitGone("stop-drop-once", "選了只是這次不想，半頁沒有收掉")
        waitGone("stop-row-p10", "這站不去之後，清單還有它")
        XCTAssertTrue(byId("stop-row-p28").exists && byId("stop-row-p29").exists, "別的站不該跟著不見")
        undoFromTitle()
        see("stop-row-p10")
    }

    /// 自己加的站沒有「以後不排」可以選：按了直接拿掉，不多問一張
    func test05自己加的站_不去直接拿掉() {
        openDayTwo("stop-own")
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-m", "測試用的小店")
        let row: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "第 2 天沒看到自己加的那一站")
        // 代號是當場取的，先記下來：拿掉之後 row 就查不到了
        let id: String = row.identifier.replacingOccurrences(of: "stop-row-", with: "")
        openRowMenu(id)
        shot("改這一站-自己加的")
        tapId("stop-menu-drop", inSheet: true)
        waitGone("stop-menu-when", "自己加的站按了不去，半頁沒有收掉")
        XCTAssertFalse(isThere("stop-drop-once"), "自己加的站不該再問只這次還是以後")
        waitGone("stop-row-\(id)", "自己加的站按了不去，清單還有它")
        undoFromTitle()
        see("stop-row-\(id)")
    }

    /* ---------- 要先訂的站 ---------- */

    /// 標訂好了、記時間：用滾輪選，存了列上寫「訂好了 18:30」；再開，滾輪停在記的那個時間。復原一次退一步
    func test06訂好了記時間_滾輪選時間() {
        openDayTwo("book")
        // 先鎖一站，最後那張圖同時看得到鎖住和訂好了帶時間
        lockFromRow("p0")
        waitRow("p6", has: "要先訂")
        openRowMenu("p6")
        let book: XCUIElement = see("stop-menu-book")
        XCTAssertTrue(book.label.hasPrefix("要先訂"), "還沒標，那一列要寫要先訂：\(book.label)")
        shot("改這一站-要先訂")
        tapId("stop-menu-book", inSheet: true)
        let marked: Bool = waitUntil(timeout: 8) { self.byId("stop-menu-book").label.hasPrefix("訂好了") }
        XCTAssertTrue(marked, "按了標訂好了，那一列沒有換：\(byId("stop-menu-book").label)")
        let filled: Bool = byId("stop-menu-book").label.contains("填時間")
        XCTAssertTrue(filled, "還沒記時間，右邊要寫填時間：\(byId("stop-menu-book").label)")
        pause()
        shot("改這一站-標訂好了")

        openNext("stop-menu-book", "book-time-save")
        pause()
        seeText("這是你自己記的時間，不會改動行程順序。")
        XCTAssertFalse(isThere("book-time-clear"), "還沒記過時間，不該有不記時間那一顆")
        shot("訂的時間-滾輪")
        spinTime("18", "30")
        shot("訂的時間-選了1830")
        tapId("book-time-save", inSheet: true)
        waitGone("book-time-save", "選了 18:30 按存起來，訂的時間那一頁沒有收掉")
        waitRow("p6", has: "訂好了 18:30")
        waitRow("p6", has: "要先訂", false)
        bring("stop-row-p6")
        shot("改這一站-這趟一天有鎖住和訂好了")

        // 再開：滾輪停在記的 18:30，記過了才有「不記時間」。關掉不算改，復原的步數不變
        openRowMenu("p6")
        openNext("stop-menu-book", "book-time-save")
        let hour: String = (timeWheel(0).value as? String) ?? ""
        let minute: String = (timeWheel(1).value as? String) ?? ""
        XCTAssertTrue(hour.contains("18"), "記了 18:30 再開，幾點那一輪沒有停在 18：\(hour)")
        XCTAssertTrue(minute.contains("30"), "記了 18:30 再開，幾分那一輪沒有停在 30：\(minute)")
        see("book-time-clear")
        closeSheetAndWait()

        undoFromTitle()
        waitRow("p6", has: "18:30", false)
        waitRow("p6", has: "訂好了")
        undoFromTitle()
        waitRow("p6", has: "要先訂")
        waitRow("p0", has: "鎖住")
    }

    /// 訂好的站自動鎖住：開關是開的，按不動
    func test07訂好的站_開關是開的按不動() {
        openDayTwo("book-booked")
        waitRow("p6", has: "訂好了")
        openRowMenu("p6")
        let toggle: XCUIElement = lockSwitch()
        XCTAssertEqual(toggle.value as? String, "1", "訂好的站，鎖住的開關要是開的")
        XCTAssertFalse(toggle.isEnabled, "訂好的站，鎖住的開關不該能關")
        shot("改這一站-訂好的站")
        closeSheetAndWait()
    }

    /* ---------- 其他 ---------- */

    /// 長按那一列也開半頁，放開時不會連一站頁一起推進去；輕點照舊進一站頁
    func test08長按開半頁_輕點進一站頁() {
        openDayTwo("lock")
        bring("stop-row-p10").press(forDuration: 1.0)
        see("stop-menu-move")
        pause()
        shot("改這一站-長按開的")
        closeSheetAndWait()
        XCTAssertFalse(isThere("stop-title"), "長按放開，不該推進一站頁")
        tapId("stop-row-p10")
        see("stop-title")
        XCTAssertFalse(isThere("stop-menu-when"), "輕點那一列，不該開改這一站")
    }

    /// 沒有整理好資料的城市沒有別的可以換，其他照樣能改
    func test09東京沒有換一個() {
        openDayTwo("tokyo", ["-uitest-places"])
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-", "淺草寺")
        let row: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "第 2 天沒看到淺草寺")
        openRowMenu(row.identifier.replacingOccurrences(of: "stop-row-", with: ""))
        for id in ["stop-menu-move", "stop-menu-lock", "stop-menu-drop"] {
            see(id)
        }
        XCTAssertFalse(isThere("stop-menu-swap"), "東京沒有別的可以換，不該有換一個")
        shot("改這一站-東京")
        closeSheetAndWait()
    }

    /// 標題旁的復原：還沒改過不出現，改了才有，一步一步退到底又不見
    func test10標題旁的復原_退到底就不見() {
        openDayTwo("lock")
        toTop()
        see("open-settings")
        XCTAssertFalse(isThere("trip-undo"), "還沒改過，不該有復原")
        lockFromRow("p10")
        see("trip-undo")
        openRowMenu("p29")
        openNext("stop-menu-drop", "stop-drop-once")
        tapId("stop-drop-once", inSheet: true)
        waitGone("stop-row-p29", "這站不去之後，清單還有它")
        toTop()
        shot("標題旁的復原")
        undoFromTitle()
        see("stop-row-p29")
        waitRow("p10", has: "鎖住")
        XCTAssertTrue(byId("trip-undo").exists, "還有一步可以退，復原不該不見")
        undoFromTitle()
        waitRow("p10", has: "鎖住", false)
        waitGone("trip-undo", "退到底了，復原還在")
    }

    /// 深色加輔助使用的大字：半頁一開就是整張高，最下面的「這站不去」捲得到
    func test11深色大字_站列與改這一站() {
        openDayTwo(
            "book", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM", "-uitest-dark"])
        bring("stop-row-p6")
        shot("深色大字-站列")
        openRowMenu("p6")
        shot("深色大字-從列上開改這一站")
        let drop: XCUIElement = bring("stop-menu-drop", inSheet: true)
        XCTAssertTrue(drop.isHittable, "大字時捲不到這站不去")
        shot("深色大字-從列上開改這一站-最下面")
        closeSheetAndWait()
    }
}
