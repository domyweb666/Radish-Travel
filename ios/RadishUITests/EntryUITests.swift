import XCTest

/// 2026-12-25 新手走查之後補的兩個有字的入口：
///   這趟每一站右邊的「改」（stop-more-<站代號>，原本是沒有字的「⋯」；Screens/TripScreenParts.swift 的 TripStopRow）
///   我的旅行「其他排好的」每一列的「收起來」（trip-archive-<那一趟在其他排好的代號>；Screens/TripsScreen.swift）
/// 改這一站半頁裡每一列怎麼走在 StopMenuUITests；這趟的設定最下面那一列的收起來在 TripSettingsUITests。
/// 場景 lock：東京，第 2 天下午澀谷逛街（tk-shibuya）。場景 trips：其他排好的有「跟媽媽的首爾」（還在排）和「不去了的那趟」（已經收起來）
final class EntryUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "Entry-" + method
    }

    /// 那一顆「改」：點擊範圍夠大、整顆在畫面裡、沒有壓到左邊那一列
    private func checkMore(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let button: XCUIElement = bring("stop-more-\(id)", file: file, line: line)
        XCTAssertTrue(button.label.hasPrefix("改這一站"), "那一顆要念改這一站：\(button.label)", file: file, line: line)
        let box: CGRect = button.frame
        XCTAssertGreaterThanOrEqual(box.width, 44, "「改」的點擊範圍不夠寬", file: file, line: line)
        XCTAssertGreaterThanOrEqual(box.height, 44, "「改」的點擊範圍不夠高", file: file, line: line)
        XCTAssertLessThanOrEqual(box.maxX, app.frame.maxX, "「改」被擠出畫面", file: file, line: line)
        let row: CGRect = byId("stop-row-\(id)").frame
        XCTAssertLessThanOrEqual(row.maxX, box.minX + 1, "站名那一列壓到「改」", file: file, line: line)
        return button
    }

    /* ---------- 這趟每一站右邊的「改」 ---------- */

    func test01站列右邊的改_開改這一站() {
        openScene("lock")
        showDay(2)
        let button: XCUIElement = checkMore("tk-shibuya")
        pause()
        shot("站列右邊的改")
        button.tap()
        see("stop-menu-when")
        pause(0.6)
        shot("按了改")
        closeSheetAndWait()
        XCTAssertFalse(isThere("stop-title"), "按「改」不該推進一站頁")
    }

    /// 輔助使用的最大字：「改」還按得到，站名那邊至少留半個畫面寬
    func test02最大字_改還在_站名沒有被擠掉() {
        openScene("lock", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        showDay(2)
        let button: XCUIElement = checkMore("tk-shibuya")
        XCTAssertTrue(button.isHittable, "最大字時「改」點不到")
        let row: CGRect = byId("stop-row-tk-shibuya").frame
        XCTAssertGreaterThanOrEqual(row.width, app.frame.width * 0.5, "最大字時站名那邊被「改」擠到不到半個畫面")
        pause()
        shot("最大字-站列右邊的改")
    }

    /* ---------- 我的旅行：其他排好的「收起來」 ---------- */

    /// 一站都沒去過的那一趟：按了留在原地、寫「收起來了」、那一顆不見；提示條按復原，回到還在排
    func test03其他排好的收起來_復原() {
        openScene("trips", ["-uitest-notice-keep"])
        openTrips()
        see("trip-card-current")
        let rule: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@", "trip-archive-")
        let button: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "其他排好的沒有收起來那一顆")
        XCTAssertTrue(button.label.contains("跟媽媽的首爾"), "還在排的只有跟媽媽的首爾：\(button.label)")
        // 代號是當場取的，先記下來
        let id: String = button.identifier.replacingOccurrences(of: "trip-archive-", with: "")
        XCTAssertFalse(byId("trip-card-\(id)").label.contains("收起來了"), "還沒按，不該寫收起來了")
        bring("trip-archive-\(id)")
        pause()
        shot("其他排好的-收起來")

        tapId("trip-archive-\(id)")
        let closed: Bool = waitUntil(timeout: 10) {
            self.isThere("trip-card-\(id)") && self.byId("trip-card-\(id)").label.contains("收起來了")
        }
        XCTAssertTrue(closed, "按了收起來，那一列沒有寫收起來了")
        XCTAssertFalse(isThere("trip-archive-\(id)"), "已經收起來的，不該還有收起來那一顆")
        XCTAssertTrue(isThere("trip-card-current"), "收別趟，現在這趟不該動")
        let undo: XCUIElement = see("notice-undo")
        pause()
        shot("收起來之後")

        undo.tap()
        let back: Bool = waitUntil(timeout: 10) {
            self.isThere("trip-archive-\(id)") && !self.byId("trip-card-\(id)").label.contains("收起來了")
        }
        XCTAssertTrue(back, "按了復原，那一趟沒有回到還在排")
        XCTAssertTrue(isThere("trip-card-current"), "復原之後，現在這趟不該動")
        pause()
        shot("復原")
    }
}
