import XCTest

/// 第一次打開（2026-12-15，P5）：還沒有這趟，打開就在「這趟」的開一趟，第一屏是月曆。有這趟的話照舊打開在今日。
/// 2026-12-24（介面重新規劃片 6）起開一趟拆成三步：第一屏是第一步（去哪、月曆），釘在分頁列上方的是「下一步」，
/// 按了還缺什麼才講「還沒選」。三步走完、返回、切分頁那幾條在 StartStepsUITests，
/// 選親子遊帶動人數那條 2026-12-24 也搬過去，2026-12-26 跟著膠囊版拿掉。
/// 這裡不先切分頁（launch 的 toTrip 傳 false），看的是 app 自己停在哪
final class FirstOpenUITests: SceneUITestCase {
    /// 截圖檔名照舊是 FirstOpen-01-…：SceneUITestCase 會把開頭換成 Scene-<方法名>，這裡蓋回來
    override var shotPrefix: String {
        return "FirstOpen"
    }

    private func settle(_ seconds: TimeInterval = 1) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    /// 開一趟的第一步。2026-12-24 起拆成三步，「開一趟」那個大標沒了：認最上面那排圓點（start-step-1）
    /// 和這一步自己的大標（start-title，「要去哪、哪幾天？」）
    private func seeTitle(file: StaticString = #filePath, line: UInt = #line) {
        seeStartStep(1, timeout: 20, file: file, line: line)
        let title: XCUIElement = requireVisible(
            idQuery("start-title"), "第一步的大標", timeout: 20, file: file, line: line)
        XCTAssertTrue(title.label.contains("哪幾天"), title.label, file: file, line: line)
    }

    /// 釘在下面那一條整條在分頁列上面、沒有疊到
    private func checkBarAboveTabs(file: StaticString = #filePath, line: UInt = #line) {
        let bar: XCUIElement = byId("start-bar")
        XCTAssertTrue(bar.waitForExistence(timeout: 10), "沒看到釘在下面的那一條", file: file, line: line)
        guard let tabs = systemTabBarTop() else {
            XCTFail("沒有分頁列", file: file, line: line)
            return
        }
        // 那一條的底色會鋪進下面的安全區（分頁列後面），外框量到螢幕底，所以量看得到的「還沒選」和按鈕
        let missing: XCUIElement = byId("start-missing")
        if missing.exists {
            XCTAssertLessThanOrEqual(missing.frame.maxY, tabs + 1, "還沒選那一行疊到分頁列了", file: file, line: line)
        }
        barAboveTabs("start-next", file: file, line: line)
    }

    func test01第一次打開就在開一趟() {
        launch(toTrip: false)
        seeTabBar(timeout: 40)
        let trip: XCUIElement = tabButton("trip")
        let onTrip: Bool = waitUntil(timeout: 10) { trip.isSelected }
        XCTAssertTrue(onTrip, "還沒有這趟，打開應該停在「這趟」")
        seeTitle()
        // 第一屏是第一步：去哪那一列、月曆，「下一步」釘在下面。還沒按過下一步，不先講還沒選什麼
        requireVisible(idQuery("city-other"), "去哪那一列")
        requireVisible(idQuery("trip-range"), "月曆上面那一行")
        checkBarAboveTabs()
        XCTAssertTrue(byId("start-next").isEnabled, "下一步一開始就要能按，按了才講缺什麼")
        XCTAssertFalse(isThere("start-go"), "第一步不該有幫我排")
        XCTAssertFalse(isThere("start-back"), "第一步沒有返回")
        XCTAssertFalse(isThere("start-missing"), "還沒按下一步，不該先講還沒選什麼")
        XCTAssertFalse(isThere("open-notes"), "開一趟不放須知膠囊了")
        settle()
        shot("第一次打開")

        // 往下捲：第一步只有去哪和月曆，下一步一直在
        for index in 1...2 {
            scrollDown()
            XCTAssertTrue(byId("start-next").exists, "往下捲第 \(index) 次，下一步不見了")
            checkBarAboveTabs()
            shot("第一次打開-往下捲\(index)")
        }

        // 什麼都沒選就按下一步：不走，下面那一條講還沒選什麼，捲回第一個沒選的（去哪）
        tapStartBar("start-next")
        let missing: XCUIElement = requireVisible(idQuery("start-missing"), "還沒選那一行")
        XCTAssertTrue(missing.label.contains("去哪"), missing.label)
        XCTAssertTrue(missing.label.contains("到的那天"), missing.label)
        XCTAssertTrue(byId("start-step-1").exists, "日期還沒選，不該走到下一步")
        XCTAssertFalse(isThere("start-step-2"), "日期還沒選，不該走到下一步")
        checkBarAboveTabs()
        settle(1.5)
        requireVisible(idQuery("city-other"), "按了下一步之後的去哪那一列")
        shot("什麼都沒選按下一步")

        // 城市選好了：只剩日期，點「還沒選」那一行捲回月曆
        pickSeoul()
        let dates: XCUIElement = requireVisible(idQuery("start-missing"), "還沒選那一行")
        XCTAssertFalse(dates.label.contains("去哪"), dates.label)
        XCTAssertTrue(dates.label.contains("到的那天"), dates.label)
        scrollDown()
        requireVisible(idQuery("start-missing"), "還沒選那一行").tap()
        settle(1.5)
        requireVisible(idQuery("trip-range"), "點了還沒選之後的月曆")
        shot("點了還沒填-捲回月曆")
    }

    func test03有這趟打開在今日() {
        launch(reset: true, ["-uitest-scene", "plan"], toTrip: false)
        seeTabBar(timeout: 40)
        let today: XCUIElement = tabButton("today")
        let onToday: Bool = waitUntil(timeout: 10) { today.isSelected }
        XCTAssertTrue(onToday, "有這趟，打開應該照舊停在「今日」")
        XCTAssertFalse(isThere("start-bar"), "有這趟不該出現開一趟釘在下面的那一條")
        settle()
        shot("有這趟-打開在今日")
    }
}
