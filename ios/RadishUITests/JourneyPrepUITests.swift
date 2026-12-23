import XCTest

/// 出發前到回來，每個時刻畫面多了什麼（2026-12-21，.uiux/09-出發前任務線-2026-12-21/規格.md）。
/// 哪幾件、哪天、什麼時候收掉的規則在 RadishCore 的 JourneyPrepTests，這裡看畫面有沒有出來、截圖。
final class JourneyPrepUITests: SceneUITestCase {
    private let bigDark: [String] = [
        "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
    ]

    /// 檢查這趟最上面：先辦哪幾件，不寫做了幾成
    func test01出發前_先辦這幾件() {
        openScene("book")
        openGuide("檢查這趟")
        bring("check-next")
        XCTAssertFalse(byId("check-summary").label.contains("要辦"), "還在數剩幾件：\(byId("check-summary").label)")
        pause()
        shot("出發前-先辦這幾件")
        bring("check-c3")
        pause()
        shot("出發前-要辦的事")
    }

    /// 要先訂的都訂好了，今日講接下來哪一件
    func test02出發前_今日講接下來那一件() {
        openScene("book-booked")
        openTab("today")
        let line: String = see("today-next-step").label
        XCTAssertTrue(line.contains("接下來"), "沒有講接下來辦哪一件：\(line)")
        pause()
        shot("出發前-今日")
        tapId("today-open-check")
        see("check-next")
    }

    /// 明天就到。2027-01-06 前到的是官網停用、講填紙本，之後的講還沒打勾。哪天講哪句在 CardPauseTests
    func test03出發前一天_講入境卡() {
        openScene("prep-eve")
        openTab("today")
        seeText("電子入境卡")
        pause()
        shot("出發前一天-今日")
    }

    func test04抵達那天_列出打勾的() {
        openScene("ready-arrive")
        openTab("today")
        see("today-ready")
        // 入境卡（c1）看哪天到：官網停用、填紙本的那段時間不列（CardPauseTests）
        for id in ["c5", "c7", "c8"] {
            XCTAssertTrue(byId("today-ready-\(id)").exists, "少了 \(id)")
        }
        pause()
        shot("抵達那天-今日")
    }

    /// 一個都沒打勾：不出現，也不說哪件沒辦
    func test05抵達那天_都沒打勾就不出現() {
        openScene("book-trip")
        openTab("today")
        see("today-focus")
        pause()
        XCTAssertFalse(byId("today-ready").exists)
        shot("抵達那天-都沒打勾")
    }

    /// 下午打開，下一站是標訂好的昌德宮與後苑
    func test06下一站是標訂好的() {
        openScene("ready-next", ["-uitest-hour", "14"])
        openTab("today")
        bring("next-ready")
        XCTAssertFalse(byId("next-book").exists, "標訂好了，還寫要先訂")
        XCTAssertFalse(byId("today-ready").exists, "第 2 天還列抵達那天的東西")
        pause()
        shot("下一站-訂好了")
    }

    func test07最後一天_收行李() {
        openScene("ready-last")
        openTab("today")
        let line: String = see("today-home-bag").label
        XCTAssertTrue(line.contains("行動電源要手提"), line)
        pause()
        shot("最後一天-今日")
    }

    func test08回來後_都收掉() {
        openScene("ready-done")
        openTab("today")
        see("today-focus")
        pause()
        XCTAssertFalse(byId("today-ready").exists)
        XCTAssertFalse(byId("today-home-bag").exists)
        shot("回來後-今日")
    }

    /* ---------- 深色、大字 ---------- */

    func test09深色大字_出發前() {
        openScene("book", bigDark)
        openGuide("檢查這趟")
        bring("check-next")
        pause()
        shot("深色大字-先辦這幾件")
    }

    func test10深色大字_抵達那天() {
        openScene("ready-arrive", bigDark)
        openTab("today")
        see("today-ready")
        pause()
        shot("深色大字-抵達那天")
    }

    func test11深色大字_下一站訂好了() {
        openScene("ready-next", ["-uitest-hour", "14"] + bigDark)
        openTab("today")
        bring("next-ready")
        pause()
        shot("深色大字-下一站訂好了")
    }

    func test12深色大字_最後一天() {
        openScene("ready-last", bigDark)
        openTab("today")
        bring("today-home-bag")
        pause()
        shot("深色大字-最後一天")
    }
}
