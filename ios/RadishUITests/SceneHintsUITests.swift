import XCTest

/// 場景測試：調整這天的「下雨，換成室內的」，和今日頁晚上的末班。找、捲、點在 SceneShared.swift。
/// 換成哪裡、哪些不換在 RadishCoreTests/RainSwapTests.swift 測；這裡沒接 AI，走一次手機自己排的：先列出來、換、復原。
/// 請 AI 換的在 RainAskUITests
final class SceneHintsUITests: SceneUITestCase {
    func test01下雨換成室內的() {
        openScene("seoul-rain")
        tapId("day-tab-2")
        pause()
        see("stop-row-p29")
        see("stop-row-p25")

        openDaySheet(2)
        bring("day-rain", inSheet: true)
        pause()
        shot("調整這天-下雨換室內")
        tapId("day-rain", inSheet: true)
        see("rain-go")
        XCTAssertTrue(see("rain-phone").label.contains("沒有問 AI"), "沒接 AI，要寫是手機自己排的")
        XCTAssertFalse(isThere("rain-ask-go"), "問不到 AI，不該有請 AI 換")
        pause()
        shot("下雨換室內-先列出來")
        byId("rain-go").tap()

        see("notice-undo")
        XCTAssertTrue(waitUntil(timeout: 5) { !self.isThere("stop-row-p29") }, "石村湖還在")
        XCTAssertFalse(isThere("stop-row-p25"), "首爾林還在")
        see("stop-row-p21")
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("day-sheet-when") }, "換好了，調整這天的半頁沒有收掉")
        pause()
        shot("換好了")
        undoFromTitle()
        see("stop-row-p29")
        see("stop-row-p25")
    }

    /// 末班那一行點開，半頁第一次打開就要有字（以前內容和打開分兩個 @State，會拿到空的）
    func test02末班點開有內容() {
        openScene("seoul-night", ["-uitest-hour", "20"])
        openTab("today")
        bring("today-night")
        XCTAssertTrue(
            waitUntil(timeout: 20) { self.byId("today-night").label.contains("回去的末班大概") },
            "沒有寫回住處的末班：\(byId("today-night").label)")
        pause()
        shot("今日-末班")
        tapId("today-night")
        let row: XCUIElement = anyElements(containing: "末班越早").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8), "半頁打開了，裡面沒有末班那句")
        XCTAssertFalse(anyElements(containing: "回弘大").firstMatch.exists, "住明洞，不該列回弘大的末班")
        pause()
        shot("晚上怎麼回去")
    }
}
