import XCTest

/// 更新提示（Packages/UpdateNotice）：更新後的新功能頁、有新版本的小視窗、「我」的「產品更新」開關和測試區。
/// UI 測試不連 App Store，有新版本那張用「我 → 開發測試用」的測試開關叫出來。
/// 判斷規則（一天查一次、同一版只提示一次、版本比較）在套件自己的單元測試。
/// 其他 UI 測試不掛更新提示，這裡都要帶 -uitest-updates。
final class UpdateNoticeUITests: SceneUITestCase {
    private func gone(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let isGone: Bool = waitUntil(timeout: 10) { !isThere(id) }
        XCTAssertTrue(isGone, "\(id) 應該收掉了", file: file, line: line)
    }

    /// 升起來的視窗滑完再拍
    private func settledShot(_ name: String) {
        pause(1)
        shot(name)
    }

    private func openDev() {
        openTab("me")
        tapId("me-row-dev")
        see("me-updates-simulate")
    }

    /// 開關的圓鈕在右邊，點整列正中央不一定會切
    private func flip(_ toggle: XCUIElement) {
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
    }

    /// 存檔在、沒有上次版本的紀錄：從舊版更新上來的人。看一次新功能頁，關掉再開不會再出現
    func test01更新後第一次打開() {
        // 不先切分頁：新功能頁升起來會蓋住分頁列
        launch(reset: true, ["-uitest-scene", "plan", "-uitest-updates"], toTrip: false)
        see("whatsNewTitle", timeout: 30)
        XCTAssertTrue(byId("whatsNewVersion").label.contains("黑桃旅行"), "要寫是哪個 app 的哪一版")
        XCTAssertTrue(byId("whatsNewLine").exists, "至少有一條新功能")
        settledShot("新功能頁")
        app.swipeUp()
        settledShot("新功能頁下半")
        byId("whatsNewDone").tap()
        gone("whatsNewTitle")

        app.terminate()
        launch(reset: false, ["-uitest-updates"])
        seeTabBar(timeout: 40)
        pause(4)
        XCTAssertFalse(isThere("whatsNewTitle"), "第二次打開不再出現")
    }

    /// 全新安裝什麼都不跳；開關預設開著，關掉之後重開還是關著；兩個視窗叫得出來、收得掉
    func test02全新安裝與開關與測試區() {
        launch(reset: true, ["-uitest-updates"])
        seeTabBar(timeout: 40)
        pause(4)
        XCTAssertFalse(isThere("whatsNewTitle"), "全新安裝不出現新功能頁")
        XCTAssertFalse(isThere("updatePromptTitle"))

        openDev()
        bring("me-updates-simulate").tap()
        see("updatePromptTitle", timeout: 30)
        XCTAssertTrue(byId("updatePromptMessage").label.contains("可以更新了"))
        XCTAssertTrue(byId("updatePromptStore").isHittable, "前往 App Store 按得到")
        settledShot("有新版本")
        byId("updatePromptLater").tap()
        gone("updatePromptTitle")

        bring("me-updates-simulate").tap()
        see("updatePromptTitle", timeout: 30)
        pause()
        byId("updatePromptClose").tap()
        gone("updatePromptTitle")

        bring("me-updates-whatsnew").tap()
        see("whatsNewTitle", timeout: 30)
        pause()
        byId("whatsNewDone").tap()
        gone("whatsNewTitle")

        bring("me-updates-clear").tap()
        seeText("更新提示紀錄清掉了")
        shot("測試區")

        goBack()
        bring("me-updates")
        let toggle: XCUIElement = app.switches["me-updates"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "「我」要有「產品更新」開關")
        XCTAssertEqual(toggle.value as? String, "1", "預設開著")
        settledShot("我-產品更新")
        flip(toggle)
        XCTAssertTrue(waitUntil(timeout: 5) { (toggle.value as? String) == "0" }, "點了要關掉")
        shot("我-產品更新關著")

        // 「我」的「新功能」：隨時可以再看一次，產品更新關著也看得到
        tapId("me-row-whatsnew")
        see("news-0", timeout: 30)
        settledShot("我-新功能")
        goBack()

        app.terminate()
        launch(reset: false, ["-uitest-updates"])
        openTab("me")
        bring("me-updates")
        XCTAssertEqual(app.switches["me-updates"].firstMatch.value as? String, "0", "重開之後還是關著")
    }

    /// 按前往 App Store：離開 app，回來時視窗已經收掉
    func test03前往AppStore() {
        launch(reset: true, ["-uitest-updates"])
        openDev()
        bring("me-updates-simulate").tap()
        see("updatePromptStore", timeout: 30)
        pause()
        byId("updatePromptStore").tap()
        // 模擬器沒有 App Store，會用 Safari 開。機器慢的時候 app.state 很久才更新，所以也直接看開起來的那一個
        let safari: XCUIApplication = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        let appStore: XCUIApplication = XCUIApplication(bundleIdentifier: "com.apple.AppStore")
        let left: Bool = waitUntil(timeout: 40) {
            app.state != .runningForeground || safari.state == .runningForeground
                || appStore.state == .runningForeground
        }
        XCTAssertTrue(left, "按了要打開 App Store 的頁面")
        app.activate()
        gone("updatePromptTitle")
    }

    /// 深色、大字：字放得下，按鈕按得到
    func test04深色大字() {
        launch(
            reset: true,
            [
                "-uitest-updates", "-uitest-dark",
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
            ])
        openTab("me")
        bring("me-updates")
        settledShot("深色大字-我")
        tapId("me-row-dev")
        bring("me-updates-simulate").tap()
        see("updatePromptTitle", timeout: 30)
        pause()
        XCTAssertTrue(byId("updatePromptStore").isHittable, "大字時前往 App Store 按得到")
        shot("深色大字-有新版本")
        byId("updatePromptClose").tap()
        gone("updatePromptTitle")
        bring("me-updates-whatsnew").tap()
        see("whatsNewTitle", timeout: 30)
        pause()
        XCTAssertTrue(byId("whatsNewDone").isHittable, "大字時知道了按得到")
        shot("深色大字-新功能頁")
        byId("whatsNewDone").tap()
        gone("whatsNewTitle")
    }
}
