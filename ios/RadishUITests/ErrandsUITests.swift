import XCTest

/// 代購：從準備的「代購」那一列進去（2026-12-24 以前是旅程須知上面切換的一段），加一樣、點一下勾買到、按復原退回還沒買。
/// 2026-12-15 起加一樣只問買什麼、誰託的，買什麼打完按鍵盤的完成就加進去（不用再按「加進代購」）。
/// 用現有的場景 plan（出發前的一趟，沒有代購）開，不另外做場景。找、捲、點在 SceneShared.swift。
final class ErrandsUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "Errands-" + method
    }

    /// 捲到真的點得到的輸入框，點下去打字
    private func enter(_ id: String, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        bring(id, file: file, line: line)
        let field: XCUIElement = fieldById(id)
        XCTAssertTrue(field.isHittable, "點不到輸入框 \(id)", file: file, line: line)
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "點了 \(id)，鍵盤沒有出來", file: file, line: line)
        // 打完按換行收鍵盤：下一格可能在鍵盤底下，捲不到
        field.typeText(text + "\n")
        pause()
    }

    /// 代購的每一列（點了勾買到的那一格）
    private func rows() -> XCUIElementQuery {
        return app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "errand-row-"))
    }

    /// 那一列現在念的是買到了還是還沒買
    private func state(_ element: XCUIElement) -> String {
        return (element.value as? String) ?? ""
    }

    /* ---------- 測試 ---------- */

    func test01加一樣_勾買到_復原() {
        openScene("plan")
        openGuide("代購")
        // 空的時候就是加一樣那張卡，只有買什麼、誰託的
        see("errand-what")
        pause()
        XCTAssertEqual(rows().count, 0)
        XCTAssertFalse(isThere("errand-qty"), "加一樣不該問幾個")
        XCTAssertFalse(isThere("errand-note"), "加一樣不該問備註")
        shot("代購-空的")

        // 先寫誰託的，買什麼打完按完成就加進去
        enter("errand-who", "媽媽")
        enter("errand-what", "面膜")
        pause()
        XCTAssertTrue(rows().firstMatch.waitForExistence(timeout: 8), "買什麼按了完成，沒有加進去")
        XCTAssertEqual(rows().count, 1)
        // 寫過的名字變成點選的，旁邊一顆「其他人」
        XCTAssertTrue(see("errand-who-other").exists, "寫過名字之後，誰託的沒有變成點選")
        XCTAssertTrue(see("errands-left").label.contains("還差 1 樣"), "最上面沒有寫還差 1 樣")
        XCTAssertTrue(anyElements(containing: "媽媽").count > 0, "沒有照誰託的分組")
        shot("代購-加了一樣")

        // 點一下勾買到，馬上按提示條的復原，退回還沒買。
        // 提示條只留 8 秒，雲端機器查一次畫面要一兩秒：中間不要插別的檢查或截圖，不然還沒按到它就收了。
        // 沒勾到的話這裡一定紅：沒有復原可按，或復原到的是「加一樣」，那一列會不見
        let rowId: String = rows().firstMatch.identifier
        tapId(rowId)
        see("notice-undo").tap()
        pause()
        XCTAssertEqual(state(see(rowId)), "還沒買", "按了復原，那一列沒有退回還沒買")
        XCTAssertTrue(see("errands-left").label.contains("還差 1 樣"), "復原之後最上面沒有改回還差 1 樣")
        shot("代購-復原之後")

        // 再勾一次，這次留著，慢慢看勾起來的樣子
        tapId(rowId)
        pause()
        XCTAssertEqual(state(byId(rowId)), "買到了", "點了那一列沒有勾起來")
        XCTAssertTrue(see("errands-left").label.contains("都買到了"), "勾完最上面沒有寫都買到了")
        shot("代購-勾買到")

        // 返回是準備最上層：全買到了，代購那一列右邊寫都買到了，不留「1 樣」，也不寫還差幾樣
        goBack()
        let row: String = see("prep-row-errands").label
        XCTAssertTrue(row.contains("都買到了"), "都買到了，準備的代購那一列沒有寫：\(row)")
        XCTAssertFalse(row.contains("1 樣"), "都買到了，準備的代購那一列還寫 1 樣：\(row)")
        XCTAssertFalse(row.contains("還差"), "準備最上層不寫還差幾樣：\(row)")
        pause()
        shot("代購-回到準備")
    }
}
