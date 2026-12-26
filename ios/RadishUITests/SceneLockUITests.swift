import XCTest

/// 場景測試：改這一站的「鎖住，重排時不動它」和調整這天的「重排這一天」。找、捲、點在 SceneShared.swift。
/// 誰能動、誰不能動在 RadishCoreTests/ReplanDayTests.swift 測；這裡走一次畫面：打開開關、重排、那站還在、復原
final class SceneLockUITests: SceneUITestCase {
    /// 沒接 AI、手機重排：會換掉站的只有首爾（東京手機只換順序）
    func test01鎖住一站再重排這一天() {
        openScene("seoul-lock")
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p10")
        see("stop-title")
        // 2026-12-24（介面重新規劃片 7）：鎖住的開關不在一站頁上了，在右上角「⋯」打開的改這一站半頁裡（stop-menu-lock）
        XCTAssertFalse(isThere("stop-lock"), "一站頁上不該再有鎖住的開關")
        openStopMenu()
        bring("stop-menu-lock", inSheet: true)
        let toggle: XCUIElement = app.switches["stop-menu-lock"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "改這一站半頁沒看到「鎖住，重排時不動它」")
        XCTAssertEqual(toggle.value as? String, "0", "預設不鎖")
        XCTAssertTrue(
            anyElements(containing: "「重排這一天」，這站不會動").firstMatch.waitForExistence(timeout: 5), "沒有講鎖住有什麼用")
        // 點右邊的開關本身，點到字不一定會切
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(timeout: 5) { (toggle.value as? String) == "1" }, "點了要打開")
        pause()
        shot("鎖住，重排時不動它")
        closeSheetAndWait()
        goBack()

        let row: XCUIElement = bring("stop-row-p10")
        XCTAssertTrue(row.label.contains("鎖住"), "清單那一列沒有標鎖住：\(row.label)")
        shot("清單-鎖住的小標")

        openDaySheet(2)
        bring("day-replan", inSheet: true)
        pause()
        shot("調整這天-重排這一天")
        tapId("day-replan", inSheet: true)
        // 先列出會換掉哪幾站，按確定才換
        see("replan-go")
        XCTAssertTrue(see("replan-note").label.contains("沒有問 AI"), "手機排的要寫沒有問 AI")
        XCTAssertFalse(isThere("replan-gone-p10"), "鎖住的站不該列在會換掉的裡面")
        tapId("replan-go", inSheet: true)
        see("notice-undo")
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("day-sheet-when") }, "重排好了，調整這天的半頁沒有收掉")
        pause()
        XCTAssertTrue(byId("stop-row-p10").exists, "鎖住的站不見了")
        let both: Bool = byId("stop-row-p28").exists && byId("stop-row-p29").exists
        XCTAssertFalse(both, "重排之後，另外兩站都沒換")
        shot("重排好了")
        undoFromTitle()
        see("stop-row-p28")
        see("stop-row-p29")
        XCTAssertTrue(byId("stop-row-p10").label.contains("鎖住"), "復原只退重排那一步，鎖還在")
    }

    /// 東京，叫得到 AI：鎖住的站一樣不動，也不列在會換掉的裡面
    func test02鎖住一站_請AI重排這一天() {
        openScene("lock", ["-uitest-dest", "endpoint", "-uitest-ai", "day", "-uitest-agreed"])
        showDay(2)
        tapId("stop-more-tk-shibuya")
        see("stop-menu-when")
        bring("stop-menu-lock", inSheet: true)
        let toggle: XCUIElement = app.switches["stop-menu-lock"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "改這一站半頁沒看到鎖住的開關")
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(timeout: 5) { (toggle.value as? String) == "1" }, "點了要打開")
        closeSheetAndWait()

        openDaySheet(2)
        tapId("day-replan", inSheet: true)
        tapId("day-ask-go", inSheet: true)
        see("replan-go")
        XCTAssertFalse(isThere("replan-gone-tk-shibuya"), "鎖住的站不該列在會換掉的裡面")
        XCTAssertTrue(isThere("replan-gone-tk-ueno"), "AI 沒寫到的站要列在拿掉的裡面")
        shot("鎖住-AI排好了")
        tapId("replan-go", inSheet: true)
        see("notice-undo")
        pause()
        XCTAssertTrue(bring("stop-row-tk-shibuya").label.contains("鎖住"), "鎖住的站要留著，鎖也還在")
        undoFromTitle()
        see("stop-row-tk-ueno")
    }
}
