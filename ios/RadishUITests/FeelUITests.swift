import XCTest

/// 手感修正七項（2026-12-20，.uiux/08-手感修正-2026-12-20/做法與分工.md）：
/// 換一版、AI 改到的站、行李箱、蘿蔔人、今日的小路、一籃收成、世界地圖的蘿蔔。
/// 這裡看的是演完之後的結果和下一步按不按得到。動畫順不順、震動對不對要真機看。
/// 規則（標哪幾站、放進幾件、回顧的數字、蘿蔔分幾級）在 RadishCore 的單元測試。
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
            tapId("day-tab-\(d)")
            pause()
            for w in words {
                let hit: XCUIElement = marked(w).firstMatch
                if hit.exists { return hit }
            }
        }
        XCTFail("五天都沒有標 \(words)", file: file, line: line)
        return marked(words[0]).firstMatch
    }

    private func gone(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let isGone: Bool = waitUntil(timeout: 10) { !byId(id).exists }
        XCTAssertTrue(isGone, "\(id) 應該收掉了", file: file, line: line)
    }

    /* ---------- 1. 換一版、4. 剛排好的蘿蔔人 ---------- */

    func test01換一版標出換了哪幾站_復原就收掉() {
        openScene("plan")
        see("planned-shuffle").tap()
        // 一按下去就截：洗到一半的樣子，下一顆也要按得到
        shot("換一版-按下去的當下")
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
        toTop()
        tapId("planned-shuffle")
        see("notice-undo", timeout: 10).tap()
        pause()
        for d in 1...5 {
            tapId("day-tab-\(d)")
            pause(0.5)
            XCTAssertFalse(marked("換了").firstMatch.exists, "復原之後第 \(d) 天還標著換了")
            XCTAssertFalse(marked("移了").firstMatch.exists, "復原之後第 \(d) 天還標著移了")
        }
    }

    /// 連按兩次：第二下要接得住，卡還在、按鈕還按得到
    func test02換一版連按() {
        openScene("plan")
        let button: XCUIElement = see("planned-shuffle")
        button.tap()
        button.tap()
        see("notice-undo", timeout: 10)
        pause()
        XCTAssertTrue(byId("planned-shuffle").isHittable, "連按之後換一版按不到")
        shot("換一版-連按兩次之後")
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
        openScene("closed")
        tapId("day-tab-2")
        see("day-closed-2")
        pause()
        shot("有站不開")
        XCTAssertTrue(byId("day-fix-p0").exists, "修法那一顆不見了")
    }

    /* ---------- 2. 行李箱 ---------- */

    func test05行李箱_打勾就放進去_取消就拿出來() {
        openScene("book")
        openGuide("檢查這趟")
        see("suitcase")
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
        tapId("today-path-p10")
        see("stop-show")
        pause()
        shot("今日的小路-點進那一站")
    }

    /* ---------- 6. 一籃收成 ---------- */

    func test07收起來看回顧_可以再看一次() {
        openScene("done")
        tapId("trip-archive")
        see("harvest", timeout: 10)
        XCTAssertTrue(byId("harvest-done").exists, "一開始就要有下一步的按鈕，不等動畫")
        shot("收成-落到一半")
        pause(2)
        shot("收成-回顧")
        byId("harvest-done").tap()
        gone("harvest")
        pause()
        shot("收成-關掉之後")
    }

    func test08去過的那一趟再看一次() {
        openScene("trips")
        openTab("me")
        tapId("me-row-world")
        see("world-radish-seoul")
        pause()
        shot("世界地圖-一趟")
    }

    /* ---------- 7. 世界地圖 ---------- */

    func test09世界地圖三趟的蘿蔔() {
        openScene("world")
        openTab("me")
        tapId("me-row-world")
        let radish: XCUIElement = see("world-radish-seoul")
        XCTAssertTrue(radish.label.contains("去過 3 趟"), "VoiceOver 沒有念去過幾趟：\(radish.label)")
        pause(2)
        shot("世界地圖-三趟")
    }

    /* ---------- 深色、大字 ---------- */

    func test10深色大字_這趟() {
        openScene("plan", bigDark)
        pause()
        shot("深色大字-剛排好")
        tapId("planned-shuffle")
        pause(2)
        let row: XCUIElement = findMarkedDay(["換了", "移了"])
        bring(row.identifier)
        pause()
        shot("深色大字-換了的站")
    }

    func test11深色大字_行李箱() {
        openScene("book", bigDark)
        openGuide("檢查這趟")
        tapId("book-mark-p6")
        pause()
        bring("suitcase")
        pause()
        shot("深色大字-行李箱")
    }

    func test12深色大字_小路() {
        openScene("path", bigDark)
        openTab("today")
        tapId("today-path-p10")
        goBack()
        pause()
        shot("深色大字-小路")
    }

    func test13深色大字_收成與世界地圖() {
        openScene("done", bigDark)
        tapId("trip-archive")
        see("harvest", timeout: 10)
        pause(2)
        shot("深色大字-收成")
        XCTAssertTrue(byId("harvest-done").isHittable, "大字時關掉回顧按得到")
        byId("harvest-done").tap()
        gone("harvest")
        openTab("me")
        tapId("me-row-world")
        see("world-radish-seoul")
        pause(2)
        shot("深色大字-世界地圖")
    }
}
