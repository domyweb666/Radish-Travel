import XCTest

/// 出發前到回來，每個時刻畫面多了什麼（2026-12-21，.uiux/09-出發前任務線-2026-12-21/規格.md）。
/// 哪幾件、哪天、什麼時候收掉的規則在 RadishCore 的 JourneyPrepTests，這裡看畫面有沒有出來、截圖。
final class JourneyPrepUITests: SceneUITestCase {
    private let bigDark: [String] = [
        "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
    ]

    /// 準備最上面：先辦哪幾件，不寫做了幾成（2026-12-24 從行李箱那一頁搬到準備最上層）。
    /// 行李箱那一頁那張白卡只剩還有幾天、提醒的開關
    func test01出發前_先辦這幾件() {
        openScene("seoul-book")
        openPrep()
        bring("check-next")
        pause()
        shot("出發前-先辦這幾件")
        openGuide("行李箱")
        let summary: String = see("check-summary").label
        XCTAssertFalse(summary.contains("要辦"), "還在數剩幾件：\(summary)")
        bring("check-c3")
        pause()
        shot("出發前-要辦的事")
    }

    /// 要先訂的都訂好了，今日講接下來哪一件
    func test02出發前_今日講接下來那一件() {
        openScene("seoul-book-booked")
        openTab("today")
        // 2026-12-24 片 8：淡底卡「下一件要辦的」只寫那一件的名字，哪天寫在下面一行（today-next-when）
        let line: String = see("today-next-step").label
        XCTAssertFalse(line.isEmpty, "下一件要辦的沒有寫是哪一件")
        XCTAssertFalse(line.contains("訂「"), "要先訂的都標訂好了，下一件不該還是要訂的站：\(line)")
        let when: String = see("today-next-when").label
        XCTAssertFalse(when.isEmpty, "下一件要辦的沒有寫哪天")
        XCTAssertFalse(isThere("today-next-how"), "下一件不是要先訂的站，不該有看要怎麼訂")
        pause()
        shot("出發前-今日")
        // 那一件列在準備最上層的先辦這幾件：這顆（到準備看）切到準備分頁，不推進行李箱那一頁
        tapId("today-open-check")
        see("check-next")
        see("prep-row-bag")
        pause()
        shot("出發前-今日點進準備")
    }

    /// 明天就到。2027-01-06 前到的是官網停用、講填紙本，之後的講還沒打勾。哪天講哪句在 CardPauseTests
    func test03出發前一天_講入境卡() {
        openScene("seoul-prep-eve")
        openTab("today")
        // 2026-12-24 片 8：入境卡那一句從淡底卡搬到自己一張（today-card-due），標題下面那一行寫明天就出發
        let focus: String = see("today-focus").label
        XCTAssertTrue(focus.contains("明天就出發"), "標題下面沒有寫明天就出發：\(focus)")
        let card: XCUIElement = see("today-card-due")
        XCTAssertTrue(placed(card.frame), "入境卡那一張沒有畫出來")
        seeText("電子入境卡")
        pause()
        shot("出發前一天-今日")
    }

    func test04抵達那天_列出打勾的() {
        openScene("seoul-ready-arrive")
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
        openScene("seoul-book-trip")
        openTab("today")
        see("today-focus")
        pause()
        XCTAssertFalse(isThere("today-ready"))
        shot("抵達那天-都沒打勾")
    }

    /// 下午打開，下一站是標訂好的昌德宮與後苑
    func test06下一站是標訂好的() {
        openScene("seoul-ready-next", ["-uitest-hour", "14"])
        openTab("today")
        bring("next-ready")
        XCTAssertFalse(isThere("next-book"), "標訂好了，還寫要先訂")
        XCTAssertFalse(isThere("today-ready"), "第 2 天還列抵達那天的東西")
        pause()
        shot("下一站-訂好了")
    }

    func test07最後一天_收行李() {
        openScene("seoul-ready-last")
        openTab("today")
        let line: String = see("today-home-bag").label
        XCTAssertTrue(line.contains("行動電源要手提"), line)
        pause()
        shot("最後一天-今日")
    }

    func test08回來後_都收掉() {
        openScene("seoul-ready-done")
        openTab("today")
        see("today-focus")
        pause()
        XCTAssertFalse(isThere("today-ready"))
        XCTAssertFalse(isThere("today-home-bag"))
        shot("回來後-今日")
    }

    /* ---------- 深色、大字 ---------- */

    func test09深色大字_出發前() {
        openScene("seoul-book", bigDark)
        openPrep()
        bring("check-next")
        pause()
        shot("深色大字-先辦這幾件")
    }

    func test10深色大字_抵達那天() {
        openScene("seoul-ready-arrive", bigDark)
        openTab("today")
        see("today-ready")
        pause()
        shot("深色大字-抵達那天")
    }

    func test11深色大字_下一站訂好了() {
        openScene("seoul-ready-next", ["-uitest-hour", "14"] + bigDark)
        openTab("today")
        bring("next-ready")
        pause()
        shot("深色大字-下一站訂好了")
    }

    func test12深色大字_最後一天() {
        openScene("seoul-ready-last", bigDark)
        openTab("today")
        bring("today-home-bag")
        pause()
        shot("深色大字-最後一天")
    }

    /* ---------- 入境卡官網剛恢復那幾天到 ---------- */

    /// 場景 seoul-card-retry 固定 2027-01-09 到。過了那幾天就沒有這種畫面，跳過
    private func openCardRetry(_ extra: [String] = []) throws {
        let parts: DateComponents = DateComponents(year: 2027, month: 1, day: 8)
        let last: Date = try XCTUnwrap(Calendar(identifier: .gregorian).date(from: parts))
        try XCTSkipIf(Date() >= last, "入境卡剛恢復的那幾天過了")
        openScene("seoul-card-retry", extra)
        openPrep()
        bring("check-next")
    }

    func test13入境卡剛恢復() throws {
        try openCardRetry()
        pause()
        shot("入境卡剛恢復-先辦這幾件")
        // 要辦的事整張清單在行李箱那一列點進去的那一頁
        openGuide("行李箱")
        let row: XCUIElement = bring("check-c1")
        XCTAssertTrue(row.label.contains("再試線上填"), "入境卡那一列沒有講之後再試：\(row.label)")
        pause()
        shot("入境卡剛恢復-要辦的事")
    }

    func test14深色大字_入境卡剛恢復() throws {
        try openCardRetry(bigDark)
        pause()
        shot("深色大字-入境卡剛恢復-先辦這幾件")
        openGuide("行李箱")
        bring("check-c1")
        pause()
        shot("深色大字-入境卡剛恢復-要辦的事")
    }
}
