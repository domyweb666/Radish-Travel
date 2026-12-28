import XCTest

/// 手感修正七項（2026-12-20，.uiux/08-手感修正-2026-12-20/做法與分工.md）：
/// 換一版、AI 改到的站、行李箱、有站不開、今日的小路、這趟的回顧、世界地圖的行李箱。
/// 這裡看的是演完之後的結果和下一步按不按得到。動畫順不順、震動對不對要真機看。
/// 規則（標哪幾站、放進幾件、回顧的數字、行李箱分幾級）在 RadishCore 的單元測試。
final class FeelUITests: SceneUITestCase {
    private let bigDark: [String] = [
        "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
    ]

    /// 這一天清單裡，念出來的字含 word 的站列
    private func marked(_ word: String) -> XCUIElementQuery {
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-", word)
        return app.descendants(matching: .any).matching(rule)
    }

    /// 從第 1 天往後找，停在第一個有標記的那一天。都沒有就 fail
    private func findMarkedDay(_ words: [String], file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        for d in 1...5 {
            showDay(d)
            for w in words {
                let hit: XCUIElement = marked(w).firstMatch
                if hit.exists { return hit }
            }
        }
        XCTFail("五天都沒有標 \(words)", file: file, line: line)
        return marked(words[0]).firstMatch
    }

    private func gone(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let isGone: Bool = waitUntil(timeout: 10) { !isThere(id) }
        XCTAssertTrue(isGone, "\(id) 應該收掉了", file: file, line: line)
    }

    /* ---------- 1. 換一版 ---------- */

    /// 整趟換一版：開第 day 天的調整這天，按最下面那一列（trip-shuffle；2026-12-24 片 3 從剛排好那張卡搬過去）。
    /// 半頁先收掉，約 0.4 秒後清單才翻、提示條才換成這一次的。上一次的提示條可能還在（測試時停 30 秒），
    /// 只等 notice-undo 出現會等到舊的，所以多停一下。這一列只有首爾有，場景用 seoul-plan
    private func shuffleTrip(_ day: Int, shotName: String? = nil, file: StaticString = #filePath, line: UInt = #line) {
        openDaySheet(day, file: file, line: line)
        tapId("trip-shuffle", inSheet: true, file: file, line: line)
        gone("day-sheet-when", file: file, line: line)
        // 會拿掉站就先列出來；剛好只移位置的版本不會問
        if has("replan-go", 8) { tapId("replan-go", inSheet: true) }
        if let shotName { shot(shotName) }
        pause(2)
    }

    func test01換一版標出換了哪幾站_復原就收掉() {
        openScene("seoul-plan")
        // 半頁一收掉就截：清單翻到一半的樣子
        shuffleTrip(1, shotName: "換一版-半頁剛收掉")
        see("notice-undo", timeout: 10)
        XCTAssertTrue(
            anyElements(containing: "站，條件一樣").firstMatch.exists, "提示條沒有講換了幾站")
        pause()
        shot("換一版-演完")
        let row: XCUIElement = findMarkedDay(["換了", "移了"])
        bring(row.identifier)
        pause()
        shot("換一版-換了的站")
        // 提示條收掉之後也還能復原，這裡直接再換一次再復原
        shuffleTrip(1)
        see("notice-undo", timeout: 10).tap()
        pause()
        for d in 1...5 {
            tapId("day-tab-\(d)")
            pause(0.5)
            XCTAssertFalse(marked("換了").firstMatch.exists, "復原之後第 \(d) 天還標著換了")
            XCTAssertFalse(marked("移了").firstMatch.exists, "復原之後第 \(d) 天還標著移了")
        }
    }

    /// 連著換兩版：按了半頁就收，所以開兩次各按一次。第二次要接得住，之後「調整這天」還按得到
    func test02連著換兩版() {
        openScene("seoul-plan")
        shuffleTrip(1)
        shuffleTrip(1)
        see("notice-undo", timeout: 10)
        XCTAssertTrue(bring("day-adjust-1").isHittable, "連著換兩版之後，調整這天按不到")
        shot("換一版-連著換兩次之後")
    }

    /* ---------- 3. AI 改到的站 ---------- */

