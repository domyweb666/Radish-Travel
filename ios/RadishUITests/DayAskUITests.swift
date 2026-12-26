import XCTest

/// 重排這一天請 AI 換個排法（2026-12-26，Components/ReplanDayRow.swift 的 DayAskSheet）。
/// 假的 AI（App/UITestScenes+AskOnce.swift 的 day）：第一個能動的站移到最後一段、其他沒提；第一段和最後一段各加一個；
/// 另外多給一個別天的、一個 remove，都要丟掉。沒接 AI 的走法在 DaySheetUITests、SceneLockUITests、AnyCityUITests
final class DayAskUITests: SceneUITestCase {
    private func openAsk(_ scene: String, _ extra: [String]) {
        openScene(scene, extra)
        showDay(2)
        openDaySheet(2)
        tapId("day-replan", inSheet: true)
    }

    /// 這一天名字有這幾個字的那一列
    private func row(_ title: String) -> XCUIElement {
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-", title)
        return app.descendants(matching: .any).matching(rule).firstMatch
    }

    /// 確認那張「換上」裡名字有這幾個字的那一列
    private func fresh(_ title: String) -> XCUIElement {
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "replan-new-", title)
        return app.descendants(matching: .any).matching(rule).firstMatch
    }

    private func sheetGone(file: StaticString = #filePath, line: UInt = #line) {
        let gone: Bool = waitUntil(timeout: 10) { !self.isThere("day-sheet-when") }
        XCTAssertTrue(gone, "換好了，調整這天半頁沒有收掉", file: file, line: line)
    }

    /// 東京那三站都是自己加的：都留著，只多兩站
    func test01東京_自己加的都留著_復原() {
        openAsk("tokyo", ["-uitest-dest", "endpoint", "-uitest-ai", "day", "-uitest-agreed"])
        XCTAssertTrue(see("day-ask-cost").label.contains("會用掉一句"), byId("day-ask-cost").label)
        XCTAssertFalse(isThere("replan-go"), "還沒按，不該自己去問")
        shot("重排這一天-東京-還沒問")
        tapId("day-ask-go", inSheet: true)
        see("replan-go")
        let first: XCUIElement = fresh("東京國立博物館")
        XCTAssertTrue(first.exists && first.label.contains("未核對"), "換上的要列出來、標未核對")
        XCTAssertTrue(fresh("墨田水族館").exists, "第二個換上的沒有列")
        XCTAssertFalse(hasText("別天的地方"), "別天的要丟掉")
        XCTAssertFalse(hasText("找好了，你看一下"), "AI 講的話不顯示")
        pause()
        shot("重排這一天-東京-先列出來")
        tapId("replan-go", inSheet: true)
        sheetGone()
        see("notice-undo")
        for name in ["淺草寺", "澀谷天空", "上野公園", "東京國立博物館", "墨田水族館"] {
            XCTAssertTrue(row(name).waitForExistence(timeout: 10), "清單沒有\(name)")
        }
        pause()
        shot("重排這一天-東京-換好了")
        undoFromTitle()
        XCTAssertTrue(waitUntil(timeout: 10) { !self.row("墨田水族館").exists }, "復原之後，換上的還在")
        XCTAssertTrue(row("淺草寺").exists, "復原之後，原本的不見了")
    }

    /// 先不要什麼都不變，再按要重新問；確定才換，一次復原
    func test02首爾_先不要_再確定_復原() {
        openAsk("seoul-lock", ["-uitest-dest", "endpoint", "-uitest-ai", "day", "-uitest-agreed"])
        tapId("day-ask-go", inSheet: true)
        see("replan-go")
        XCTAssertTrue(isThere("replan-move-p28"), "換時段的要列出來")
        XCTAssertTrue(isThere("replan-gone-p10") && isThere("replan-gone-p29"), "拿掉的要列出來")
        XCTAssertFalse(hasText("東京國立博物館"), "首爾的行程列出東京的地方，假的 AI 認錯城市")
        XCTAssertTrue(hasText("測試用的展覽館"), "清單裡沒有的地方沒有列出來")
        shot("重排這一天-首爾-先列出來")
        tapId("replan-cancel", inSheet: true)
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("replan-go") }, "按了先不要，那一張沒有收掉")
        pause()
        tapId("day-replan", inSheet: true)
        tapId("day-ask-go", inSheet: true)
        tapId("replan-go", inSheet: true)
        sheetGone()
        see("notice-undo")
        see("stop-row-p28")
        XCTAssertFalse(isThere("stop-row-p10"), "列了會拿掉，換好卻還在")
        undoFromTitle()
        see("stop-row-p10")
        see("stop-row-p29")
    }

    /// 沒找到、沒回好都照實講，不自動換成手機排；按了用手機排才排，寫沒有問 AI
    func test03沒找到_沒回好_用手機排() {
        openAsk("tokyo", ["-uitest-dest", "endpoint", "-uitest-ai", "day-none", "-uitest-agreed"])
        XCTAssertFalse(isThere("day-ask-phone"), "平常不放用手機排")
        tapId("day-ask-go", inSheet: true)
        see("day-ask-none")
        XCTAssertTrue(see("day-ask-phone-note").label.contains("自己加的站也可能換時段"), byId("day-ask-phone-note").label)
        shot("重排這一天-沒找到")

        openAsk("seoul-lock", ["-uitest-dest", "endpoint", "-uitest-ai", "fail", "-uitest-agreed"])
        tapId("day-ask-go", inSheet: true)
        see("day-ask-failed")
        XCTAssertTrue(byId("day-ask-go").label.contains("再試一次"), byId("day-ask-go").label)
        XCTAssertFalse(isThere("replan-go"), "沒回好不該自己換成手機排")
        XCTAssertFalse(isThere("day-ask-phone-note"), "首爾用手機排，自己加的也不會動，不該寫會換時段")
        shot("重排這一天-沒回好")
        tapId("day-ask-phone", inSheet: true)
        XCTAssertTrue(see("replan-note").label.contains("沒有問 AI"), byId("replan-note").label)
        shot("重排這一天-用手機排")
    }

    func test04先問同意_先不要就不送() {
        openAsk("tokyo", ["-uitest-dest", "endpoint", "-uitest-ai", "day"])
        tapId("day-ask-go", inSheet: true)
        see("day-ask-consent-title")
        shot("重排這一天-同意頁")
        tapId("day-ask-consent-no", inSheet: true)
        see("day-ask-go")
        XCTAssertFalse(isThere("replan-go"), "按了先不要，不該送出去")
        tapId("day-ask-go", inSheet: true)
        tapId("day-ask-consent-yes", inSheet: true)
        see("replan-go")
    }

    /// 沒網路：手機直接排，東京只換順序
    func test05東京沒網路_手機排() {
        openAsk("tokyo", ["-uitest-dest", "endpoint", "-uitest-agreed", "-uitest-offline"])
        XCTAssertTrue(anyElements(containing: "沒有問 AI，只換順序").firstMatch.waitForExistence(timeout: 12), "沒有寫是手機排的")
        XCTAssertFalse(isThere("day-ask-go"), "沒網路，不該開請 AI 的那張")
        shot("重排這一天-東京沒網路")
    }
}
