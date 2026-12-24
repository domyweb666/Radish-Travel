import XCTest

/// 第一次打開（2026-12-15，P5）：還沒有這趟，打開就在「這趟」的開一趟，第一屏是月曆，
/// 「還沒填」和「幫我排」釘在分頁列上方一直看得到。有這趟的話照舊打開在今日。
/// 這裡不先切分頁（launch 的 toTrip 傳 false），看的是 app 自己停在哪
final class FirstOpenUITests: SceneUITestCase {
    /// 截圖檔名照舊是 FirstOpen-01-…：SceneUITestCase 會把開頭換成 Scene-<方法名>，這裡蓋回來
    override var shotPrefix: String {
        return "FirstOpen"
    }

    private func settle(_ seconds: TimeInterval = 1) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    /// 捲到看得到、而且沒有被釘在下面那一條蓋住，再點。
    /// isHittable 不管有沒有被蓋住，直接點會點到蓋在上面的「還沒填」
    private func tapAboveBar(_ id: String, _ what: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let element: XCUIElement = scrollToSee(idQuery(id), what, file: file, line: line)
        var tries: Int = 0
        while let top = tabBarTop(), element.frame.maxY > top - 8, tries < 4 {
            scrollDown()
            tries += 1
        }
        element.tap()
        return element
    }

    /// 表單標題。2026-12-23 起任何城市都能開，「開一趟首爾」改成「開一趟」；字要整個一樣
    private func seeTitle(file: StaticString = #filePath, line: UInt = #line) {
        requireVisible(
            app.staticTexts.matching(named("開一趟")), "標題「開一趟」", timeout: 20, file: file, line: line)
    }

    /// 釘在下面那一條整條在分頁列上面、沒有疊到
    private func checkBarAboveTabs(file: StaticString = #filePath, line: UInt = #line) {
        let bar: XCUIElement = byId("start-bar")
        XCTAssertTrue(bar.waitForExistence(timeout: 10), "沒看到釘在下面的那一條", file: file, line: line)
        guard let tabs = systemTabBarTop() else {
            XCTFail("沒有分頁列", file: file, line: line)
            return
        }
        // 那一條的底色會鋪進下面的安全區（分頁列後面），外框量到螢幕底，所以量看得到的「還沒填」和「幫我排」
        let missing: XCUIElement = byId("start-missing")
        if missing.exists {
            XCTAssertLessThanOrEqual(missing.frame.maxY, tabs + 1, "還沒填那一行疊到分頁列了", file: file, line: line)
        }
        let go: XCUIElement = byId("start-go")
        XCTAssertTrue(go.exists, "沒看到幫我排", file: file, line: line)
        XCTAssertLessThanOrEqual(go.frame.maxY, tabs + 1, "幫我排疊到分頁列了", file: file, line: line)
    }

    func test01第一次打開就在開一趟() {
        launch(toTrip: false)
        seeTabBar(timeout: 40)
        let trip: XCUIElement = tabButton("trip")
        let onTrip: Bool = waitUntil(timeout: 10) { trip.isSelected }
        XCTAssertTrue(onTrip, "還沒有這趟，打開應該停在「這趟」")
        seeTitle()
        // 第一屏就是月曆，幫我排釘在下面（還不能按）、上面寫還沒填什麼
        requireVisible(idQuery("trip-range"), "月曆上面那一行")
        checkBarAboveTabs()
        XCTAssertFalse(byId("start-go").isEnabled, "什麼都還沒填，幫我排不該能按")
        let missing: XCUIElement = requireVisible(idQuery("start-missing"), "還沒填那一行")
        XCTAssertTrue(missing.label.contains("出發日"), missing.label)
        XCTAssertFalse(byId("open-notes").exists, "開一趟不放須知膠囊了")
        settle()
        shot("第一次打開")

        // 往下捲：必填的、跟誰去、四題、想怎麼玩；幫我排一直在
        for index in 1...5 {
            scrollDown()
            XCTAssertTrue(byId("start-go").exists, "往下捲第 \(index) 次，幫我排不見了")
            checkBarAboveTabs()
            shot("第一次打開-往下捲\(index)")
        }
        XCTAssertTrue(byId("start-first").exists, "第一趟要有多問的四題")
        XCTAssertTrue(byId("start-wish").exists, "表單最後要有想怎麼玩")

        // 點「還沒填」：捲回第一個沒填的（月曆）
        requireVisible(idQuery("start-missing"), "還沒填那一行").tap()
        settle(1.5)
        requireVisible(idQuery("trip-range"), "點了還沒填之後的月曆")
        shot("點了還沒填-捲回月曆")
    }

    func test02選了親子遊先幫忙選人數() {
        launch(toTrip: false)
        seeTabBar(timeout: 40)
        seeTitle()
        _ = tapAboveBar("kind-family", "跟誰去的親子遊")
        let people: XCUIElement = scrollToSee(idQuery("people-4"), "幾個人去的三四個人")
        XCTAssertTrue(people.isSelected, "選了親子遊，應該先幫忙選三四個人")
        XCTAssertTrue(byId("people-guess").waitForExistence(timeout: 5), "幫忙選的要寫「先幫你選的」")
        settle()
        shot("親子遊-先幫你選的")
        // 自己點過人數，那行就不見
        _ = tapAboveBar("people-2", "幾個人去的兩個人")
        let gone: Bool = waitUntil(timeout: 5) { !self.byId("people-guess").exists }
        XCTAssertTrue(gone, "自己選了人數，「先幫你選的」還在")
        shot("親子遊-自己改了人數")
    }

    func test03有這趟打開在今日() {
        launch(reset: true, ["-uitest-scene", "plan"], toTrip: false)
        seeTabBar(timeout: 40)
        let today: XCUIElement = tabButton("today")
        let onToday: Bool = waitUntil(timeout: 10) { today.isSelected }
        XCTAssertTrue(onToday, "有這趟，打開應該照舊停在「今日」")
        XCTAssertFalse(byId("start-bar").exists, "有這趟不該出現開一趟釘在下面的那一條")
        settle()
        shot("有這趟-打開在今日")
    }
}
