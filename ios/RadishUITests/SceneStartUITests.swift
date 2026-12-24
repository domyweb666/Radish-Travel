import XCTest

/// 場景測試：開一趟、剛排好那張卡、回來後那張卡。歸 P5。
/// 2026-12-15 從 SceneUITests.swift 拆出來。找、捲、點在 SceneShared.swift。
/// 同一天 P5 改過：開一趟沒接 AI 不再跳半頁、想怎麼玩搬到表單最後、剛排好那張卡多了換一版和回去改條件
final class SceneStartUITests: SceneUITestCase {
    /* ---------- 剛排好、回來後 ---------- */

    func test05剛排好那張卡() {
        openScene("plan")
        bring("planned-drop")
        see("planned-shuffle")
        pause()
        shot("剛排好那張卡")
        // 換一版：同樣條件再排一版，卡還在，提示條有復原
        byId("planned-shuffle").tap()
        see("notice-undo", timeout: 10)
        pause()
        see("planned-card")
        shot("剛排好那張卡-換一版")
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
        // 2026-12-24 起開一趟拆三步，fillStart 走到第三步（想怎麼玩）
        fillStart(from: 3, to: 7)
        see("start-step-3")
        // 想怎麼玩那一格在第三步最後、釘在下面那一條的上面
        fillWish()
        see("start-bar")
        pause()
        shot("填好了-幫我排釘在下面")
        tapId("start-go")
        // 沒接 AI：不跳半頁，第一眼就是行程；那句先存著，剛排好那張卡上有一行講
        see("day-tab-1", timeout: 20)
        XCTAssertFalse(has("reply-wish-held", 2), "沒接 AI 不該再跳半頁")
        pause()
        shot("沒接AI排出來的")
        let wish: XCUIElement = bring("planned-wish")
        XCTAssertTrue(wish.label.contains("先存著"), wish.label)
        XCTAssertFalse(byId("planned-send").exists, "沒接 AI、手機也聽不懂那句，不該叫他去送")
        shot("沒接AI排出來的-剛排好那張卡")
        // 回去改條件：回到開一趟的第一步，剛剛選的日期還在
        tapId("planned-drop")
        seeStartStep(1, timeout: 15)
        let range: XCUIElement = see("trip-range")
        XCTAssertTrue(range.label.contains("共 5 天"), range.label)
        pause()
        shot("回去改條件-剛剛填的都留著")
        // 第二步：到離、住哪、幾個人照原本那趟，是自己選的，不寫「先幫你選」
        startNext(to: 2)
        for id in ["arrive-am", "leave-pm", "base-C", "people-2"] {
            XCTAssertTrue(see(id).isSelected, "回去改條件，\(id) 沒有留著")
        }
        XCTAssertFalse(byId("arrive-guess").exists, "原本那趟自己選的，不該寫先幫你選下午")
        XCTAssertFalse(byId("people-guess").exists, "原本那趟自己選的，不該寫先幫你選的")
        // 第三步：那句還在；排過一趟了，不再問步調
        startNext(to: 3)
        XCTAssertFalse(byId("pace-mid").exists, "排過一趟了，不該再問步調")
        see("start-go")
        let kept: String = (bringField("start-wish").value as? String) ?? ""
        XCTAssertTrue(kept.contains("慢慢逛") || kept.contains("slow"), "那句沒有留著：\(kept)")
        pause()
        shot("回去改條件-第三步那句還在")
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
