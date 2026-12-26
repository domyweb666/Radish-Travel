import XCTest

/// 整趟一覽、一天一頁瘦身（介面重新規劃片 5，2026-12-24）。
/// app 在 Screens/TripScreen.swift、TripScreenParts.swift（TripDayTabs、TripAllDays）、Components/TripCards.swift（剛排好那張卡）。
/// 點天數換天、旅途中打開就是今天、排太滿和休館的那幾天在 SceneTripUITests；開一趟三步的欄位在 StartStepsUITests。
/// 進法（showAllDays、showDay、openDayMap、undoFromTitle）在 SceneShared.swift；場景 seoul-day-adjust 在 App/UITestScenes+Trip.swift
final class TripAllDaysUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "TripAllDays-" + method
    }

    private let bigDark: [String] = [
        "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
    ]

    /* ---------- 小工具 ---------- */

    /// 一天一列都在、由上到下；某一天才有的東西（標題、地圖、加一站）不在
    private func seeAllRows(_ days: Int, file: StaticString = #filePath, line: UInt = #line) {
        var last: CGFloat = -1
        for d in 1...days {
            let row: XCUIElement = see("all-day-\(d)", file: file, line: line)
            XCTAssertTrue(row.label.contains("第 \(d) 天"), row.label, file: file, line: line)
            if !placed(row.frame) { continue }
            XCTAssertGreaterThan(row.frame.minY, last, "第 \(d) 天排的位置不對", file: file, line: line)
            last = row.frame.minY
        }
        XCTAssertFalse(isThere("all-day-\(days + 1)"), "多了一天", file: file, line: line)
        for id in ["day-head-1", "day-map-1", "day-add-1", "day-adjust-1"] {
            XCTAssertFalse(isThere(id), "整趟這一頁不該有 \(id)", file: file, line: line)
        }
    }

    /// 「N 站要先訂」前面的數字，沒有這幾個字是 0
    private func bookCount(_ text: String) -> Int {
        guard let hit = text.range(of: "[0-9]+ 站要先訂", options: .regularExpression) else { return 0 }
        let head: String = String(text[hit]).components(separatedBy: " ").first ?? ""
        return Int(head) ?? 0
    }

    /// 天數那一排現在的上緣（量「整趟」那一格）
    private func tabsTop() -> CGFloat {
        return byId("day-tab-all").frame.minY
    }

    /// 換整趟、換天之後，天數那一排還在原本的位置
    private func tabsStay(_ before: CGFloat, _ why: String, file: StaticString = #filePath, line: UInt = #line) {
        pause()
        XCTAssertEqual(tabsTop(), before, accuracy: 1, "\(why)，天數那一排動了", file: file, line: line)
    }

    /// 跟大標題在同一排
    private func besideTitle(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let title: CGRect = byId("screen-title").frame
        let button: CGRect = see(id, file: file, line: line).frame
        XCTAssertLessThan(abs(title.midY - button.midY), button.height, "\(id) 要跟標題同一排", file: file, line: line)
        XCTAssertGreaterThan(button.minX, title.minX, "\(id) 要在標題右邊", file: file, line: line)
    }

    /* ---------- 整趟 ---------- */

    /// 當場排出來的停在整趟，第一眼是「排好了，5 天 N 站」
    func test01剛排好停在整趟() {
        openScene("start")
        fillStart(from: 10, to: 14)
        startGo()
        let title: String = see("planned-title", timeout: 20).label
        XCTAssertTrue(title.hasPrefix("排好了，5 天 ") && title.hasSuffix(" 站"), title)
        see("planned-by")
        XCTAssertTrue(byId("day-tab-all").isSelected, "剛排好要停在整趟")
        seeAllRows(5)
        let dates: String = see("trip-dates").label
        XCTAssertTrue(dates.contains("到") && dates.contains("住明洞一帶"), "標題下面要寫哪幾天、住哪一帶：\(dates)")
        pause()
        shot("剛排好")
        // 點某一列進那一天，剛排好那張卡只在整趟
        tapId("all-day-3")
        see("day-head-3")
        XCTAssertTrue(waitUntil(timeout: 5) { self.byId("day-tab-3").isSelected }, "點了第 3 天那一列，天數沒有標到第 3 天")
        XCTAssertFalse(isThere("all-day-1"), "看一天的時候，不該還有整趟的列")
        XCTAssertFalse(isThere("planned-card"), "看一天的時候，不放剛排好那張卡")
        pause()
        shot("點了第3天")
    }

    /// 要先訂的：卡上一行、一天一列各有小膠囊，兩邊的數字要對得起來；去看是準備的行李箱那一頁
    func test02要先訂的站_去看() {
        openScene("seoul-book")
        showAllDays()
        let card: Int = bookCount(see("planned-book-line").label)
        XCTAssertGreaterThan(card, 0, byId("planned-book-line").label)
        var rows: Int = 0
        for d in 1...5 { rows += bookCount(see("all-day-\(d)").label) }
        XCTAssertEqual(rows, card, "每一天加起來，跟卡上寫的幾站要先訂對不起來")
        XCTAssertGreaterThan(bookCount(byId("all-day-2").label), 0, "第 2 天有昌德宮，要寫要先訂：\(byId("all-day-2").label)")
        pause()
        shot("要先訂")
        tapId("planned-go-prep")
        let rule: NSPredicate = NSPredicate(format: "identifier == %@ AND label == %@", "screen-title", "行李箱")
        let page: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(page.waitForExistence(timeout: 10), "按了去看，沒有到行李箱")
        XCTAssertTrue(tabButton("guide").isSelected, "行李箱要在準備分頁")
        pause()
        shot("去看-行李箱")
    }

    /// 動過之後剛排好那張卡就收掉，復原回到剛排好的樣子又出現；標題那一排有得復原才多一顆
    func test03動過就收掉那張卡_標題旁的復原() {
        openScene("seoul-day-adjust")
        XCTAssertFalse(isThere("trip-undo"), "還沒動過，不該有復原")
        besideTitle("open-settings")
        // 卡要先出現過一次，app 才記得住這一版的樣子
        showAllDays()
        see("planned-card")
        pause()
        openDaySheet(2)
        tapId("day-swap-half", inSheet: true)
        see("trip-undo")
        toTop()
        pause()
        besideTitle("trip-undo")
        besideTitle("open-settings")
        XCTAssertLessThan(
            byId("trip-undo").frame.midX, byId("open-settings").frame.midX, "復原要在這趟的設定左邊")
        shot("標題旁的復原")
        showAllDays()
        XCTAssertFalse(isThere("planned-card"), "動過了，剛排好那張卡要收掉")
        seeAllRows(5)
        shot("整趟-平常")
        undoFromTitle()
        see("planned-card")
        XCTAssertTrue(waitUntil(timeout: 6) { !self.isThere("trip-undo") }, "退完了，復原還在")
    }

    func test04旅途中的整趟_今天那一列() {
        openScene("trip")
        // 旅途中打開會自己把天數捲到頂，等它捲完
        pause(2)
        XCTAssertTrue(byId("day-tab-2").label.contains("今天"), "天數切換要標出今天：\(byId("day-tab-2").label)")
        XCTAssertFalse(byId("day-tab-3").label.contains("今天"), byId("day-tab-3").label)
        let top: CGFloat = tabsTop()
        showAllDays()
        tabsStay(top, "旅途中從今天換到整趟")
        seeAllRows(8)
        XCTAssertTrue(byId("all-day-2").label.contains("今天"), "今天那一列要寫今天：\(byId("all-day-2").label)")
        let note: String = see("trip-unchecked").label
        XCTAssertTrue(note.contains("站是 AI 加的") && note.contains("營業時間還沒核對"), "整趟要講有幾站是 AI 加的：\(note)")
        shot("旅途中")
        tapId("all-day-3")
        see("day-head-3")
        pause(2)
        tabsStay(top, "從整趟點第 3 天")
        shot("旅途中-點第3天")
        showDay(8)
        XCTAssertTrue(byId("day-tab-8").isSelected, "點了第 8 天，天數沒有標到")
        shot("旅途中-第8天")

        // 剛排好那張卡東京本來就沒有，用首爾看出發之後收掉了沒
        openScene("seoul-trip")
        pause(2)
        let seoulTop: CGFloat = tabsTop()
        showAllDays()
        seeAllRows(8)
        XCTAssertFalse(isThere("planned-card"), "出發之後不該有剛排好那張卡")
        shot("旅途中-首爾")
        // 東京那趟的整趟一頁放得下，捲不動，這一段用首爾量。
        // 天數那一排被狀態列蓋到一半時點某一天：要捲回看得到的地方，不能停在蓋住的位置
        drag(0.56, 0.5)
        pause()
        XCTAssertLessThan(tabsTop(), seoulTop - 16, "整趟沒有往下捲，後面量不到")
        tapId("all-day-3")
        see("day-head-3")
        pause(2)
        tabsStay(seoulTop, "天數被蓋住一半，從整趟點第 3 天")
        shot("旅途中-捲下去點第3天")
    }

    /* ---------- 一天一頁 ---------- */

    /// 5 天的天數一排放得下；每天第一站在螢幕上半；地圖開那一天的路線
    func test05一天一頁_第一站在上半_地圖() {
        openScene("plan")
        for d in 1...5 {
            let box: CGRect = see("day-tab-\(d)").frame
            XCTAssertTrue(box.minX >= 0 && box.maxX <= app.frame.maxX, "5 天要一排放得下，第 \(d) 天在外面")
        }
        for d in [2, 3] {
            showDay(d)
            let rule: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-")
            let first: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
            XCTAssertTrue(first.waitForExistence(timeout: 8), "第 \(d) 天沒有站")
            XCTAssertLessThan(first.frame.minY, app.frame.height / 2, "第 \(d) 天的第一站要在螢幕上半")
            shot("第\(d)天")
        }
        // 這個場景沒填住的地方：清單和地圖都要講來回沒算，不講成距離不明
        let missing: String = "還沒填住的地方，來回沒算"
        let list: String = see("day-total-3").label
        XCTAssertTrue(list.contains(missing), "清單沒講來回沒算：\(list)")
        openDayMap(3)
        let total: String = byId("route-total").label
        XCTAssertTrue(total.contains(missing) && !total.contains("距離不明"), "地圖講的跟清單不一樣：\(total)")
        // 分隔線在合計上面 12，「看整條路線」離分隔線也要有 12（各留 1 點誤差）
        let gap: CGFloat = byId("route-total").frame.minY - byId("map-fit").frame.maxY
        XCTAssertGreaterThanOrEqual(gap, 22, "看整條路線貼到分隔線了")
        shot("第3天的地圖")
        closeSheetAndWait()
        see("day-head-3")
    }

    func test06回來後看得到地圖() {
        openScene("done")
        let dates: String = see("trip-dates").label
        XCTAssertTrue(dates.contains("已經回來"), dates)
        openDayMap(1)
        closeSheetAndWait()
        showAllDays()
        seeAllRows(5)
        shot("回來後")

        // 剛排好那張卡、要先訂，東京本來就沒有，用首爾看回來後收掉了沒
        openScene("seoul-done")
        showAllDays()
        seeAllRows(5)
        XCTAssertFalse(isThere("planned-card"), "回來後不該有剛排好那張卡")
        // 來不及訂了，不再提
        for d in 1...5 {
            XCTAssertEqual(bookCount(byId("all-day-\(d)").label), 0, byId("all-day-\(d)").label)
        }
        shot("回來後-首爾")
    }

    /// 東京第 2 天有站，第 1、3 天空著：空的那天沒有路線可看，整趟照實寫沒有排站
    func test07東京空白的天() {
        openScene("tokyo", ["-uitest-places"])
        see("day-head-1")
        XCTAssertFalse(isThere("day-map-1"), "空白那天沒有路線，不該有地圖")
        XCTAssertFalse(byId("trip-dates").label.contains("住"), "東京沒有哪一帶：\(byId("trip-dates").label)")
        showDay(2)
        see("day-map-2")
        showAllDays()
        seeAllRows(3)
        XCTAssertTrue(byId("all-day-1").label.contains("這天沒有排站"), byId("all-day-1").label)
        XCTAssertTrue(byId("all-day-2").label.contains("淺草寺"), byId("all-day-2").label)
        XCTAssertFalse(isThere("planned-card"), "東京從空白開始，不該有剛排好那張卡")
        shot("東京")
    }

    /// 「N 站要先訂」在天數下面；整趟和單天來回換，天數那一排完全不動。在頁頂、捲到頂兩種都量
    func test09要先訂那一條在天數下面_換天天數不動() {
        openScene("seoul-book-trip")
        let note: XCUIElement = see("trip-unbooked")
        XCTAssertTrue(note.label.contains("站要先訂"), note.label)
        XCTAssertGreaterThanOrEqual(note.frame.minY, byId("day-tab-all").frame.maxY, "要先訂那一條要在天數下面")
        XCTAssertLessThan(note.frame.minY, see("day-head-1").frame.minY, "要先訂那一條要在第 1 天的上面")
        shot("要先訂那一條-單天")
        var top: CGFloat = tabsTop()
        showAllDays()
        tabsStay(top, "在頁頂，單天換到整趟")
        XCTAssertGreaterThanOrEqual(see("trip-unbooked").frame.minY, byId("day-tab-all").frame.maxY, "整趟也要在天數下面")
        XCTAssertLessThan(byId("trip-unbooked").frame.minY, byId("all-day-1").frame.minY, "要先訂那一條要在第一列的上面")
        shot("要先訂那一條-整趟")
        showDay(2)
        tabsStay(top, "在頁頂，整趟換到第 2 天")

        // 按清單最後的下一天會捲到頂。整趟比較短，換過去也不能掉下來
        tapId("day-next-2")
        see("day-head-3")
        pause(2)
        top = tabsTop()
        showAllDays()
        tabsStay(top, "捲到頂，單天換到整趟")
        shot("捲到頂-整趟")
        showDay(1)
        tabsStay(top, "捲到頂，整趟換到第 1 天")
    }

    /* ---------- 大字 ---------- */

    func test08深色大字() {
        openScene("seoul-book", bigDark)
        showAllDays()
        bring("planned-card")
        pause()
        shot("深色大字-剛排好那張卡")
        bring("all-day-2")
        pause()
        shot("深色大字-整趟")
        bring("all-day-5")
        pause()
        shot("深色大字-整趟-最下面")
        showDay(2)
        let head: CGRect = see("day-head-2").frame
        for id in ["day-map-2", "day-adjust-2"] {
            XCTAssertGreaterThan(see(id).frame.minY, head.midY, "大字放不下一排，\(id) 要換到標題下面")
        }
        shot("深色大字-第2天")
    }
}
