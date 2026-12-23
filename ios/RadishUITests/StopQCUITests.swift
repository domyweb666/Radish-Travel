import XCTest

/// QC-0013 一站頁那三筆：建議停留（不再顯示為什麼排）、照片方塊、在這裡花的（韓元、台幣、刪掉再復原）。
/// 2026-12-15（P4）：估的寫「（估）」；沒記的時候不寫「還沒記」；記一筆一打開鍵盤就在；刪一筆改點那一筆右邊的「刪掉」。
/// 用場景 checked（第 2 天上午景福宮）直接開到那個狀態。找、捲、點的寫法照 SceneUITests。
final class StopQCUITests: RadishUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "StopQC-" + method
    }

    /* ---------- 找、捲、點（照 SceneUITests） ---------- */

    private func openScene(_ scene: String, _ extra: [String] = []) {
        launch(reset: true, ["-uitest-scene", scene] + extra)
        seeTabBar(timeout: 40)
    }

    private func byId(_ id: String) -> XCUIElement {
        return idQuery(id).firstMatch
    }

    @discardableResult
    private func see(
        _ id: String, timeout: TimeInterval = 15, file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIElement {
        let element: XCUIElement = byId(id)
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "沒看到識別碼 \(id)", file: file, line: line)
        return element
    }

    private func pause(_ seconds: TimeInterval = 1) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    private func drag(_ from: CGFloat, _ to: CGFloat) {
        let a: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
        let b: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to))
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .default, thenHoldForDuration: 0.2)
    }

    /// 看得到、不會被講的那一列、分頁列、鍵盤蓋住的最下緣
    private func bottomLimit() -> CGFloat {
        var limit: CGFloat = app.frame.maxY - 34
        if let top = tabBarTop() {
            limit = min(limit, top - 8)
        }
        let keyboard: XCUIElement = app.keyboards.firstMatch
        if keyboard.exists && !keyboard.frame.isEmpty {
            limit = min(limit, keyboard.frame.minY - 8)
        }
        return limit
    }

    private func placed(_ frame: CGRect) -> Bool {
        return !frame.isEmpty && !frame.isInfinite && frame.minY.isFinite && frame.maxY.isFinite
    }

    /// 黏在上面那一塊（這天的地圖和天數分頁）佔的上下緣。不在這趟頁就是 nil
    private func pinBand() -> (top: CGFloat, bottom: CGFloat)? {
        let map: XCUIElement = byId("open-map")
        let tab: XCUIElement = byId("day-tab-1")
        guard map.exists, tab.exists, placed(map.frame), placed(tab.frame) else { return nil }
        return (top: map.frame.minY, bottom: tab.frame.maxY)
    }

    /// 是不是黏在上面那一塊裡面的東西（地圖、天數分頁）
    private func inPin(_ id: String) -> Bool {
        return id == "open-map" || id.hasPrefix("day-tab-")
    }

    /// 捲到整個看得到。在上面就往回捲，在下面就往下捲；捲不動了就停
    @discardableResult
    private func bring(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let element: XCUIElement = see(id, file: file, line: line)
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
            let band: (top: CGFloat, bottom: CGFloat)? = inPin(id) ? nil : pinBand()
            // 狀態列底下點不到；黏在上面的地圖和天數分頁底下也點不到（點下去會開這天的路線）
            if before.minY < 64 {
                drag(0.3, 0.62)
            } else if let band, before.minY < band.bottom, before.maxY > band.top {
                drag(0.3, 0.62)
            } else if before.maxY > bottomLimit() {
                drag(0.66, 0.3)
            } else {
                break
            }
            if element.frame == before { break }
        }
        return element
    }

    private func tapId(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        bring(id, file: file, line: line).tap()
    }

    /// 識別碼可能掛在整格（小標加輸入框）上，先找真的輸入框
    private func fieldById(_ id: String) -> XCUIElement {
        for query in [app.textFields, app.textViews] {
            let hit: XCUIElement = query.matching(identifier: id).firstMatch
            if hit.exists { return hit }
        }
        return byId(id)
    }

    /// 捲到真的點得到的輸入框，點下去打字
    private func enter(_ id: String, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        bring(id, file: file, line: line)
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

    /// 開第 2 天的景福宮那一頁
    private func openPalace(_ extra: [String] = []) {
        openScene("checked", extra)
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p0")
        see("stop-show")
        pause()
    }

    /* ---------- 測試 ---------- */

    func test01建議停留_沒有為什麼排() {
        openPalace()
        shot("一站-最上面")
        let stay: XCUIElement = see("stop-stay")
        XCTAssertTrue(stay.label.contains("建議停留"), "建議停留那一列沒有小標：\(stay.label)")
        XCTAssertTrue(stay.label.contains("約"), "建議停留沒有寫約多久：\(stay.label)")
        XCTAssertTrue(stay.label.contains("（估）"), "建議停留沒有寫（估）：\(stay.label)")
        XCTAssertFalse(stay.label.contains("粗估"), "估的一律寫（估），不用「粗估」小標籤：\(stay.label)")
        // 沒資料的格子不畫：不該出現這幾句
        for gone in ["還沒有須知", "還沒有資料", "還沒記"] {
            XCTAssertEqual(anyElements(containing: gone).count, 0, "一站頁不該再寫「\(gone)」")
        }
        XCTAssertEqual(anyElements(containing: "為什麼排").count, 0, "一站頁不該再有「為什麼排」")
        // 還沒去的站也有加照片的方塊
        bring("stop-add-photo")
        pause()
        shot("一站-照片方塊")
        // 明洞過來搭 3 號線：點開看哪站上、哪站下（2026-12-23）
        bring("stop-leg").tap()
        see("stop-leg-step-0")
        pause()
        shot("一站-地鐵怎麼搭")
    }

    func test03深色大字_怎麼搭() {
        openPalace([
            "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
        ])
        bring("stop-leg").tap()
        bring("stop-leg-step-0")
        pause()
        shot("深色大字-地鐵怎麼搭")
        drag(0.66, 0.4)
        pause()
        shot("深色大字-地鐵怎麼搭-往下捲")
    }

    func test02在這裡花的_韓元台幣_刪掉再復原() {
        openPalace()
        // 還沒去的站收成一列，點了開半頁記（改版研究 5-3）
        let line: XCUIElement = bring("stop-spend-open")
        XCTAssertFalse(line.label.contains("還沒記"), "沒記的時候那一列不寫還沒記：\(line.label)")
        XCTAssertTrue(line.label.contains("記一筆"), "花的那一列沒有寫記一筆：\(line.label)")
        shot("在這裡花的-一列")
        line.tap()
        see("stop-spend-amount")
        // 記一筆一打開，金額那一格就在打字，不用再點一下
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "記一筆打開了，鍵盤沒有自己出來")
        pause()
        XCTAssertEqual(spendRows().count, 0, "還沒記，不該有任何一筆")
        XCTAssertEqual(anyElements(containing: "還沒有記").count, 0, "還沒記的時候不畫「還沒有記」那一列")
        shot("在這裡花的-一打開鍵盤就在")

        enter("stop-spend-amount", "12000")
        enter("stop-spend-note", "門票")
        tapId("stop-spend-add")
        pause()
        XCTAssertTrue(spendRows().firstMatch.waitForExistence(timeout: 8), "記了一筆，列表沒有出現")
        XCTAssertEqual(spendRows().count, 1)
        XCTAssertTrue(anyElements(containing: "₩ 12,000").count > 0, "記的那一筆沒有寫韓元金額")
        shot("在這裡花的-記了韓元")

        // 換台幣再記一筆：合計分開寫，不把台幣當韓元加
        bring("stop-spend-cur")
        app.buttons["台幣"].firstMatch.tap()
        enter("stop-spend-amount", "300")
        tapId("stop-spend-add")
        pause()
        XCTAssertEqual(spendRows().count, 2, "記了台幣那一筆，列表沒有變兩筆")
        XCTAssertTrue(anyElements(containing: "₩ 12,000 和 NT$ 300").count > 0, "合計沒有把韓元和台幣分開寫")
        shot("在這裡花的-韓元和台幣")

        // 點那一筆右邊的「刪掉」，按復原回來
        let row: XCUIElement = spendRows().firstMatch
        let rowId: String = row.identifier
        tapId(rowId)
        pause()
        XCTAssertEqual(spendRows().count, 1, "點了刪掉，那一筆還在")
        see("notice-undo").tap()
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
