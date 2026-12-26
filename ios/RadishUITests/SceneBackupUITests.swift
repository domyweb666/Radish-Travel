import XCTest

/// 場景測試：用備份檔換回來。歸包 1（docs/競品研究-2026-12-22/07-實作分工.md）。
/// 系統的存檔、選檔畫面不測，場景 backup 直接放好一個檔。
/// 2026-12-24 介面重新規劃片 1：備份從「AI 和資料」搬出來，在「我」自己一列（me-row-backup）進備份那一頁
final class SceneBackupUITests: SceneUITestCase {
    /// 「我」最上面現在這趟那一列（me-row-trips）寫的字
    private func seeTrips(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        see("me-row-trips", file: file, line: line)
        let ok: Bool = waitUntil(timeout: 8) { self.byId("me-row-trips").label.contains(text) }
        XCTAssertTrue(ok, "我的旅行不是 \(text)：\(byId("me-row-trips").label)", file: file, line: line)
    }

    /// 只有一趟：那一列不寫一共幾趟（兩趟以上才寫，MeScreen 的 tripsMeta）
    private func seeOneTrip(file: StaticString = #filePath, line: UInt = #line) {
        seeTrips("現在這趟", file: file, line: line)
        let ok: Bool = waitUntil(timeout: 8) { !self.byId("me-row-trips").label.contains("一共") }
        XCTAssertTrue(ok, "只有一趟，不該寫一共幾趟：\(byId("me-row-trips").label)", file: file, line: line)
    }

    func test70用備份檔換回來再換回剛才那份() {
        openScene("backup")
        // 這趟的設定不再放一份（2026-12-26）：備份存的是全部的趟，只在「我」的「備份」
        openTripSettings()
        see("set-share")
        XCTAssertFalse(isThere("set-backup"), "這趟的設定不該再有存一份備份檔")
        goBack()
        openTab("me")
        seeOneTrip()
        // 沒存過備份檔：那一列不寫日期，也不寫「還沒備份」
        let row: String = see("me-row-backup").label
        XCTAssertFalse(row.contains("上次"), "沒存過備份檔，不該寫上次哪天：\(row)")
        XCTAssertFalse(row.contains("還沒"), "沒存過不催：\(row)")
        tapId("me-row-backup")
        see("me-row-backup-save")
        see("me-row-backup-copy")
        see("me-row-import")
        XCTAssertFalse(isThere("me-row-backup-kept"), "還沒換過，不該有換回剛才那份")
        pause()
        shot("備份")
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
        // 換成備份檔那一份：現在這趟是檔裡的那趟，另外還有一趟
        seeTrips("備份檔裡的那趟")
        seeTrips("一共 2 趟")
        pause()
        shot("我-換成備份檔之後")
        tapId("me-row-backup")
        tapId("me-row-backup-kept")
        pause()
        shot("換回剛才那份")
        goBack()
        seeOneTrip()
        XCTAssertFalse(byId("me-row-trips").label.contains("備份檔裡的那趟"), "換回剛才那份，現在這趟還是備份檔裡的")
    }
}
