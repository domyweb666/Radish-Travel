import XCTest

/// 第一次打開（2026-12-15，P5）：還沒有這趟，打開就在「這趟」的開一趟，第一屏是月曆。有這趟的話照舊打開在今日。
/// 2026-12-24（介面重新規劃片 6）起開一趟拆成三步：第一屏是第一步（去哪、月曆），釘在分頁列上方的是「下一步」，
/// 按了還缺什麼才講「還沒選」。三步走完、返回、切分頁那幾條在 StartStepsUITests。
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

    /// 開一趟的第一步。2026-12-24 起拆成三步，「開一趟」那個大標沒了：認最上面那排圓點（start-step-1）
    /// 和這一步自己的大標（start-title，「要去哪、哪幾天？」）
    private func seeTitle(file: StaticString = #filePath, line: UInt = #line) {
        seeStartStep(1, timeout: 20, file: file, line: line)
        let title: XCUIElement = requireVisible(
            idQuery("start-title"), "第一步的大標", timeout: 20, file: file, line: line)
        XCTAssertTrue(title.label.contains("哪幾天"), title.label, file: file, line: line)
    }

    /// 釘在下面那一條整條在分頁列上面、沒有疊到。button 是那一條現在放的按鈕：前幾步是 start-next，最後一步是 start-go
    private func checkBarAboveTabs(
        _ button: String = "start-next", file: StaticString = #filePath, line: UInt = #line
    ) {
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
        let main: XCUIElement = byId(button)
        XCTAssertTrue(main.exists, "釘在下面那一條沒看到 \(button)", file: file, line: line)
        XCTAssertLessThanOrEqual(main.frame.maxY, tabs + 1, "\(button) 疊到分頁列了", file: file, line: line)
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
        XCTAssertFalse(byId("start-go").exists, "第一步不該有幫我排")
        XCTAssertFalse(byId("start-back").exists, "第一步沒有返回")
        XCTAssertFalse(byId("start-missing").exists, "還沒按下一步，不該先講還沒選什麼")
        XCTAssertFalse(byId("open-notes").exists, "開一趟不放須知膠囊了")
        settle()
        shot("第一次打開")

        // 往下捲：第一步只有去哪和月曆，下一步一直在
        for index in 1...2 {
            scrollDown()
            XCTAssertTrue(byId("start-next").exists, "往下捲第 \(index) 次，下一步不見了")
            checkBarAboveTabs()
            shot("第一次打開-往下捲\(index)")
        }

        // 沒選日期就按下一步：不走，下面那一條講還沒選什麼，捲回月曆
        tapStartBar("start-next")
        let missing: XCUIElement = requireVisible(idQuery("start-missing"), "還沒選那一行")
        XCTAssertTrue(missing.label.contains("出發日"), missing.label)
        XCTAssertTrue(byId("start-step-1").exists, "日期還沒選，不該走到下一步")
        XCTAssertFalse(byId("start-step-2").exists, "日期還沒選，不該走到下一步")
        checkBarAboveTabs()
        settle(1.5)
        requireVisible(idQuery("trip-range"), "按了下一步之後的月曆")
        shot("沒選日期按下一步")

        // 點「還沒選」那一行：捲回第一個沒選的（月曆）
        scrollDown()
        requireVisible(idQuery("start-missing"), "還沒選那一行").tap()
        settle(1.5)
        requireVisible(idQuery("trip-range"), "點了還沒選之後的月曆")
        shot("點了還沒填-捲回月曆")
    }

    /// 跟誰去在第三步、幾個人在第二步（2026-12-24 拆三步），不在同一屏：
    /// 第三步選了親子遊，那一題下面講一聲；回第二步看人數跟著換了
    func test02選了親子遊先幫忙選人數() {
        launch(toTrip: false)
        seeTabBar(timeout: 40)
        seeTitle()
        tapDay(dayISO(3))
        tapDay(dayISO(7))
        startNext(to: 2)
        // 第二步先幫忙選兩個人，下面寫「先幫你選的」
        let two: XCUIElement = scrollToSee(idQuery("people-2"), "幾個人去的兩個人")
        XCTAssertTrue(two.isSelected, "第二步應該先幫忙選兩個人")
        XCTAssertTrue(byId("people-guess").waitForExistence(timeout: 5), "幫忙選的要寫「先幫你選的」")
        startNext(to: 3)
        _ = tapAboveBar("kind-family", "跟誰去的親子遊")
        let said: XCUIElement = see("kind-people")
        XCTAssertTrue(said.label.contains("三四個人"), said.label)
        settle()
        shot("親子遊-先幫你選的")
        // 回上一步：人數換成三四個人，還是寫先幫你選的
        startBack(to: 2)
        let people: XCUIElement = scrollToSee(idQuery("people-4"), "幾個人去的三四個人")
        XCTAssertTrue(people.isSelected, "選了親子遊，應該先幫忙選三四個人")
        XCTAssertTrue(byId("people-guess").waitForExistence(timeout: 5), "幫忙選的要寫「先幫你選的」")
        // 自己點過人數，那行就不見
        _ = tapAboveBar("people-2", "幾個人去的兩個人")
        let gone: Bool = waitUntil(timeout: 5) { !self.byId("people-guess").exists }
        XCTAssertTrue(gone, "自己選了人數，「先幫你選的」還在")
        shot("親子遊-自己改了人數")
        // 人數是自己選的了，第三步那句也收掉；親子遊還選著
        startNext(to: 3)
        XCTAssertTrue(see("kind-family").isSelected, "回上一步再前進，親子遊沒有留著")
        XCTAssertFalse(byId("kind-people").exists, "人數自己選過了，第三步不該還說先幫你選")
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
