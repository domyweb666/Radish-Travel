import XCTest

/// QC-0013 一站頁那三筆：建議停留（不再顯示為什麼排）、照片方塊、在這裡花的（韓元、台幣、刪掉再復原）。
/// 2026-12-15（P4）：估的寫「（估）」；沒記的時候不寫「還沒記」；記一筆一打開鍵盤就在；刪一筆改點那一筆右邊的「刪掉」。
/// 用場景 seoul-checked（第 2 天上午景福宮）直接開到那個狀態。找、捲、點在 SceneShared.swift。
final class StopQCUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "StopQC-" + method
    }

    /* ---------- 記一筆那張半頁裡的找和捲 ----------
       共用的 see、bring 用 firstMatch 問「在不在」。半頁疊在一站頁上、鍵盤又開著時，雲端機器問一次平均十幾秒，
       超過 30 秒 XCTest 就判這條失敗（2026-12-24，45f86d2）。同一個時候整批抓（count、allElementsBoundByIndex）
       平均兩秒多，所以半頁裡的都用下面這幾個；半頁沒有分頁列和開一趟那一條，也不去找。 */

    /// 等半頁裡那個識別碼出現
    @discardableResult
    private func seeInSheet(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let query: XCUIElementQuery = idQuery(id)
        let there: Bool = waitUntil(timeout: 15) { query.count > 0 }
        XCTAssertTrue(there, "半頁裡沒看到識別碼 \(id)", file: file, line: line)
        return query.element(boundBy: 0)
    }

    /// 半頁裡看得到、不會被蓋住的最下緣：螢幕、提示條、鍵盤
    private func sheetBottom() -> CGFloat {
        var limit: CGFloat = app.frame.maxY - 34
        // 先問在不在、再讀位置，中間剛好收掉會直接判失敗。snapshot 一次抓完，不在就當沒有（同 topEdge）
        if let notice = idQuery("notice-bar").allElementsBoundByIndex.first,
            let box: CGRect = try? notice.snapshot().frame, placed(box)
        {
            limit = min(limit, box.minY - 8)
        }
        let keyboard: XCUIElement = app.keyboards.firstMatch
        if keyboard.exists && !keyboard.frame.isEmpty {
            limit = min(limit, keyboard.frame.minY - 8)
        }
        return limit
    }

    /// 半頁裡捲到整個看得到，捲法跟共用的 bring 一樣
    @discardableResult
    private func bringInSheet(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let element: XCUIElement = seeInSheet(id, file: file, line: line)
        var lost: Int = 0
        for _ in 0..<16 {
            let before: CGRect = element.frame
            if !placed(before) {
                lost += 1
                if lost <= 5 {
                    drag(0.66, 0.3)
                } else {
                    drag(0.3, 0.62)
                }
                continue
            }
            if before.minY < 64 {
                drag(0.3, 0.62)
            } else if before.maxY > sheetBottom() {
                drag(0.66, 0.3)
            } else {
                break
            }
            if element.frame == before { break }
        }
        return element
    }

    /// 半頁裡捲到真的點得到的輸入框，點下去打字
    private func enter(_ id: String, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        bringInSheet(id, file: file, line: line)
        let field: XCUIElement = fieldById(id)
        XCTAssertTrue(field.isHittable, "點不到輸入框 \(id)", file: file, line: line)
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "點了 \(id)，鍵盤沒有出來", file: file, line: line)
        field.typeText(text)
        pause()
    }

    /// 在這裡花的那幾筆：一筆右邊一顆「刪掉」（stop-spend-del-<代號>），照它數有幾筆
    private func spendRows() -> XCUIElementQuery {
        return app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "stop-spend-del-"))
    }

    /// 沒資料的格子不畫：現在這一頁不該出現這幾句，也不該有「為什麼排」
    private func noFiller(_ page: String, file: StaticString = #filePath, line: UInt = #line) {
        for gone in ["還沒有須知", "還沒有資料", "還沒記"] {
            XCTAssertEqual(anyElements(containing: gone).count, 0, "\(page)不該再寫「\(gone)」", file: file, line: line)
        }
        XCTAssertEqual(anyElements(containing: "為什麼排").count, 0, "\(page)不該再有「為什麼排」", file: file, line: line)
    }

    /* ---------- 測試 ---------- */

    func test01建議停留_沒有為什麼排() {
        openScene("seoul-checked")
        openPalace()
        shot("一站-最上面")
        let stay: XCUIElement = see("stop-stay")
        XCTAssertTrue(stay.label.contains("建議停留"), "建議停留那一列沒有小標：\(stay.label)")
        XCTAssertTrue(stay.label.contains("約"), "建議停留沒有寫約多久：\(stay.label)")
        XCTAssertTrue(stay.label.contains("（估）"), "建議停留沒有寫（估）：\(stay.label)")
        XCTAssertFalse(stay.label.contains("粗估"), "估的一律寫（估），不用「粗估」小標籤：\(stay.label)")
        noFiller("一站頁")
        // 明洞過來搭 3 號線：點開看哪站上、哪站下（2026-12-23）。怎麼去那一列在第一屏的白卡裡
        bring("stop-leg").tap()
        see("stop-leg-step-0")
        pause()
        shot("一站-地鐵怎麼搭")
        // 還沒去的站也有加照片的方塊，2026-12-24（片 7）起在第二層；須知、花的也在那裡，同樣不該有那幾句
        openStopDetail()
        noFiller("一站頁的第二層")
        bring("stop-add-photo")
        pause()
        shot("一站-照片方塊")
    }

    func test03深色大字_怎麼搭() {
        openScene(
            "seoul-checked",
            ["-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        openPalace()
        bring("stop-leg").tap()
        bring("stop-leg-step-0")
        pause()
        shot("深色大字-地鐵怎麼搭")
        drag(0.66, 0.4)
        pause()
        shot("深色大字-地鐵怎麼搭-往下捲")
    }

    func test02在這裡花的_韓元台幣_刪掉再復原() {
        openScene("seoul-checked", ["-uitest-notice-keep"])
        openPalace()
        // 在這裡花的 2026-12-24（片 7）起在第二層。收起半頁之後也還在第二層
        openStopDetail()
        // 還沒去的站收成一列，點了開半頁記（改版研究 5-3）
        let line: XCUIElement = bring("stop-spend-open")
        XCTAssertFalse(line.label.contains("還沒記"), "沒記的時候那一列不寫還沒記：\(line.label)")
        XCTAssertTrue(line.label.contains("記一筆"), "花的那一列沒有寫記一筆：\(line.label)")
        shot("在這裡花的-一列")
        line.tap()
        seeInSheet("stop-spend-amount")
        // 記一筆一打開，金額那一格就在打字，不用再點一下
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "記一筆打開了，鍵盤沒有自己出來")
        pause()
        XCTAssertEqual(spendRows().count, 0, "還沒記，不該有任何一筆")
        XCTAssertEqual(anyElements(containing: "還沒有記").count, 0, "還沒記的時候不畫「還沒有記」那一列")
        // 上面查了好幾秒，鍵盤要還在：以前出來一下又自己收掉，也算過了
        XCTAssertNotNil(keyboardTop(), "記一筆的鍵盤出來又自己收掉了")
        shot("在這裡花的-一打開鍵盤就在")

        enter("stop-spend-amount", "12000")
        enter("stop-spend-note", "門票")
        bringInSheet("stop-spend-add").tap()
        pause()
        XCTAssertTrue(waitUntil(timeout: 8) { self.spendRows().count > 0 }, "記了一筆，列表沒有出現")
        XCTAssertEqual(spendRows().count, 1)
        XCTAssertTrue(anyElements(containing: "₩ 12,000").count > 0, "記的那一筆沒有寫韓元金額")
        shot("在這裡花的-記了韓元")

        // 換台幣再記一筆：合計分開寫，不把台幣當韓元加
        bringInSheet("stop-spend-cur")
        app.buttons["台幣"].firstMatch.tap()
        enter("stop-spend-amount", "300")
        bringInSheet("stop-spend-add").tap()
        pause()
        XCTAssertEqual(spendRows().count, 2, "記了台幣那一筆，列表沒有變兩筆")
        XCTAssertTrue(anyElements(containing: "₩ 12,000 和 NT$ 300").count > 0, "合計沒有把韓元和台幣分開寫")
        shot("在這裡花的-韓元和台幣")

        // 點那一筆右邊的「刪掉」，按復原回來
        let rowId: String = spendRows().element(boundBy: 0).identifier
        bringInSheet(rowId).tap()
        pause()
        XCTAssertEqual(spendRows().count, 1, "點了刪掉，那一筆還在")
        seeInSheet("notice-undo").tap()
        pause()
        XCTAssertEqual(spendRows().count, 2, "按了復原，那一筆沒有回來")
        shot("在這裡花的-復原之後")

        // 收起半頁，那一列寫合計
        tapButton("關閉")
        pause()
        let after: XCUIElement = bring("stop-spend-open")
        XCTAssertTrue(after.label.contains("2 筆"), "收起來之後，花的那一列沒有寫合計：\(after.label)")
        shot("在這裡花的-一列-記了之後")
    }
}
