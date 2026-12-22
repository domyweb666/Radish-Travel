import XCTest

/// 場景測試：更多 → 傳給旅伴看。找、捲、點在 SceneShared.swift。
/// 檔案裡放了什麼、私人欄位有沒有漏，在 RadishCoreTests/ShareTripTests.swift 測；這裡看三顆都在、
/// 住的地方預設不放、大字版的 PDF 真的排得出來（只有模擬器跑得到系統的列印排版）
final class SceneShareUITests: SceneUITestCase {
    func test01傳給旅伴三種傳法() {
        openScene("share")
        toTop()
        see("open-more").tap()
        tapId("more-share", inSheet: true)
        see("share-file")
        see("share-big")
        see("share-text")
        let stay: XCUIElement = app.switches["share-stay"].firstMatch
        XCTAssertTrue(stay.waitForExistence(timeout: 10), "填了住宿，沒看到「放上住的地方」")
        XCTAssertEqual(stay.value as? String, "0", "住的地方要預設不放")
        pause()
        shot("三種傳法")

        see("share-big").tap()
        // 系統的分享選單，識別碼是 Apple 取的，換版可能會改：等得到就截圖，等不到不算錯。
        // 沒做成功的提示條幾秒就收掉，所以邊等邊看
        let menu: XCUIElement = app.otherElements["ActivityListView"].firstMatch
        let sorry: XCUIElement = anyElements(containing: "大字版沒做成功").firstMatch
        var failed: Bool = false
        waitUntil(timeout: 20) { () -> Bool in
            failed = sorry.exists
            return failed || menu.exists
        }
        XCTAssertFalse(failed, "大字版的 PDF 沒排出來")
        pause(2)
        shot("大字版-分享選單")
    }
}
