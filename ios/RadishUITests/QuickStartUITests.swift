import XCTest

/// 今天就出發的短流程（2026-12-30）。app 在 Screens/StartQuick.swift（單頁的四題）、Screens/StartTrip.swift（入口那一列、幫我排）、
/// RadishCore 的 QuickStart.swift（幾點到怎麼換算、預設值）。
///   場景 start   還沒有這趟：開一趟第一步，「我已經有行程，貼上來」下面多一列「今天就出發」
/// 現在幾點用 -uitest-hour 固定：「已經到了」是照現在幾點換算的。
/// 找、捲、點在 SceneShared.swift。
final class QuickStartUITests: SceneUITestCase {
    /// 每條測試的檔名不一樣，流水號相同也不會互蓋
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "Quick-" + method
    }

    /// 叫得到 AI、同意過了，假的 AI 回排好的那一份（東京 4 天）；選東京要搜得到城市
    private let aiTokyo: [String] = ["-uitest-dest", "key", "-uitest-agreed", "-uitest-plan", "ok", "-uitest-places"]

    private func hour(_ n: Int) -> [String] {
        return ["-uitest-hour", "\(n)"]
    }

    /// 等那個識別碼的字裡有 part
    private func labelHas(
        _ id: String, _ part: String, _ why: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        see(id, file: file, line: line)
        let ok: Bool = waitUntil(timeout: 10) {
            let hit: XCUIElement = self.byId(id)
            return hit.exists && hit.label.contains(part)
        }
        XCTAssertTrue(ok, "\(why)：\(byId(id).label)", file: file, line: line)
    }

    /// 等那一顆膠囊變成選著的
    private func chosen(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        see(id, file: file, line: line)
        let ok: Bool = waitUntil(timeout: 8) { self.byId(id).isSelected }
        XCTAssertTrue(ok, "\(id) 沒有選上", file: file, line: line)
    }

    /// 第一步按「今天就出發」，等單頁出來：大標換了、沒有圓點和月曆、左上角有返回
    private func openQuick(file: StaticString = #filePath, line: UInt = #line) {
        seeStartStep(1, file: file, line: line)
        tapId("start-quick", file: file, line: line)
        see("quick-arrive-here", file: file, line: line)
        labelHas("start-title", "今天就出發", "按了今天就出發，大標沒有換", file: file, line: line)
        XCTAssertFalse(isThere("start-step-1"), "單頁不該有第幾步的圓點", file: file, line: line)
        XCTAssertFalse(isThere("trip-range"), "到的那天固定是今天，不該有月曆", file: file, line: line)
        see("start-back", file: file, line: line)
        see("start-go", file: file, line: line)
        pause(0.6)
    }

    /* ---------- 1. 填四件事，幫我排 ---------- */

    /// 早上 10 點、叫得到 AI：第一步看得到那一列；單頁沒填按幫我排會講缺什麼；填好按了開出一趟 4 天的
    func test01今天就出發_填四件事_幫我排開出一趟() {
        openScene("start", aiTokyo + hour(10))
        seeStartStep(1)
        see("start-paste")
        XCTAssertTrue(see("start-quick").label.contains("今天就出發"), see("start-quick").label)
        pause()
        shot("第一步-今天就出發那一列")
        openQuick()
        labelHas("start-note", "這趟的設定", "單頁要講其他的之後去哪裡改")
        barAboveTabs("start-go")
        shot("單頁-還沒填")
        // 什麼都沒選就按：不開，講缺哪幾樣
        tapStartBar("start-go")
        labelHas("start-missing", "去哪", "沒選城市就按幫我排，沒有講缺什麼")
        XCTAssertTrue(byId("start-missing").label.contains("去幾天"), byId("start-missing").label)
        XCTAssertFalse(isThere("day-tab-1"), "還沒填齊，不該開出一趟")
        pickCityIfNone(.tokyo)
        // 東京沒有分區：住的地方可以不填，也不問中途換不換地方住
        tapId("quick-arrive-here")
        chosen("quick-arrive-here")
        labelHas("quick-today-note", "今天從上午開始排", "早上 10 點已經到了，今天要從上午排")
        tapId("quick-days-4")
        chosen("quick-days-4")
        labelHas("quick-range", "共 4 天", "選了 4 天，下面沒有寫哪天到哪天回來")
        let filled: Bool = waitUntil(timeout: 8) { !self.isThere("start-missing") }
        XCTAssertTrue(filled, "都選好了，還沒選那一行還在")
        pause()
        shot("單頁-填好-下半")
        drag(0.3, 0.8)
        pause()
        shot("單頁-填好-上半")
        tapStartBar("start-go")
        // 到的那天是今天：AI 排好那一下切到「今日」（2026-12-30），回「這趟」才看得到天數那一排
        let landed: Bool = waitUntil(timeout: 60) { !self.isThere("whole-cover") && self.tabButton("today").isSelected }
        XCTAssertTrue(landed, "今天出發，排好了沒有切到今日")
        pause(2)
        shot("排好-切到今日")
        openTab("trip")
        see("day-tab-4", timeout: 40)
        XCTAssertFalse(isThere("day-tab-5"), "選的是 4 天")
        XCTAssertFalse(isThere("start-go"), "開出一趟了，不該還在開一趟那一頁")
        pause(2)
        shot("開出一趟")
    }

    /* ---------- 2. 晚上已經到了：今天不排站 ---------- */

    /// 晚上 10 點、深色：選已經到了，下面照實寫今天不排站；改選別顆那一行跟著換
    func test02晚上已經到了_寫今天不排站() {
        openScene("start", hour(22) + ["-uitest-dark"])
        openQuick()
        tapId("quick-arrive-here")
        chosen("quick-arrive-here")
        labelHas("quick-today-note", "今天不排站", "晚上 10 點已經到了，要寫今天不排站")
        tapId("quick-days-2")
        chosen("quick-days-2")
        pause()
        shot("晚上已經到了-今天不排站-深色")
        // 更多：用加減的，從 6 天起
        tapId("quick-days-more")
        see("quick-days-count")
        labelHas("quick-range", "共 6 天", "按了更多，要從 6 天起")
        pause()
        shot("去幾天-更多-深色")
    }

    /* ---------- 3. 返回三步，填的還在 ---------- */

    /// 下午 3 點：三步那邊先選首爾和日期，進單頁改成 2 天、選下午到；返回三步城市和日期都在，再進單頁選的那顆也在
    func test03返回三步_填的還在() {
        openScene("start", hour(15))
        seeStartStep(1)
        pickCityIfNone(.seoul)
        tapDay(dayISO(3))
        tapDay(dayISO(5))
        labelHas("trip-range", "共 3 天", "月曆選了三天")
        openQuick()
        XCTAssertTrue(see("city-other").label.contains("首爾"), "三步選的城市沒有帶進單頁")
        chosen("quick-days-3")
        tapId("quick-days-2")
        chosen("quick-days-2")
        tapId("quick-arrive-pm")
        chosen("quick-arrive-pm")
        labelHas("quick-today-note", "今天只排晚上", "下午到，今天只排晚上")
        // 首爾有分區：住哪一帶照舊可以選
        see("base-C")
        pause()
        shot("單頁-首爾-下午到")
        tapId("start-back")
        seeStartStep(1)
        XCTAssertFalse(isThere("quick-arrive-here"), "返回之後不該還在單頁")
        XCTAssertTrue(see("city-other").label.contains("首爾"), "返回三步，城市不見了")
        labelHas("trip-range", "共 2 天", "單頁改成 2 天，返回三步月曆要跟著")
        see("start-next")
        pause()
        shot("返回三步-填的還在")
        openQuick()
        chosen("quick-arrive-pm")
        chosen("quick-days-2")
    }
}
