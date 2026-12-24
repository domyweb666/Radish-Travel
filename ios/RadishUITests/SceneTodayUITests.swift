import XCTest

/// 場景測試：今日分頁和旅途中的下一站卡（給司機看、拔蘿蔔、時段不開的修法、這天要注意、時段已過的站）。歸 P1b。
/// 2026-12-15 從 SceneUITests.swift 拆出來。找、捲、點在 SceneShared.swift。
/// 下一站卡只放今日（多米 2026-12-15 決定 2），所以每條都先 openTab("today")；要看這趟清單那一列時再 openTab("trip")。
/// 場景一律固定早上 9 點（UITestScenes 的 -uitest-hour 可改），下一站才不會跟著測試跑的時間變
final class SceneTodayUITests: SceneUITestCase {
    /* ---------- 旅途中 ---------- */

    func test01給司機看與拔蘿蔔() {
        openScene("trip")
        openTab("today")
        tapId("next-driver")
        see("driver-close")
        pause()
        shot("給司機看")
        byId("driver-close").tap()
        pause()
        tapId("next-pull")
        see("pull-moment", timeout: 8)
        shot("拔蘿蔔")
    }

    func test36下一站卡的時段不開() {
        openScene("part-next")
        openTab("today")
        bring("next-part-closed")
        // 手機算得出修法：今天晚上空著，修法是主鈕（改版研究第 4 項，多米 2026-12-09 決定 1）
        see("next-fix-why")
        bring("next-fix")
        pause()
        shot("下一站卡-時段不開")
        // 這趟的清單自己也看得出來，所以那一列也寫
        openTab("trip")
        let rowText: String = see("stop-row-p30c").label
        XCTAssertTrue(rowText.contains("才開"), "清單那一列沒有寫幾點才開：\(rowText)")
        bring("stop-row-p30c")
        shot("下一站卡-時段不開-清單")
        // 回今日按修法：移到開的時段，清單那一列就不再寫不開
        openTab("today")
        tapId("next-fix")
        pause()
        shot("下一站卡-時段不開-移過去之後")
        openTab("trip")
        let moved: Bool = waitUntil(timeout: 5) {
            return !self.byId("stop-row-p30c").label.contains("才開")
        }
        XCTAssertTrue(moved, "按了修法，古都食還排在不開的時段：\(byId("stop-row-p30c").label)")
        pause()
        shot("下一站卡-時段不開-移過去之後-清單")
    }

    func test37下一站卡的這天要注意() {
        openScene("late-next")
        openTab("today")
        bring("next-caution")
        pause()
        shot("下一站卡-要注意")
        // 這趟的清單自己也看得出來，所以那一列也寫
        openTab("trip")
        let rowText: String = see("stop-row-p11").label
        XCTAssertTrue(rowText.contains("要注意"), "清單那一列沒有寫這天要注意：\(rowText)")
    }

    /* ---------- 今日（2026-12-15 補的） ---------- */

    /// 旅途中打開今日，不捲：預設字級時「去過了，拔起來」整顆在分頁列上面
    func test50今日第一屏拔得到() {
        openScene("trip")
        openTab("today")
        let focus: String = see("today-focus").label
        XCTAssertTrue(focus.contains("第 2 天"), "今日最上面沒有寫第幾天：\(focus)")
        XCTAssertTrue(focus.contains("早上 9:"), "場景應該固定在早上 9 點：\(focus)")
        let pull: XCUIElement = see("next-pull")
        pause()
        shot("旅途中的今日")
        let box: CGRect = pull.frame
        XCTAssertTrue(placed(box), "讀不到拔起來那一顆的位置")
        guard let top = tabBarTop() else {
            XCTFail("沒看到分頁列")
            return
        }
        XCTAssertLessThanOrEqual(box.maxY, top, "預設字級下，今日不捲就要看得到整顆拔起來。按鈕下緣 \(box.maxY)，分頁列上緣 \(top)")
        XCTAssertTrue(pull.isHittable, "拔起來那一顆點不到")
    }

    /// 還沒出發、提醒還沒開：卡片下面講一次，按了到檢查這趟的開關
    func test52今日去打開提醒() {
        openScene("plan")
        openTab("today")
        bring("today-remind-open")
        pause()
        shot("今日-提醒還沒開")
        // 2026-12-24 起切到準備分頁、再推進檢查這趟（開關在那一頁）；返回是準備最上層
        tapId("today-remind-open")
        bring("prep-remind")
        XCTAssertTrue(tabButton("guide").isSelected, "去打開提醒應該切到準備分頁")
        pause()
        shot("今日-去打開提醒之後")
        goBack()
        see("prep-row-bag")
    }

    /// 下午打開，上午那站沒拔：它不當下一站，收成一行；展開後按「去過了」有拔蘿蔔那一下
    func test51下午打開上午那站沒拔() {
        openScene("trip", ["-uitest-hour", "15"])
        openTab("today")
        let focus: String = see("today-focus").label
        XCTAssertTrue(focus.contains("下午 3:"), "應該固定在下午 3 點：\(focus)")
        // 場景把 p9（廣藏市場）放在今天第一站（上午）。下午打開，下一站不是它；下午、晚上剛好沒排站時沒有下一站卡的站名
        let nextText: String = has("next-detail") ? byId("next-detail").label : ""
        XCTAssertFalse(nextText.contains("廣藏市場"), "上午那一站的時段過了，還被當成下一站：\(nextText)")
        let toggle: XCUIElement = bring("next-past")
        XCTAssertTrue(toggle.label.contains("還沒標去過"), "時段已過那一行的字不對：\(toggle.label)")
        pause()
        shot("下午的今日-上午那站收成一行")
        XCTAssertFalse(byId("next-past-p9").exists, "還沒點開就列出時段已過的站")
        toggle.tap()
        let row: XCUIElement = see("next-past-p9")
        XCTAssertTrue(row.label.contains("去了嗎"), "展開那一列的字不對：\(row.label)")
        bring("next-past-went-p9")
        pause()
        shot("下午的今日-展開")
        tapId("next-past-went-p9")
        see("pull-moment", timeout: 8)
        shot("下午的今日-去過了")
    }
}
