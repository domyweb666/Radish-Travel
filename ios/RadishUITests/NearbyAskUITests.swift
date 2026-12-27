import XCTest

/// 附近還有什麼，請 AI 找三個（Sheets/NearbySheet.swift，假的回話在 App/UITestScenes+AskOnce.swift 的 nearby）。
/// 沒帶 -uitest-places 時地圖一律回查不了：三個都列，寫不知道多遠、未核對。帶了的話假地圖沒有這幾個地方，一個都不列。
/// 查到位置之後照遠近排、擋 5 公里、送出去的不帶座標，在 RadishCore 的 NearbyAskTests
final class NearbyAskUITests: SceneUITestCase {
    private let ai: [String] = ["-uitest-dest", "endpoint", "-uitest-agreed", "-uitest-ai"]

    /// 旅途中：從今日的下一站卡下面打開
    private func openNear(_ scene: String, _ extra: [String]) {
        openScene(scene, extra)
        openTab("today")
        tapId("next-nearby")
        see("nearby-origin")
    }

    private func row(_ title: String) -> XCUIElement {
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-", title)
        return app.descendants(matching: .any).matching(rule).firstMatch
    }

    private func waitGone(_ id: String, _ message: String) {
        let gone: Bool = waitUntil(timeout: 10) { !self.isThere(id) }
        XCTAssertTrue(gone, message)
    }

    /// 按了才送；能排的時段不只一個就自己挑；排進去一步可以復原
    func test01東京請AI找三個_挑時段排進去_復原() {
        openNear("tokyo-day", ai + ["nearby"])
        XCTAssertFalse(isThere("nearby-idea-0"), "還沒按，不該自己去問")
        XCTAssertFalse(isThere("nearby-phone"), "東京沒有手機算的")
        XCTAssertTrue(see("nearby-ai-cost").label.contains("會用掉一句"), byId("nearby-ai-cost").label)
        shot("東京附近-還沒找")
        tapId("nearby-ai-go", inSheet: true)
        see("nearby-idea-2")
        let line: String = see("nearby-idea-line-0").label
        XCTAssertTrue(line.contains("不知道多遠") && line.contains("未核對"), line)
        XCTAssertTrue(byId("nearby-origin").label.contains("可能超過 5 公里"), byId("nearby-origin").label)
        XCTAssertFalse(isThere("nearby-idea-3"), "最多列三個")
        XCTAssertFalse(hasText("找好了，你看一下。"), "不該顯示 AI 的回話")
        pause()
        shot("東京附近-找到了")

        // 關掉再開：找到的還在
        closeSheetAndWait()
        tapId("next-nearby")
        see("nearby-idea-0")

        tapId("nearby-idea-add-0", inSheet: true)
        let pm: XCUIElement = app.buttons.matching(named("下午")).firstMatch
        XCTAssertTrue(pm.waitForExistence(timeout: 10), "選單沒有下午")
        pause()
        shot("東京附近-挑時段")
        pm.tap()
        waitGone("nearby-origin", "排進去之後，半頁沒有收掉")
        openTab("trip")
        showDay(2)
        XCTAssertTrue(row("東京國立博物館").waitForExistence(timeout: 10), "清單沒有排進去的那一站")
        shot("東京附近-排進去了")
        undoFromTitle()
        let back: Bool = waitUntil(timeout: 10) { !self.row("東京國立博物館").exists }
        XCTAssertTrue(back, "復原之後，排進去的那一站還在")
    }

    /// 沒找到、地圖都查不到、沒回好、沒網路：照實講，都可以再試
    func test02東京附近_沒找到_查不到_沒回好_沒網路() {
        openNear("tokyo-day", ai + ["nearby-none"])
        tapId("nearby-ai-go", inSheet: true)
        XCTAssertTrue(see("nearby-ai-none").label.contains("這次沒找到"), byId("nearby-ai-none").label)
        XCTAssertTrue(see("nearby-ai-go").label.contains("再試一次"), byId("nearby-ai-go").label)
        shot("東京附近-沒找到")

        openNear("tokyo-day", ai + ["nearby", "-uitest-places"])
        tapId("nearby-ai-go", inSheet: true)
        XCTAssertTrue(see("nearby-ai-none").label.contains("地圖上都查不到"), byId("nearby-ai-none").label)
        XCTAssertFalse(isThere("nearby-idea-0"), "地圖上沒有的不該列")

        openNear("tokyo-day", ai + ["fail"])
        tapId("nearby-ai-go", inSheet: true)
        see("nearby-ai-failed")
        shot("東京附近-沒回好")

        openNear("tokyo-day", ai + ["nearby", "-uitest-offline"])
        see("nearby-ai-offline")
        XCTAssertFalse(byId("nearby-ai-go").isEnabled, "沒網路，不該按得下去")
        shot("東京附近-沒網路")
    }

    /// 沒接 AI：入口還是在，講原因、附自己加一站。從這趟的那一天進去
    func test03東京附近_叫不到AI_自己加一站() {
        openScene("tokyo")
        showDay(2)
        tapId("day-nearby-2")
        see("nearby-ai-off")
        XCTAssertFalse(isThere("nearby-ai-go"), "問不到 AI，不該有請 AI 找")
        XCTAssertFalse(isThere("nearby-origin"), "找不了，不該寫找 5 公里內的")
        shot("東京附近-叫不到AI")
        tapId("nearby-ai-own", inSheet: true)
        see("add-name")
    }

    /// 首爾：打開先看到手機算的，下面同一顆；AI 找的列在下面，手機算的還在
    func test04首爾附近_手機算的在上面_AI的在下面() {
        openNear("seoul-trip", ai + ["nearby"])
        see("nearby-pick-0")
        XCTAssertTrue(see("nearby-phone").label.contains("沒有問 AI"), byId("nearby-phone").label)
        tapId("nearby-ai-go", inSheet: true)
        bring("nearby-idea-0", inSheet: true)
        XCTAssertFalse(hasText("東京國立博物館"), "首爾的附近列出東京的地方，假的 AI 認錯城市")
        shot("首爾附近-AI找的")
        XCTAssertTrue(isThere("nearby-pick-0"), "請 AI 找了之後，手機算的不見了")
    }

    func test05東京附近_深色大字() {
        let look: [String] = [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL", "-uitest-dark",
        ]
        openNear("tokyo-day", look + ai + ["nearby"])
        tapId("nearby-ai-go", inSheet: true)
        see("nearby-idea-0")
        bring("nearby-idea-add-0", inSheet: true)
        shot("東京附近-深色大字")
    }
}
