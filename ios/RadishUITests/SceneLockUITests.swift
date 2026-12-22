import XCTest

/// 場景測試：一站頁的「重排時不要動它」和更多的「重排這一天」。找、捲、點在 SceneShared.swift。
/// 誰能動、誰不能動在 RadishCoreTests/ReplanDayTests.swift 測；這裡走一次畫面：打開開關、重排、那站還在、復原
final class SceneLockUITests: SceneUITestCase {
    func test01鎖住一站再重排這一天() {
        openScene("lock")
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p10")
        bring("stop-lock")
        let toggle: XCUIElement = app.switches["stop-lock"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "一站頁沒看到「重排時不要動它」")
        XCTAssertEqual(toggle.value as? String, "0", "預設不鎖")
        // 點右邊的開關本身，點到字不一定會切
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(timeout: 5) { (toggle.value as? String) == "1" }, "點了要打開")
        pause()
        shot("重排時不要動它")
        goBack()

        let row: XCUIElement = bring("stop-row-p10")
        XCTAssertTrue(row.label.contains("不動"), "清單那一列沒有標不動：\(row.label)")
        shot("清單-不動的小標")

        toTop()
        see("open-more").tap()
        bring("more-replan-day", inSheet: true)
        pause()
        shot("更多-重排這一天")
        tapId("more-replan-day", inSheet: true)
        let undo: XCUIElement = see("notice-undo")
        XCTAssertTrue(byId("stop-row-p10").exists, "鎖住的站不見了")
        let both: Bool = byId("stop-row-p28").exists && byId("stop-row-p29").exists
        XCTAssertFalse(both, "重排之後，另外兩站都沒換")
        shot("重排好了")
        undo.tap()
        see("stop-row-p28")
        see("stop-row-p29")
        XCTAssertTrue(byId("stop-row-p10").label.contains("不動"), "復原只退重排那一步，鎖還在")
    }
}
