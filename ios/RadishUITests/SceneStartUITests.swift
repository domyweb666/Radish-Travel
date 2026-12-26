import XCTest

/// 場景測試：開一趟、剛排好那張卡、回來後那張卡。歸 P5。
/// 2026-12-15 從 SceneUITests.swift 拆出來。找、捲、點在 SceneShared.swift。
/// 同一天 P5 改過：開一趟沒接 AI 不再跳半頁、想怎麼玩搬到表單最後。
/// 2026-12-24 介面重新規劃片 3、5：剛排好那張卡只放在「整趟」那一格，換一版搬進調整這天，改條件在這趟的設定
final class SceneStartUITests: SceneUITestCase {
    /* ---------- 剛排好、回來後 ---------- */

    func test05剛排好那張卡() {
        // 剛排好那張卡、整趟換一版只有手機排的才有，用首爾看
        openScene("seoul-plan")
        see("day-head-1")
        XCTAssertFalse(isThere("planned-card"), "看一天的時候不放剛排好那張卡")
        showAllDays()
        see("planned-card")
        let title: String = see("planned-title").label
        XCTAssertTrue(title.contains("排好了") && title.contains("5 天"), "剛排好那張卡沒有寫排好了幾天：\(title)")
        see("planned-by")
        shot("剛排好那張卡")
        // 整趟換一版（調整這天最下面）：同樣條件再排一版，卡還在，提示條有復原
        openDaySheet(1)
        tapId("trip-shuffle", inSheet: true)
        // 會拿掉站就先列出來；剛好只移位置的版本不會問
        if has("replan-go", 8) { tapId("replan-go", inSheet: true) }
        see("notice-undo", timeout: 10)
        pause()
        showAllDays()
        see("planned-card")
        shot("剛排好那張卡-換一版")

        // 場景 seoul-book 有還沒標訂好的站：卡上多一行和「去看」，去的是準備的行李箱那一頁
        openScene("seoul-book")
        showAllDays()
        let book: String = see("planned-book-line").label
        XCTAssertTrue(book.contains("站要先訂"), book)
        shot("剛排好那張卡-有要先訂的")
        tapId("planned-go-prep")
        let rule: NSPredicate = NSPredicate(format: "identifier == %@ AND label == %@", "screen-title", "行李箱")
        let check: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(check.waitForExistence(timeout: 10), "按了去看，沒有到準備的行李箱")
    }

    func test06回來後那張卡() {
        openScene("done")
        see("done-visited")
        pause()
        shot("回來後那張卡")
    }

    /* ---------- 開一趟 ---------- */

    func test18開一趟填想怎麼玩() {
        openScene("start")
        // 三天後出發，回來那天直接點月曆（QC-0013 #104）：去 5 天。
        // 2026-12-24 起開一趟拆三步，fillStart 走到第三步（跟誰去、特別想要什麼）
        fillStart(from: 3, to: 7)
        see("start-step-3")
        // 這趟特別想要的那一格在第三步最後、釘在下面那一條的上面
        fillWish()
        see("start-bar")
        pause()
        shot("填好了-幫我排釘在下面")
        startGo()
        // 沒接 AI：不跳半頁，第一眼就是行程，停在整趟；那句先存著，剛排好那張卡上有一行講
        XCTAssertFalse(has("reply-wish-held", 2), "沒接 AI 不該再跳半頁")
        pause()
        shot("沒接AI排出來的")
        let wish: XCUIElement = bring("planned-wish")
        XCTAssertTrue(wish.label.contains("先存著"), wish.label)
        XCTAssertFalse(isThere("planned-send"), "沒接 AI、手機也聽不懂那句，不該叫他去送")
        shot("沒接AI排出來的-剛排好那張卡")
        // 改條件在這趟的設定（2026-12-24 片 5 拿掉「回去改條件」）：剛剛選的日期、到離、住哪、幾個人都帶著
        openTripSettings()
        tapId("set-row-dates")
        let range: XCUIElement = see("trip-range")
        XCTAssertTrue(range.label.contains("共 5 天"), range.label)
        pause()
        shot("這趟的設定-日期是剛剛選的")
        closeSheetAndWait()
        let rows: [(row: String, picked: [String])] = [
            (row: "set-row-ends", picked: ["arrive-am", "leave-pm"]), (row: "set-row-stay", picked: ["base-C"]),
            (row: "set-row-people", picked: ["people-2"]),
        ]
        for one in rows {
            tapId(one.row)
            for id in one.picked {
                XCTAssertTrue(see(id).isSelected, "排好之後，這趟的設定裡 \(id) 沒有留著")
            }
            pause()
            shot("這趟的設定-\(one.row)留著")
            closeSheetAndWait()
        }
    }

    /// 打想怎麼玩那一格，按收鍵盤。中文打不進去就改打英文
    private func fillWish() {
        let field: XCUIElement = bringField("start-wish")
        shot("想怎麼玩-空的")
        field.tap()
        let keyboard: XCUIElement = app.keyboards.firstMatch
        let up: Bool = keyboard.waitForExistence(timeout: 8)
        XCTAssertTrue(up, "點了想怎麼玩，鍵盤沒有出來")
        field.typeText("想慢慢逛，多吃在地小館")
        let typed: String = (fieldById("start-wish").value as? String) ?? ""
        if !typed.contains("慢慢逛") {
            fieldById("start-wish").typeText("slow walks, small local restaurants")
        }
        pause()
        shot("想怎麼玩-打了字")
        XCTAssertFalse(tabBarAboveKeyboard(), "鍵盤出來了，分頁列還露在鍵盤上面")
        see("start-wish-done").tap()
        let gone: Bool = waitUntil(timeout: 8) { !self.app.keyboards.firstMatch.exists }
        XCTAssertTrue(gone, "按了收鍵盤，鍵盤還在")
        seeTabBar()
    }
}
