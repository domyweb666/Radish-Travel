import XCTest

/// 場景測試：一站頁（過敏告知卡、寫一句、核對過的開放與來源、要先訂、深色大字、沒有核對資料）。歸 P4。
/// 2026-12-15 從 SceneUITests.swift 拆出來，測試內容一字沒改。找、捲、點在 SceneShared.swift。
/// test02 從下一站卡點進一站（next-detail）；下一站卡只留在今日之後，要先 openTab("today")
final class SceneStopUITests: SceneUITestCase {
    /// 開第 2 天的景福宮那一頁
    private func openPalace() {
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p0")
        see("stop-show")
        pause()
    }

    /* ---------- 旅途中 ---------- */

    func test02過敏告知卡() {
        openScene("trip")
        tapId("next-detail")
        tapId("stop-allergy")
        see("allergy-copy")
        pause()
        shot("過敏告知卡")
    }

    /* ---------- 鍵盤出來時，分頁列不蓋輸入框 ---------- */

    func test23一站寫一句() {
        openScene("done")
        let rows: XCUIElementQuery = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 15), "清單裡沒有站")
        tapId(rows.firstMatch.identifier)
        typeAndCheck("visit-say", "hello", "一站-鍵盤出來")
    }

    /* ---------- 核對過的資料（資料在，那幾塊一定要出現） ---------- */

    func test26核對過的一站與來源() {
        openScene("checked")
        openPalace()
        shot("核對過的一站")
        XCTAssertFalse(byId("stop-closed").exists, "有開的日子，不該寫休館")
        see("stop-open")
        bring("stop-source")
        shot("核對過的一站-開放")
        byId("stop-source").tap()
        pause()
        shot("核對過的一站-來源")
        tapButton("關閉")
        pause()
        tapId("stop-show")
        see("driver-close")
        pause()
        shot("給司機看-有沒有地址")
    }

    func test27要先訂的一站() {
        openScene("checked")
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p6")
        see("stop-book")
        pause()
        // 還沒去的站：第一屏是建議停留和那天的開放、怎麼訂（改版研究 5-3）
        shot("要先訂的一站-第一屏")
        // 那天算得出開放的（11 到 1 月），整年規則收在「看全年」
        if has("stop-open-year", 2) {
            tapId("stop-open-year")
            pause()
            shot("要先訂的一站-看全年")
        }
        bring("stop-book-more")
        pause()
        shot("要先訂的一站-怎麼訂")
        tapId("stop-book-more")
        pause()
        shot("要先訂的一站-訂之前要知道的")
    }

    func test28深色大字的這天休館() {
        let size: [String] = [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM", "-uitest-dark",
        ]
        openScene("closed", size)
        tapId("day-tab-2")
        pause()
        bring("day-closed-2")
        shot("深色大字-這天休館")
        tapId("stop-row-p0")
        see("stop-show")
        pause()
        shot("深色大字-一站")
        for index in 1...3 {
            drag(0.55, 0.15)
            shot("深色大字-一站-往下捲\(index)")
        }
        tapId("stop-show")
        see("driver-close")
        pause()
        shot("深色大字-給司機看")
    }

    func test33要先訂的一站往下捲() {
        openScene("checked")
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p6")
        see("stop-move")
        pause()
        // 起點要在講的那一列上面，不然捲不動
        for index in 1...5 {
            shot("後苑-\(index)")
            drag(0.66, 0.2)
        }
    }

    func test39要先訂但沒有核對資料() {
        openScene("nobook")
        tapId("day-tab-2")
        pause()
        tapId("stop-row-uitest-nobook")
        see("stop-move")
        pause()
        shot("沒有核對資料的要先訂")
        let lines: XCUIElementQuery = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "怎麼訂"))
        XCTAssertEqual(lines.count, 1, "怎麼訂應該只留一句")
        for id in ["stop-open", "stop-book", "stop-source"] {
            XCTAssertFalse(byId(id).exists, "沒有核對資料，不該出現 \(id)")
        }
        bring("stop-show")
        shot("沒有核對資料的要先訂-往下捲")
    }
}
