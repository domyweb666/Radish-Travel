import XCTest

/// 場景測試：旅途中的下一站卡（給司機看、拔蘿蔔、時段不開的修法、這天要注意）。歸 P1b。
/// 2026-12-15 從 SceneUITests.swift 拆出來，測試內容一字沒改。找、捲、點在 SceneShared.swift。
/// 現在這幾條是在「這趟」分頁點下一站卡；下一站卡只留在今日之後，要先 openTab("today")
final class SceneTodayUITests: SceneUITestCase {
    /* ---------- 旅途中 ---------- */

    func test01給司機看與拔蘿蔔() {
        openScene("trip")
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
        bring("next-part-closed")
        // 手機算得出修法：今天晚上空著，修法是主鈕（改版研究第 4 項，多米 2026-12-09 決定 1）
        see("next-fix-why")
        bring("next-fix")
        pause()
        shot("下一站卡-時段不開")
        // 卡捲走之後清單自己看得出來，所以那一列也寫
        let rowText: String = see("stop-row-p30c").label
        XCTAssertTrue(rowText.contains("才開"), "清單那一列沒有寫幾點才開：\(rowText)")
        bring("stop-row-p30c")
        shot("下一站卡-時段不開-清單")
        // 按修法：移到開的時段，那一列就不再寫不開
        tapId("next-fix")
        let moved: Bool = waitUntil(timeout: 5) {
            return !self.byId("stop-row-p30c").label.contains("才開")
        }
        XCTAssertTrue(moved, "按了修法，古都食還排在不開的時段：\(byId("stop-row-p30c").label)")
        pause()
        shot("下一站卡-時段不開-移過去之後")
    }

    func test37下一站卡的這天要注意() {
        openScene("late-next")
        bring("next-caution")
        pause()
        shot("下一站卡-要注意")
        // 卡捲走之後清單自己看得出來，所以那一列也寫
        let rowText: String = see("stop-row-p11").label
        XCTAssertTrue(rowText.contains("要注意"), "清單那一列沒有寫這天要注意：\(rowText)")
    }
}
