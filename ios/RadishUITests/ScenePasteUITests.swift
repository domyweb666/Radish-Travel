import XCTest

/// 貼文字行程（2026-12-23，包 6）。貼的字用 -uitest-paste 給，不碰鍵盤、不連網。
/// 各種寫法怎麼拆在 RadishCoreTests/PasteTripTests.swift 測；這裡走一次畫面：看分得對不對、看不懂的選不用、排進去、復原。
/// 首爾（seoul-paste）貼的景福宮對得到資料包那一站 p0；東京（paste-tokyo）沒有資料包，淺草寺當成自己加的一站
final class ScenePasteUITests: SceneUITestCase {
    /// ⏎ 是換行：啟動參數裡放真的換行，app 只收得到第一行（UITestScenes.pasted 會換回來）
    private static let text: String = "第 2 天⏎上午 10:00 景福宮⏎下午 阿姨說的湯飯⏎交通：地鐵 3 號線"
    private static let tokyoText: String = "第 2 天⏎上午 10:00 淺草寺⏎下午 阿姨說的炸豬排⏎交通：地鐵銀座線"

    func test91貼一段行程排進這趟再復原() {
        openScene("seoul-paste", ["-uitest-paste", ScenePasteUITests.text])
        showDay(2)
        XCTAssertFalse(isThere("stop-row-p0"), "貼之前第 2 天不該有景福宮")
        openTripSettings()
        tapId("set-paste")
        see("paste-text")
        pause()
        shot("貼行程-輸入框")
        let typed: String = fieldById("paste-text").value as? String ?? ""
        XCTAssertTrue(typed.contains("地鐵 3 號線"), "輸入框裡沒有整段字，只有：\(typed)")
        tapId("paste-look", inSheet: true)
        // 第 0 列是天的標題，1、2 是兩站，3 是看不懂的交通
        XCTAssertTrue(see("paste-stop-1").label.contains("景福宮"), "第一站沒有讀到景福宮")
        shot("貼行程-看分得對不對")
        let go: XCUIElement = bring("paste-go", inSheet: true)
        XCTAssertFalse(go.isEnabled, "還有一行沒決定，不該能按")
        tapId("paste-skip-3", inSheet: true)
        bring("paste-go", inSheet: true)
        XCTAssertTrue(waitUntil(timeout: 5) { self.byId("paste-go").isEnabled }, "都選完了要能按")
        shot("貼行程-都選完了")
        tapId("paste-go", inSheet: true)
        // 排進去之後自己回到這趟，不停在這趟的設定
        see("notice-undo")
        see("stop-row-p0")
        XCTAssertTrue(byId("stop-row-p29").exists, "原本排的站不見了")
        shot("貼行程-排進來了")
        undoFromTitle()
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("stop-row-p0") }, "復原之後貼的站還在")
        XCTAssertTrue(byId("stop-row-p29").exists, "復原把原本的站弄不見了")
    }

    func test93東京_貼一段行程排進這趟再復原() {
        openScene("paste-tokyo", ["-uitest-paste", ScenePasteUITests.tokyoText])
        showDay(2)
        // 沒有資料包，貼進來的站代號是當場取的（m 開頭），用名字認
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-m", "淺草寺")
        let pasted: XCUIElementQuery = app.descendants(matching: .any).matching(rule)
        XCTAssertEqual(pasted.count, 0, "貼之前第 2 天不該有淺草寺")
        see("stop-row-tk-ueno")
        openTripSettings()
        tapId("set-paste")
        see("paste-text")
        pause()
        let typed: String = fieldById("paste-text").value as? String ?? ""
        XCTAssertTrue(typed.contains("地鐵銀座線"), "輸入框裡沒有整段字，只有：\(typed)")
        tapId("paste-look", inSheet: true)
        // 第 0 列是天的標題，1、2 是兩站，3 是看不懂的交通
        XCTAssertTrue(see("paste-stop-1").label.contains("淺草寺"), "第一站沒有讀到淺草寺")
        shot("東京貼行程-看分得對不對")
        let go: XCUIElement = bring("paste-go", inSheet: true)
        XCTAssertFalse(go.isEnabled, "還有一行沒決定，不該能按")
        tapId("paste-skip-3", inSheet: true)
        bring("paste-go", inSheet: true)
        XCTAssertTrue(waitUntil(timeout: 5) { self.byId("paste-go").isEnabled }, "都選完了要能按")
        tapId("paste-go", inSheet: true)
        see("notice-undo")
        XCTAssertTrue(waitUntil(timeout: 10) { pasted.count > 0 }, "排進去之後，第 2 天的清單沒看到淺草寺")
        XCTAssertTrue(byId("stop-row-tk-ueno").exists, "原本排的站不見了")
        shot("東京貼行程-排進來了")
        undoFromTitle()
        XCTAssertTrue(waitUntil(timeout: 10) { pasted.count == 0 }, "復原之後貼的站還在")
        XCTAssertTrue(byId("stop-row-tk-ueno").exists, "復原把原本的站弄不見了")
    }

    func test92深色大字_貼行程兩步() {
        openScene(
            "seoul-paste",
            [
                "-uitest-paste", ScenePasteUITests.text, "-uitest-dark", "-UIPreferredContentSizeCategoryName",
                "UICTContentSizeCategoryAccessibilityL",
            ])
        see("day-tab-1")
        openTripSettings()
        tapId("set-paste")
        see("paste-text")
        pause()
        shot("深色大字-貼行程-輸入框")
        tapId("paste-look", inSheet: true)
        see("paste-stop-1")
        pause()
        shot("深色大字-貼行程-看分得對不對")
        bring("paste-skip-3", inSheet: true)
        pause()
        shot("深色大字-貼行程-看不懂的")
        bring("paste-go", inSheet: true)
        pause()
        shot("深色大字-貼行程-最下面")
    }
}
