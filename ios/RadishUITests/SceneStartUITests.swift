import XCTest

/// 場景測試：開一趟、剛排好那張卡、回來後那張卡。歸 P5。
/// 2026-12-15 從 SceneUITests.swift 拆出來，測試內容一字沒改。找、捲、點在 SceneShared.swift
final class SceneStartUITests: SceneUITestCase {
    /// 今天往後幾天，YYYY-MM-DD
    private func dayISO(_ offset: Int) -> String {
        let formatter: DateFormatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date().addingTimeInterval(Double(offset) * 86400))
    }

    /* ---------- 剛排好、回來後 ---------- */

    func test05剛排好那張卡() {
        openScene("plan")
        bring("planned-drop")
        pause()
        shot("剛排好那張卡")
    }

    func test06回來後那張卡() {
        openScene("done")
        see("done-visited")
        pause()
        shot("回來後那張卡")
    }

    /* ---------- 開一趟 ---------- */

    func test18開一趟填想怎麼玩() {
        openScene("start")
        let iso: String = dayISO(3)
        if !byId("cal-\(iso)").waitForExistence(timeout: 5) {
            // 三天後是下個月
            tapId("cal-next")
        }
        tapId("cal-\(iso)")
        // 回來那天直接點月曆（QC-0013 #104）：去 5 天
        let end: String = dayISO(7)
        if !byId("cal-\(end)").waitForExistence(timeout: 3) {
            tapId("cal-next")
        }
        tapId("cal-\(end)")
        // 想怎麼玩在月曆上面，點完日期要往回捲才點得到
        fillWish()
        for id in ["arrive-am", "leave-pm", "people-2", "base-C"] {
            tapId(id)
        }
        tapId("start-go")
        // 沒接 AI：行程排好，升起半頁講那句還沒送
        see("reply-wish-held", timeout: 20)
        pause()
        shot("排好了-那句還沒送")
        byId("reply-done").tap()
        see("day-tab-1", timeout: 20)
        pause()
        shot("沒接AI排出來的")
        if byId("planned-drop").exists {
            bring("planned-drop")
            shot("沒接AI排出來的-剛排好那張卡")
        }
    }

    /// 打想怎麼玩那一格，按收鍵盤。中文打不進去就改打英文
    private func fillWish() {
        let field: XCUIElement = bringField("start-wish")
        shot("想怎麼玩-空的")
        field.tap()
        let keyboard: XCUIElement = app.keyboards.firstMatch
        let up: Bool = keyboard.waitForExistence(timeout: 8)
        XCTAssertTrue(up, "點了想怎麼玩，鍵盤沒有出來")
        field.typeText("想慢慢逛，多吃在地小館")
        let typed: String = (fieldById("start-wish").value as? String) ?? ""
        if !typed.contains("慢慢逛") {
            fieldById("start-wish").typeText("slow walks, small local restaurants")
        }
        pause()
        shot("想怎麼玩-打了字")
        XCTAssertFalse(tabBarAboveKeyboard(), "鍵盤出來了，分頁列還露在鍵盤上面")
        see("start-wish-done").tap()
        let gone: Bool = waitUntil(timeout: 8) { !self.app.keyboards.firstMatch.exists }
        XCTAssertTrue(gone, "按了收鍵盤，鍵盤還在")
        seeTabBar()
    }
}
