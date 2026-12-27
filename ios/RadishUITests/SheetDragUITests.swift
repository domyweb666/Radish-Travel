import XCTest

/// 半頁往上拉的時候，手指底下的按鈕不能被按到（2026-12-27 截圖看到各發生一次）。
/// 偶爾才會中，所以同一個動作重複做，最後一起報中了幾次
final class SheetDragUITests: SceneUITestCase {
    private let times: Int = 8

    /// 附近還有什麼：手指從「排進…」那幾顆附近往上拉，不能排進去
    func test01附近半頁往上拉_不會排進去() {
        openScene("seoul-trip")
        openTab("today")
        var hits: [Int] = []
        for n in 1...times {
            tapId("next-nearby")
            see("nearby-origin")
            pause()
            drag(0.75, 0.3)
            pause()
            if isThere("nearby-origin") {
                closeSheetAndWait()
            } else {
                hits.append(n)
                shot("附近-第\(n)次被按到")
                see("notice-undo").tap()
                pause()
            }
        }
        XCTAssertTrue(hits.isEmpty, "\(times) 次裡第 \(hits) 次，往上拉就排進去了")
    }

    /// 移到別天：手指從格子上往上拉，不能選到那一格
    func test02移站半頁往上拉_不會選到格子() {
        openScene("trip")
        openTab("today")
        tapId("next-detail")
        var hits: [Int] = []
        for n in 1...times {
            tapId("stop-move")
            see("move-summary")
            pause()
            XCTAssertFalse(byId("move-go").isEnabled, "還沒選，移過去不該能按")
            drag(0.68, 0.4)
            pause()
            if byId("move-go").isEnabled {
                hits.append(n)
                shot("移站-第\(n)次被選到")
            }
            closeSheetAndWait()
        }
        XCTAssertTrue(hits.isEmpty, "\(times) 次裡第 \(hits) 次，往上拉就選到格子了")
    }
}
