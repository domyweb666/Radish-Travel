import XCTest

/// 暫時的：走一遍支援對話並截圖，驗完就刪。不按傳送：後面接的是正式資料庫。
final class SupportShotsUITests: SceneUITestCase {
    private static let xxxl: [String] = [
        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
    ]

    func test1淺色() {
        walk("light", [])
    }

    func test2深色() {
        walk("dark", ["-uitest-dark"])
    }

    func test3最大字級() {
        walk("large", Self.xxxl)
    }

    /// 檔名照 light-1-settings.png，寫到截圖資料夾
    private func save(_ name: String) {
        let png: Data = XCUIScreen.main.screenshot().pngRepresentation
        guard let dir = ProcessInfo.processInfo.environment["RADISH_SCREENSHOT_DIR"], !dir.isEmpty else {
            XCTFail("沒有截圖資料夾")
            return
        }
        do {
            try png.write(to: URL(fileURLWithPath: dir, isDirectory: true).appendingPathComponent(name + ".png"))
        } catch {
            XCTFail("截圖寫不進去：\(error)")
        }
    }

    /// 量位置印進紀錄，看圖之外再對一次數字
    private func measure(_ mode: String, _ what: String, _ element: XCUIElement) {
        let frame: String = element.exists ? "\(element.frame)" : "沒有"
        print("MEASURE \(mode) \(what) \(frame)")
    }

    private func button(_ part: String) -> XCUIElement {
        return app.buttons.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func walk(_ mode: String, _ extra: [String]) {
        openScene("trip", extra)
        openTab("me")
        let row: XCUIElement = see("me-row-support")
        // 整列露在分頁列上面才算看得到；再多留一點，下面那行灰字也拍得到
        for _ in 0..<10 where !row.isHittable || row.frame.maxY > bottomLimit(false) - 60 {
            drag(0.6, 0.4)
        }
        pause()
        measure(mode, "設定列", row)
        save("\(mode)-1-settings")

        row.tap()
        let new: XCUIElement = button("回報新問題")
        XCTAssertTrue(new.waitForExistence(timeout: 10), "沒有進到我的回報")
        pause(3)
        save("\(mode)-2-list")

        new.tap()
        let send: XCUIElement = button("傳送")
        XCTAssertTrue(send.waitForExistence(timeout: 10), "沒有進到對話頁")
        pause(2)
        measure(mode, "傳送鈕（沒鍵盤）", send)
        measure(mode, "分頁列", app.tabBars.firstMatch)
        XCTAssertFalse(send.isEnabled, "還沒寫字，傳送不該能按")
        save("\(mode)-3-chat")
        if mode == "large" {
            drag(0.6, 0.3)
            pause()
            save("\(mode)-3b-chat-scrolled")
        }

        let field: XCUIElement = app.descendants(matching: .any)
            .matching(NSPredicate(format: "elementType IN {49, 52}")).firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "沒看到輸入框")
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10), "鍵盤沒出來")
        field.typeText("換成深色之後，地圖上的字看不清楚\n第二行")
        pause()
        measure(mode, "輸入框", field)
        measure(mode, "傳送鈕（有鍵盤）", send)
        measure(mode, "鍵盤", app.keyboards.firstMatch)
        save("\(mode)-4-typing")
        XCTAssertTrue(send.isEnabled, "寫了字，傳送應該能按")
        XCTAssertTrue(button("附上截圖").exists, "沒看到附圖鈕")

        goBack()
        XCTAssertTrue(new.waitForExistence(timeout: 10), "返回沒有回到我的回報")
        pause()
        save("\(mode)-5-back-list")
        goBack()
        XCTAssertTrue(see("me-row-support").isHittable, "返回沒有回到我")
        pause()
        save("\(mode)-6-back-settings")
    }
}
