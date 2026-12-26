import XCTest

/// 下雨請 AI 換成室內的（2026-12-26，Components/RainRow.swift、RadishCore/RainAsk.swift）。
/// 假的 AI 在 App/UITestScenes+AskOnce.swift 的 rainOps。沒接 AI、手機自己排的在 SceneHintsUITests test01。
/// 場景 seoul-rain：首爾第 2 天上午石村湖（p29）、下午首爾林（p25）、晚上弘大的夜晚（p21）。
/// 場景 tokyo-ai：東京第 2 天三站都是 AI 提的（tokyo 的每一站是自己加的，不能換）。
/// 超過 10 公里、重複這些在 RadishCoreTests/RainAskTests.swift
final class RainAskUITests: SceneUITestCase {
    private let agreed: [String] = ["-uitest-dest", "endpoint", "-uitest-agreed"]

    /// 開場景、開第 2 天的調整這天、按下雨那一列
    private func openRain(_ extra: [String], file: StaticString = #filePath, line: UInt = #line) {
        openScene("seoul-rain", extra)
        openDaySheet(2, file: file, line: line)
        tapId("day-rain", inSheet: true, file: file, line: line)
        pause()
    }

    /// 按了才送；先列出來，沒核對的寫出來；按了才換，復原一步回來
    func test01請AI換_先列出來_換_復原() {
        openRain(agreed + ["-uitest-ai", "rain"])
        XCTAssertTrue(see("rain-ask-cost").label.contains("會用掉一句"), byId("rain-ask-cost").label)
        XCTAssertFalse(isThere("rain-go"), "還沒按，不該自己去問")
        shot("下雨請AI-還沒找")
        tapId("rain-ask-go", inSheet: true)
        // 晚上那一站拿到的是清單裡沒有的展覽館
        let row: XCUIElement = see("rain-ask-row-p21")
        XCTAssertTrue(row.label.contains("測試用的展覽館"), row.label)
        XCTAssertTrue(row.label.contains("AI 說在室內，沒核對"), row.label)
        XCTAssertTrue(row.label.contains("晚上可能沒開"), row.label)
        XCTAssertFalse(hasText("測試用的公園"), "公園不該收")
        XCTAssertFalse(hasText("找好了，你看一下"), "AI 的回話不顯示")
        pause()
        shot("下雨請AI-先列出來")
        tapId("rain-go", inSheet: true)
        XCTAssertTrue(waitUntil(timeout: 15) { !self.isThere("day-sheet-when") }, "換好了，半頁沒有收掉")
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("stop-row-p21") }, "弘大的夜晚還在")
        shot("下雨請AI-換好了")
        undoFromTitle()
        see("stop-row-p21")
        see("stop-row-p29")
        see("stop-row-p25")
    }

    /// AI 給空的是「都在室內」，不是沒找到；沒回好放再試一次和用手機排
    func test02都在室內_沒回好_用手機排() {
        openRain(agreed + ["-uitest-ai", "rain-none"])
        tapId("rain-ask-go", inSheet: true)
        XCTAssertTrue(see("rain-ask-indoor").label.contains("不用換"), byId("rain-ask-indoor").label)
        XCTAssertFalse(isThere("rain-ask-none"), "都在室內不是沒找到")
        XCTAssertTrue(see("rain-ask-go").label.contains("再看一次"), byId("rain-ask-go").label)
        XCTAssertTrue(see("rain-ask-cost").label.contains("會用掉一句"), byId("rain-ask-cost").label)
        shot("下雨請AI-都在室內")

        openRain(agreed + ["-uitest-ai", "fail"])
        tapId("rain-ask-go", inSheet: true)
        see("rain-ask-failed")
        XCTAssertTrue(byId("rain-ask-go").label.contains("再試一次"), byId("rain-ask-go").label)
        shot("下雨請AI-沒回好")
        tapId("rain-ask-phone", inSheet: true)
        XCTAssertTrue(see("rain-phone").label.contains("沒有問 AI"), byId("rain-phone").label)
        see("rain-go")
        shot("下雨-用手機排")
        tapId("rain-cancel", inSheet: true)
        closeSheetAndWait()
        see("stop-row-p29")
    }

    /// 沒網路：首爾直接列手機自己排的
    func test03沒網路_手機自己排() {
        openRain(agreed + ["-uitest-ai", "rain", "-uitest-offline"])
        see("rain-phone")
        see("rain-go")
        XCTAssertFalse(isThere("rain-ask-go"), "沒網路，不該有請 AI 換")
        shot("下雨-沒網路")
    }

    /// 第一次先問同意，先不要就不送
    func test04先問同意() {
        openRain(["-uitest-dest", "endpoint", "-uitest-ai", "rain"])
        tapId("rain-ask-go", inSheet: true)
        see("rain-ask-consent-title")
        shot("下雨請AI-同意頁")
        tapId("rain-ask-consent-no", inSheet: true)
        see("rain-ask-go")
        XCTAssertFalse(isThere("rain-go"), "按了先不要，不該送出去")
    }

    func test05深色大字() {
        let look: [String] = [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL", "-uitest-dark",
        ]
        openRain(agreed + ["-uitest-ai", "rain"] + look)
        tapId("rain-ask-go", inSheet: true)
        see("rain-go")
        shot("下雨請AI-深色大字")
        bring("rain-ask-go", inSheet: true)
        shot("下雨請AI-深色大字-最下面")
    }

    /// 東京那趟這一天名字有這幾個字的那一列
    private func tokyoRow(_ title: String) -> XCUIElement {
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-", title)
        return app.descendants(matching: .any).matching(rule).firstMatch
    }

    /// 東京：一樣先列出來、按了才換，復原一步回來；沒有用手機排
    func test06東京請AI換_換_復原() {
        openScene("tokyo-ai", agreed + ["-uitest-ai", "rain"])
        openDaySheet(2)
        tapId("day-rain", inSheet: true)
        XCTAssertTrue(see("rain-ask-go").isEnabled)
        XCTAssertFalse(isThere("rain-ask-phone"), "東京沒有手機規則可以換")
        tapId("rain-ask-go", inSheet: true)
        see("rain-go")
        seeText("東京國立博物館")
        XCTAssertFalse(hasText("測試用的公園"), "公園不該收")
        pause()
        shot("下雨請AI-東京-先列出來")
        tapId("rain-go", inSheet: true)
        XCTAssertTrue(waitUntil(timeout: 15) { !self.isThere("day-sheet-when") }, "換好了，半頁沒有收掉")
        XCTAssertTrue(tokyoRow("東京國立博物館").waitForExistence(timeout: 10), "清單沒有換上去的那一站")
        XCTAssertFalse(tokyoRow("淺草寺").exists, "換掉之後，清單還有淺草寺")
        shot("下雨請AI-東京-換好了")
        undoFromTitle()
        XCTAssertTrue(tokyoRow("淺草寺").waitForExistence(timeout: 10), "復原之後，淺草寺沒有回來")
        XCTAssertFalse(tokyoRow("東京國立博物館").exists, "復原之後，換上去的那一站還在")
    }
}
