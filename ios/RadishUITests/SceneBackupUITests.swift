import XCTest

/// 場景測試：用備份檔換回來。歸包 1（docs/競品研究-2026-12-22/07-實作分工.md）。
/// 系統的存檔、選檔畫面不測，場景 backup 直接放好一個檔。
final class SceneBackupUITests: SceneUITestCase {
    /// 我的旅行那一列寫的趟數
    private func seeTrips(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        see("me-row-trips", file: file, line: line)
        let ok: Bool = waitUntil(timeout: 8) { byId("me-row-trips").label.contains(text) }
        XCTAssertTrue(ok, "我的旅行不是 \(text)：\(byId("me-row-trips").label)", file: file, line: line)
    }

    func test70用備份檔換回來再換回剛才那份() {
        openScene("backup")
        openTab("me")
        seeTrips("1 趟")
        tapId("me-row-data")
        see("me-row-backup-save")
        XCTAssertFalse(byId("me-row-backup-kept").exists, "還沒換過，不該有換回剛才那份")
        pause()
        shot("AI和資料-備份")
        tapId("me-row-backup-open")
        see("backup-confirm-go")
        seeText("有 2 趟、1 張照片")
        pause()
        shot("換成這一份的確認")
        tapId("backup-confirm-go", inSheet: true)
        see("me-row-backup-kept")
        pause()
        shot("換好了")
        goBack()
        seeTrips("2 趟")
        tapId("me-row-data")
        tapId("me-row-backup-kept")
        pause()
        shot("換回剛才那份")
        goBack()
        seeTrips("1 趟")
    }
}
