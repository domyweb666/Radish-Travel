import XCTest

/// 場景測試：更多的「這天下雨，換成室內的」。找、捲、點在 SceneShared.swift。
/// 換成哪裡、哪些不換在 RadishCoreTests/RainSwapTests.swift 測；這裡走一次畫面：先列出來、換、復原
final class SceneHintsUITests: SceneUITestCase {
    func test01下雨換成室內的() {
        openScene("rain")
        tapId("day-tab-2")
        pause()
        see("stop-row-p29")
        see("stop-row-p25")

        toTop()
        see("open-more").tap()
        bring("more-rain", inSheet: true)
        pause()
        shot("更多-下雨換室內")
        tapId("more-rain", inSheet: true)
        see("rain-go")
        pause()
        shot("下雨換室內-先列出來")
        byId("rain-go").tap()

        let undo: XCUIElement = see("notice-undo")
        XCTAssertTrue(waitUntil(timeout: 5) { !self.byId("stop-row-p29").exists }, "石村湖還在")
        XCTAssertFalse(byId("stop-row-p25").exists, "首爾林還在")
        see("stop-row-p21")
        shot("換好了")
        undo.tap()
        see("stop-row-p29")
        see("stop-row-p25")
    }
}
