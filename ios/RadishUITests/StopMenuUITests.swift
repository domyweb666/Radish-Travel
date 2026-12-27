import XCTest

/// 改這一站（2026-12-24 介面重新規劃片 2，Sheets/StopMenuSheet.swift）：從這趟頁的站列進去。
/// 列右邊的「⋯」（stop-more-<站代號>）或長按那一列開半頁；換一個（沒接 AI，發牌）、移動、訂好了、鎖住、這站不去各走一次，
/// 都用標題旁的「復原」（trip-undo）退回來。從一站頁右上角進去的在 SceneStopOnePageUITests，三張牌的細節在 SwapCardsUITests。
/// 場景 lock（東京）：第 2 天上午淺草寺（tk-asakusa）、下午澀谷逛街（tk-shibuya）、晚上上野公園（tk-ueno），都不用先訂、都沒鎖。
/// 場景 seoul-lock：第 2 天上午 p28、下午明洞逛街（p10）、晚上 p29，一樣都不用先訂、都沒鎖。
/// 發牌、「只這次還是以後不排」只有資料包的站有，用 seoul-lock。
/// 場景 seoul-book、seoul-book-booked：第 2 天上午景福宮（p0，不用先訂）、下午昌德宮與後苑（p6，要先訂）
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
        openDayTwo("seoul-lock")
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
        openRowMenu("tk-shibuya")
        openNext("stop-menu-move", "move-go")
        pause()
        pickMoveCell("move-3-am")
        shot("改這一站-移到第 3 天上午")
        see("move-go").tap()
        waitGone("move-go", "按了移過去，半頁沒有收掉")
        waitGone("stop-row-tk-shibuya", "移走之後，第 2 天的清單還有它")
        showDay(3)
        waitRow("tk-shibuya", has: "上午")
        shot("改這一站-移過去之後")
        undoFromTitle()
        waitGone("stop-row-tk-shibuya", "復原之後，第 3 天還有它")
        showDay(2)
        waitRow("tk-shibuya", has: "下午")
    }

    func test03從列上鎖住_復原() {
        openDayTwo("lock")
        waitRow("tk-shibuya", has: "鎖住", false)
        lockFromRow("tk-shibuya")
        waitRow("tk-shibuya", has: "鎖住")
        waitRow("tk-asakusa", has: "鎖住", false)
        bring("stop-row-tk-shibuya")
        shot("改這一站-鎖住的小標")
        undoFromTitle()
        waitRow("tk-shibuya", has: "鎖住", false)
    }

    /// 這站不去：資料包的站先問只這次還是以後不排（AI 加的、自己加的按了直接拿掉，不問）。「算了」不動它，「只是這次不想」拿掉，復原回來
    func test04從列上這站不去_復原() {
        openDayTwo("seoul-lock")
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
        openDayTwo("seoul-book")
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
        openDayTwo("seoul-book-booked")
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
        bring("stop-row-tk-shibuya").press(forDuration: 1.0)
        see("stop-menu-move")
        pause()
        shot("改這一站-長按開的")
        closeSheetAndWait()
        XCTAssertFalse(isThere("stop-title"), "長按放開，不該推進一站頁")
        tapId("stop-row-tk-shibuya")
        see("stop-title")
        XCTAssertFalse(isThere("stop-menu-when"), "輕點那一列，不該開改這一站")
    }

    /// 沒有整理好資料的城市：每一列都跟首爾一樣，叫不到 AI 換一個也在
    func test09東京改這一站() {
        openDayTwo("tokyo", ["-uitest-places"])
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-", "淺草寺")
        let row: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "第 2 天沒看到淺草寺")
        openRowMenu(row.identifier.replacingOccurrences(of: "stop-row-", with: ""))
        for id in ["stop-menu-swap", "stop-menu-move", "stop-menu-lock", "stop-menu-drop"] {
            see(id)
        }
        shot("改這一站-東京")
        closeSheetAndWait()
    }

    /// 標題旁的復原：還沒改過不出現，改了才有，一步一步退到底又不見。中間那一步要先問只這次還是以後，用首爾
    func test10標題旁的復原_退到底就不見() {
        // 改完還要查好幾樣才復原，提示條停久一點，中間不會收掉
        openDayTwo("seoul-lock", ["-uitest-notice-keep"])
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
            "seoul-book", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM", "-uitest-dark"])
        bring("stop-row-p6")
        shot("深色大字-站列")
        openRowMenu("p6")
        shot("深色大字-從列上開改這一站")
        let drop: XCUIElement = bring("stop-menu-drop", inSheet: true)
        XCTAssertTrue(drop.isHittable, "大字時捲不到這站不去")
        shot("深色大字-從列上開改這一站-最下面")
        closeSheetAndWait()
    }

    /* ---------- 東京：請 AI 換一個（Sheets/StopSwapAskPane.swift，假的回話在 App/UITestScenes+SwapAsk.swift） ---------- */

    /// 這一天名字有這幾個字的那一列
    private func tokyoRow(_ title: String) -> XCUIElement {
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-", title)
        return app.descendants(matching: .any).matching(rule).firstMatch
    }

    /// 開東京第 2 天，打開淺草寺的「換一個」
    private func openTokyoSwap(_ extra: [String]) {
        openDayTwo("tokyo", extra)
        let row: XCUIElement = tokyoRow("淺草寺")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "第 2 天沒看到淺草寺")
        openRowMenu(row.identifier.replacingOccurrences(of: "stop-row-", with: ""))
        see("stop-menu-swap")
        shot("東京換一個-改這一站")
        openNext("stop-menu-swap", "swap-ask-when")
    }

    /// 按了才送、按之前看得到會用掉一句；行程裡有的不列；點一個就換，復原一步回來
    func test12東京請AI換一個_點了就換_復原() {
        openTokyoSwap(["-uitest-dest", "endpoint", "-uitest-ai", "swap", "-uitest-agreed"])
        XCTAssertFalse(isThere("swap-ask-row-0"), "還沒按，不該自己去問")
        XCTAssertTrue(see("swap-ask-cost").label.contains("會用掉一句"), byId("swap-ask-cost").label)
        shot("東京換一個-還沒找")
        tapId("swap-ask-go", inSheet: true)
        let first: XCUIElement = see("swap-ask-row-0")
        XCTAssertTrue(first.label.contains("東京國立博物館") && first.label.contains("東京国立博物館"), first.label)
        XCTAssertTrue(first.label.contains("AI 加的・未核對"), first.label)
        XCTAssertTrue(byId("swap-ask-row-1").label.contains("合羽橋"), "第二個不是合羽橋道具街")
        XCTAssertFalse(isThere("swap-ask-row-2"), "上野公園已經在行程裡，不該列出來")
        pause()
        shot("東京換一個-找到了")

        // 關掉再開：候選還在，不用再問一次
        closeSheetAndWait()
        openRowMenu(tokyoRow("淺草寺").identifier.replacingOccurrences(of: "stop-row-", with: ""))
        openNext("stop-menu-swap", "swap-ask-row-0")

        tapId("swap-ask-row-0", inSheet: true)
        waitGone("swap-ask-when", "點了一個，半頁沒有收掉")
        XCTAssertTrue(tokyoRow("東京國立博物館").waitForExistence(timeout: 10), "清單沒有換上去的那一站")
        XCTAssertFalse(tokyoRow("淺草寺").exists, "換掉之後，清單還有淺草寺")
        shot("東京換一個-換上去了")
        undoFromTitle()
        XCTAssertTrue(tokyoRow("淺草寺").waitForExistence(timeout: 10), "復原之後，淺草寺沒有回來")
        XCTAssertFalse(tokyoRow("東京國立博物館").exists, "復原之後，換上去的那一站還在")
    }

    /// 第一次先問同意：先不要就不送；同意了才送。自己的金鑰不限句數，不寫會用掉一句
    func test13東京換一個_先問同意() {
        openTokyoSwap(["-uitest-dest", "key", "-uitest-ai", "swap"])
        XCTAssertFalse(isThere("swap-ask-cost"), "自己的金鑰不限句數，不該寫會用掉一句")
        tapId("swap-ask-go", inSheet: true)
        see("swap-ask-consent-title")
        shot("東京換一個-同意頁")
        tapId("swap-ask-consent-no", inSheet: true)
        see("swap-ask-go")
        XCTAssertFalse(isThere("swap-ask-row-0"), "按了先不要，不該送出去")
        tapId("swap-ask-go", inSheet: true)
        see("swap-ask-consent-title")
        tapId("swap-ask-consent-yes", inSheet: true)
        see("swap-ask-row-0")
    }

    /// 沒找到、沒回好、沒網路都照實講；地圖上沒有的不列，這一站留著
    func test14東京換一個_沒找到_沒回好_沒網路_查不到() {
        openTokyoSwap(["-uitest-dest", "endpoint", "-uitest-ai", "swap-none", "-uitest-agreed"])
        tapId("swap-ask-go", inSheet: true)
        see("swap-ask-none")
        shot("東京換一個-沒找到")

        openTokyoSwap(["-uitest-dest", "endpoint", "-uitest-ai", "fail", "-uitest-agreed"])
        tapId("swap-ask-go", inSheet: true)
        see("swap-ask-failed")
        XCTAssertTrue(byId("swap-ask-go").label.contains("再試一次"), byId("swap-ask-go").label)
        shot("東京換一個-沒回好")

        openTokyoSwap(["-uitest-dest", "endpoint", "-uitest-ai", "swap", "-uitest-agreed", "-uitest-offline"])
        see("swap-ask-offline")
        XCTAssertFalse(byId("swap-ask-go").isEnabled, "沒網路，不該按得下去")
        XCTAssertFalse(isThere("swap-ask-phone"), "東京沒有牌可以發，不該有用手機排")
        see("swap-ask-own")
        shot("東京換一個-沒網路")

        // -uitest-places 的假地圖沒有這個地方
        openTokyoSwap(["-uitest-dest", "endpoint", "-uitest-ai", "swap", "-uitest-agreed", "-uitest-places"])
        tapId("swap-ask-go", inSheet: true)
        XCTAssertTrue(see("swap-ask-none").label.contains("地圖上都查不到"), byId("swap-ask-none").label)
        XCTAssertFalse(isThere("swap-ask-row-0"), "地圖上沒有的不該列出來")
        shot("東京換一個-地圖查不到")
        closeSheetAndWait()
        XCTAssertTrue(tokyoRow("淺草寺").waitForExistence(timeout: 10), "沒換成，淺草寺要留著")
    }

    func test15東京換一個_深色大字_等待() {
        let look: [String] = [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL", "-uitest-dark",
            "-uitest-dest", "endpoint", "-uitest-agreed",
        ]
        openTokyoSwap(look + ["-uitest-ai", "slow"])
        tapId("swap-ask-go", inSheet: true)
        see("swap-ask-waiting")
        shot("東京換一個-深色大字-等待")

        openTokyoSwap(look + ["-uitest-ai", "swap"])
        tapId("swap-ask-go", inSheet: true)
        see("swap-ask-row-0")
        shot("東京換一個-深色大字-找到了")
        bring("swap-ask-go", inSheet: true)
        shot("東京換一個-深色大字-最下面")
    }

    /// 東京沒接 AI：換一個還是在，打開講原因、附自己加一站，行程不動
    func test16東京換一個_叫不到AI_自己加一站() {
        openTokyoSwap([])
        see("swap-ask-off")
        XCTAssertFalse(isThere("swap-ask-go"), "問不到 AI，不該有請 AI 找")
        XCTAssertFalse(byId("swap-ask-when").label.contains("請 AI"), byId("swap-ask-when").label)
        shot("東京換一個-叫不到AI")
        tapId("swap-ask-own", inSheet: true)
        waitGone("swap-ask-when", "按了自己加一站，換一個的半頁還在")
        closeSheetAndWait()
        XCTAssertTrue(tokyoRow("淺草寺").waitForExistence(timeout: 10), "只是打開來看，淺草寺要留著")
    }

    /* ---------- 首爾：一樣請 AI 找三個，叫不到才發牌（牌的細節在 SwapCardsUITests） ---------- */

    /// 清單裡有的用查過的資料，清單沒有的標未核對；點了就換，復原一步回來
    func test17首爾請AI換一個_點了就換_復原() {
        openDayTwo("seoul-lock", ["-uitest-dest", "endpoint", "-uitest-ai", "swap", "-uitest-agreed"])
        openRowMenu("p10")
        openNext("stop-menu-swap", "swap-ask-when")
        XCTAssertFalse(isThere("stop-swap-confirm"), "叫得到 AI，不該先發牌")
        XCTAssertFalse(isThere("swap-ask-phone"), "叫得到、同意過了，平常不放用手機排")
        XCTAssertTrue(see("swap-ask-cost").label.contains("會用掉一句"), byId("swap-ask-cost").label)
        tapId("swap-ask-go", inSheet: true)
        let first: XCUIElement = see("swap-ask-row-0")
        XCTAssertTrue(first.label.contains("首爾路 7017") && first.label.contains("AI 加的・未核對"), first.label)
        let second: XCUIElement = see("swap-ask-row-1")
        XCTAssertTrue(second.label.contains("建議停留"), "資料包裡的要寫查過的資料：\(second.label)")
        XCTAssertFalse(second.label.contains("AI 加的"), "資料包裡的不該標 AI 加的：\(second.label)")
        let name: String = second.label.components(separatedBy: "，").first ?? ""
        pause()
        shot("首爾換一個-找到了")
        tapId("swap-ask-row-1", inSheet: true)
        waitGone("swap-ask-when", "點了一個，半頁沒有收掉")
        waitGone("stop-row-p10", "換掉之後，清單還有原本那一站")
        seeText("換成「\(name)」了")
        undoFromTitle()
        see("stop-row-p10")
    }

    /// AI 沒回好不自動發牌：講沒有動，放再試一次和用手機排；按了才發牌，寫沒有問 AI
    func test18首爾換一個_沒回好_用手機排() {
        openDayTwo("seoul-lock", ["-uitest-dest", "endpoint", "-uitest-ai", "fail", "-uitest-agreed"])
        openRowMenu("p10")
        openNext("stop-menu-swap", "swap-ask-when")
        tapId("swap-ask-go", inSheet: true)
        see("swap-ask-failed")
        XCTAssertFalse(isThere("stop-swap-confirm"), "沒回好不該自己換成牌")
        XCTAssertTrue(byId("swap-ask-go").label.contains("再試一次"), byId("swap-ask-go").label)
        shot("首爾換一個-沒回好")
        tapId("swap-ask-phone", inSheet: true)
        see("stop-swap-confirm")
        XCTAssertTrue(see("stop-swap-phone").label.contains("沒有問 AI"), byId("stop-swap-phone").label)
        shot("首爾換一個-用手機排")
        closeSheetAndWait()
        XCTAssertTrue(byId("stop-row-p10").exists, "沒按換成這張，那一站不該不見")
    }
}
