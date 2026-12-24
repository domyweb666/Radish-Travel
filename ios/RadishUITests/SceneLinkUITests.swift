import XCTest

/// 貼連結加地點（2026-12-23，包 3）。不連網：貼的是 Google 長網址，店名和位置都在網址裡；帶 -uitest-places，Apple 地圖也是假的。
/// 網址用 -uitest-paste 給，等於打開「自己加一站」就貼上（App/UITestScenes+Link.swift）
final class SceneLinkUITests: SceneUITestCase {
    private static let url: String =
        "https://www.google.com/maps/place/Leeum+Museum+of+Art/@37.5378932,126.9968188,16z/data=!8m2!3d37.5378932!4d126.9993937"

    func test90貼Google連結加一站_一站頁看得到連結() {
        openScene("plan", ["-uitest-places", "-uitest-paste", SceneLinkUITests.url])
        see("open-map")
        see("day-tab-2").tap()
        pause(2)
        openMore()
        tapId("more-add", inSheet: true)
        // 讀得到店名和位置，但要點了才算
        see("add-link-spot")
        XCTAssertFalse(byId("add-go").exists, "還沒點之前不該自動加進去")
        XCTAssertTrue(byId("add-link-spot").label.contains("Leeum Museum of Art"), "店名沒有從網址讀出來")
        pause()
        shot("貼連結-是這裡嗎")
        tapId("add-link-spot", inSheet: true)
        see("add-picked")
        shot("貼連結-選時段")
        tapId("add-go", inSheet: true)
        pause(2)
        let predicate: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-m", "Leeum")
        let row: XCUIElement = app.descendants(matching: .any).matching(predicate).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "加進去之後，第 2 天的清單沒看到那一站")
        tapId(row.identifier)
        // 片 7：你貼的連結在一站頁的第二層
        see("stop-title")
        openStopDetail()
        let link: XCUIElement = bring("stop-link")
        XCTAssertTrue(link.label.contains("你貼的連結"), "一站頁沒有寫是你貼的連結：\(link.label)")
        pause()
        shot("一站頁-你貼的連結")
    }
}