    func test03AI改到的站標剛改() {
        openScene("plan", ["-uitest-dest", "key", "-uitest-agreed", "-uitest-ai", "ok"])
        openTab("ask")
        see("chat-hint-1").tap()
        let undo: XCUIElement = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "chat-undo-")).firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 15), "AI 改了行程，對話裡沒有復原")
        openTab("trip")
        tapId("day-tab-2")
        shot("AI改到的站-剛切過去")
        XCTAssertTrue(marked("剛改").firstMatch.waitForExistence(timeout: 10), "第 2 天沒有標剛改")
        pause(2)
        bring(marked("剛改").firstMatch.identifier)
        pause()
        shot("AI改到的站-亮完")
    }

    /* ---------- 4. 有站不開 ---------- */

    func test04有站不開的那一塊() {
        openScene("seoul-closed")
        tapId("day-tab-2")
        see("day-closed-2")
        pause()
        shot("有站不開")
        XCTAssertTrue(byId("day-fix-p0").exists, "修法那一顆不見了")
    }

    /* ---------- 2. 行李箱 ---------- */

    func test05行李箱_打勾就放進去_取消就拿出來() {
        openScene("seoul-book")
        openGuide("行李箱")
        see("suitcase")
        // 頁標題已經是「行李箱」，箱子上面那行不重複
        XCTAssertEqual(see("suitcase-title").label, "放進箱子的")
        pause()
        shot("行李箱-空的")
        tapId("book-mark-p6")
        pause()
        XCTAssertTrue(see("suitcase-count").label.contains("1"), "標訂好一站，箱子裡要有一件：\(byId("suitcase-count").label)")
        bring("suitcase")
        pause()
        shot("行李箱-放進一件")
        tapId("book-mark-p6")
        pause()
        shot("行李箱-拿出來")
    }

    /// 要先訂的都標訂好：標題換一句。其他的還沒做，不說可以出發了
    func test15行李箱_要先訂的都訂好了() {
        openScene("seoul-book-booked")
        openGuide("行李箱")
        XCTAssertEqual(see("suitcase-title").label, "要先訂的都訂好了")
        pause()
        shot("行李箱-要先訂的都訂好了")
    }

    /// 全部做完寫可以出發了；取消一項就回到平常的樣子
    func test16行李箱_可以出發了_取消一項就收回() {
        openScene("seoul-book-ready")
        openGuide("行李箱")
        XCTAssertEqual(see("suitcase-title").label, "可以出發了")
        pause()
        shot("行李箱-可以出發了")
        tapId("check-c3")
        bring("suitcase")
        XCTAssertTrue(
            waitUntil(timeout: 5) { byId("suitcase-title").label != "可以出發了" }, "護照取消打勾了，還寫可以出發了")
    }

    /// 全部做完，但上面還有一條再查一次：不能同時寫可以出發了
    func test18行李箱_還有站要再查_不寫可以出發了() {
        openScene("seoul-book-recheck")
        openGuide("行李箱")
        XCTAssertEqual(see("suitcase-title").label, "清單上的都做完了")
        XCTAssertTrue(hasText("再查一次"), "沒有講哪幾站要再查")
        XCTAssertFalse(see("check-summary").label.contains("都好了"), "還有站要再查，不該寫都好了")
        pause()
        shot("行李箱-還有站要再查")
    }

    func test17深色大字_可以出發了() {
        openScene("seoul-book-ready", bigDark)
        openGuide("行李箱")
        bring("suitcase")
        pause()
        shot("深色大字-可以出發了")
    }

    /* ---------- 5. 今日的小路 ---------- */

    func test06今日的小路() {
        openScene("path")
        openTab("today")
        bring("today-path")
        pause()
        shot("今日的小路")
        drag(0.66, 0.3)
        pause()
        shot("今日的小路-往下")
        tapId("today-path-tk-shibuya")
        see("stop-title")
        pause()
        shot("今日的小路-點進那一站")
    }

    /* ---------- 6. 這趟的回顧 ---------- */

    func test07收起來看回顧() {
        openScene("done")
        tapId("trip-archive")
        see("harvest-done", timeout: 10)
        XCTAssertTrue(byId("harvest-done").isHittable, "一開始就要按得到下一步，不等動畫")
        shot("回顧-落到一半")
        pause(2)
        XCTAssertTrue(byId("harvest-counts").exists, "沒有數字")
        XCTAssertTrue(byId("harvest-longest").exists, "寫過一句，要有寫最多字的那一站")
        shot("回顧-演完")
        // 點一張牌：升起那一站補一句的半頁
        byId("harvest-stop-0").tap()
        pause()
        shot("回顧-點一張看那一站")
    }

    /// 回顧開著時按提示條的復原：回顧收掉，那一趟回來
    func test08在回顧裡復原() {
        openScene("done")
        tapId("trip-archive")
        see("harvest-done", timeout: 10)
        see("notice-undo", timeout: 6).tap()
        gone("harvest-done")
        see("done-visited")
        pause()
        shot("回顧-復原之後")
    }

    /// 沒去的站留到下次再來：卡換成一行，按復原就退回來
    func test24沒去的留到下次再來() {
        openScene("done")
        tapId("trip-archive")
        see("harvest-done", timeout: 10)
        pause(2)
        bring("harvest-keep")
        shot("回顧-沒去的站")
        tapId("harvest-keep")
        see("harvest-kept")
        gone("harvest-keep")
        shot("回顧-留到下次之後")
        tapId("harvest-done")
        gone("harvest-done")
        openTab("me")
        // 2026-12-24 起那一列右邊寫「N 站」（原本是「N 個」）
        let later: String = see("me-row-later").label
        XCTAssertTrue(later.contains("站"), "下次再來那一列沒有寫幾站：\(later)")
        pause()
        shot("我-下次再來有幾站")
    }

    /// 關掉之後是開一趟那一頁；從去過的那一趟可以再看一次
    func test14關掉回顧_從去過的那一趟再看一次() {
        openScene("done")
        tapId("trip-archive")
        see("harvest-done", timeout: 10).tap()
        gone("harvest-done")
        pause()
        shot("回顧-關掉之後")
        app.terminate()
        openScene("trips")
        openTab("me")
        tapId("me-row-world")
        see(TOKYO_RADISH)
        tapId("world-trip-uitest")
        tapId("visited-harvest")
        see("harvest-done", timeout: 10)
        pause(2)
        shot("回顧-再看一次")
        byId("harvest-done").tap()
        gone("harvest-done")
        see("visited-harvest")
    }

    /* ---------- 7. 世界地圖 ---------- */

    func test09世界地圖三趟的蘿蔔() {
        openScene("world")
        openTab("me")
        tapId("me-row-world")
        let radish: XCUIElement = see(TOKYO_RADISH)
        XCTAssertTrue(radish.label.contains("去過 3 趟"), "VoiceOver 沒有念去過幾趟：\(radish.label)")
        pause(2)
        shot("世界地圖-三趟")
    }

    /* ---------- 深色、大字 ---------- */

    func test10深色大字_這趟() {
        openScene("seoul-plan", bigDark)
        // 剛排好那張卡只在整趟那一格（2026-12-24 片 5）
        showAllDays()
        see("planned-card")
        shot("深色大字-剛排好")
        shuffleTrip(1)
        let row: XCUIElement = findMarkedDay(["換了", "移了"])
        bring(row.identifier)
        pause()
        shot("深色大字-換了的站")
    }

    func test11深色大字_行李箱() {
        openScene("seoul-book", bigDark)
        openGuide("行李箱")
        tapId("book-mark-p6")
        pause()
        bring("suitcase")
        pause()
        shot("深色大字-行李箱")
    }

    func test12深色大字_小路() {
        openScene("path", bigDark)
        openTab("today")
        tapId("today-path-tk-shibuya")
        goBack()
        pause()
        shot("深色大字-小路")
    }

    func test13深色大字_回顧與世界地圖() {
        openScene("done", bigDark)
        tapId("trip-archive")
        see("harvest-done", timeout: 10)
        pause(2)
        shot("深色大字-回顧")
        XCTAssertTrue(byId("harvest-done").isHittable, "大字時關掉回顧按得到")
        byId("harvest-done").tap()
        gone("harvest-done")
        openTab("me")
        tapId("me-row-world")
        see(TOKYO_RADISH)
        pause(2)
        shot("深色大字-世界地圖")
    }
}
