import XCTest

/// 客群模擬修卡點加的新畫面（2026-12-29，規格在 .claude/tmp/persona/），走一遍並截圖。規則本身在 RadishCoreTests 的 Persona*Tests。
///   test01 開一趟：第幾步、中途換住的地方、五個人以上、怎麼移動三選一、哪幾段沒空，排好之後這趟的設定要記得
///   test02 開一趟：我已經有行程，貼上來
///   test03 回住的地方（這趟、今日、沒填住處）、排順序的上下箭頭
///   test04 平常的我：從哪裡出發
///   test05 深色大字：給店員看的坐輪椅、懷孕兩張，給司機看多的那一句。場景 trip-body（App/UITestScenes+Tokyo.swift）
///   test06 最後一天幾點的飛機：這趟的設定填、改日期會提醒對一下、最後一天的今日和回程講幾點前出發、不填了
///   test07 旅途中凌晨一點的今日：還是前一天晚上
/// 別的檔已經走過的不在這裡重複：三步的基本欄位 → StartStepsUITests；排順序用拖的 → DaySheetUITests；貼進現有的一趟 → ScenePasteUITests。
/// 找、捲、點在 SceneShared.swift
final class ScenePersonaUITests: SceneUITestCase {
    /// 每條測試的檔名不一樣，流水號相同也不會互蓋
    override var shotPrefix: String {
        return super.shotPrefix.replacingOccurrences(of: "Scene-", with: "ScenePersona-")
    }

    private let bigDark: [String] = [
        "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
    ]

    /* ---------- 小工具 ---------- */

    /// 等那個識別碼念出來的字有這一段
    private func waitLabel(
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
    private func waitChosen(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let ok: Bool = waitUntil(timeout: 8) { self.byId(id).isSelected }
        XCTAssertTrue(ok, "點了 \(id)，沒有選著", file: file, line: line)
    }

    /// 等含這段字的東西出現，在畫面外的也算
    private func waitText(_ part: String, _ why: String, file: StaticString = #filePath, line: UInt = #line) {
        let ok: Bool = waitUntil(timeout: 10) { self.anyElements(containing: part).count > 0 }
        XCTAssertTrue(ok, "\(why)，沒看到「\(part)」", file: file, line: line)
    }

    private func tapAt(_ x: CGFloat, _ y: CGFloat) {
        let origin: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
        origin.withOffset(CGVector(dx: x, dy: y)).tap()
    }

    /// 點排順序那一站右邊的箭頭。整列對輔助使用是一個元素（往前往後是它的動作，XCUITest 叫不到），只能點位置。
    /// 右邊由外往內：半頁的邊 20、系統的把手約 40、列的內距 16、往後 44、空 4、往前 44。
    /// 那一列讀到的框可能是字那一塊或整格，取靠左的那個右緣再往內 28，兩種都落在「往後」裡面
    private func tapArrow(_ id: String, later: Bool, file: StaticString = #filePath, line: UInt = #line) {
        let box: CGRect = see(id, file: file, line: line).frame
        XCTAssertTrue(placed(box), "\(id) 的位置讀不到", file: file, line: line)
        let right: CGFloat = min(box.maxX, app.frame.maxX - 76)
        tapAt(right - 28 - (later ? 0 : 48), box.midY)
        pause()
    }

    /// 上面那個排到下面那個的前面了
    private func waitAbove(
        _ upper: String, _ lower: String, _ why: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        let ok: Bool = waitUntil(timeout: 10) {
            let a: CGRect = self.byId(upper).frame
            let b: CGRect = self.byId(lower).frame
            return self.placed(a) && self.placed(b) && a.minY < b.minY
        }
        XCTAssertTrue(ok, why, file: file, line: line)
    }

    /* ---------- 1. 開一趟 ---------- */

    func test01開一趟的新欄位() {
        openScene("start", ["-uitest-places"])
        XCTAssertTrue(seeStartStep(1).label.contains("第 1 步，共 3 步"), byId("start-step-1").label)
        see("start-paste")
        pause()
        shot("第一步-第幾步和貼上來")
        pickCityIfNone()
        tapDay(dayISO(3))
        tapDay(dayISO(7))

        startNext(to: 2)
        // 中途換住的地方：只記名字，加好一間
        tapId("more-stay-add")
        see("stay-name")
        fieldById("stay-name").tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "點了住宿名稱，鍵盤沒有出來")
        fieldById("stay-name").typeText("Test Inn\n")
        waitTyped("stay-name", "Test Inn")
        tapId("stay-name-only", inSheet: true)
        waitLabel("more-stay-0", "Test Inn", "加了一間，表單上沒有它")
        see("more-stay-day-0")
        bring("more-stay-remove-0")
        pause()
        shot("第二步-中途換住的地方")

        // 五個人以上：按更多，再按加
        tapId("people-more")
        waitChosen("people-more")
        waitText("5 個人", "按了更多")
        let stepper: CGRect = bring("people-count").frame
        XCTAssertTrue(placed(stepper), "加減人數那一列的位置讀不到")
        // 加號在整列最右邊：頁面的邊 20，再往內半顆
        tapAt(app.frame.maxX - 44, stepper.midY)
        waitText("6 個人", "按了加，人數沒有變")
        pause()
        shot("第二步-人數更多")

        startNext(to: 3)
        bring("trip-hired")
        XCTAssertTrue(byId("trip-transit").isSelected, "沒點過要當大眾運輸")
        pause()
        shot("第三步-怎麼移動")
        tapId("trip-drive")
        waitChosen("trip-drive")
        tapId("trip-hired")
        waitChosen("trip-hired")
        XCTAssertFalse(byId("trip-drive").isSelected, "三選一，選了包車，自己開車不該還選著")
        XCTAssertFalse(byId("trip-transit").isSelected, "三選一，選了包車，大眾運輸不該還選著")
        see("trip-ride-note")
        XCTAssertFalse(isThere("busy-2-pm"), "哪幾段沒空一開始要收著")
        tapId("busy-open")
        tapId("busy-2-pm")
        waitChosen("busy-2-pm")
        pause()
        shot("第三步-包車和沒空的時段")

        // 排好之後，填的都記在這趟
        startGo()
        openTripSettings()
        waitLabel("set-row-people", "6 個人", "人數沒有記住")
        waitLabel("set-row-drive", "包車", "怎麼移動沒有記住")
        let busy: String = see("set-row-busy").label
        XCTAssertFalse(busy.contains("都有空"), "沒空的時段沒有記住：\(busy)")
        bring("set-row-busy")
        pause()
        shot("排好之後-這趟的設定")
    }

    /* ---------- 2. 貼上來 ---------- */

    func test02我已經有行程_貼上來() {
        // ⏎ 是換行（UITestScenes.pasted 會換回來）
        openScene("start", ["-uitest-paste", "第 1 天⏎上午 10:00 景福宮⏎下午 阿姨說的湯飯⏎交通：地鐵 3 號線"])
        seeStartStep(1)
        tapId("start-paste")
        waitLabel("start-paste", "不貼了", "按了貼上來，那一列沒有換")
        pickCityIfNone()
        tapDay(dayISO(3))
        tapDay(dayISO(5))
        see("start-paste-go")
        XCTAssertFalse(isThere("start-next"), "要貼上來，下面那顆不該還是下一步")
        pause()
        shot("選好日期-貼上行程")
        tapStartBar("start-paste-go")
        see("paste-text")
        pause()
        shot("貼行程-輸入框")
        tapId("paste-look", inSheet: true)
        // 第 0 列是天的標題，1、2 是兩站，3 是看不懂的交通
        waitLabel("paste-stop-1", "景福宮", "第一站沒有讀到景福宮")
        // 到離時間沒選過要先當整天都在，第 1 天上午才放得進去
        waitLabel("paste-stop-1", "上午", "第 1 天上午的站被擠到別的時段")
        pause()
        shot("貼行程-看分得對不對")
        tapId("paste-skip-3", inSheet: true)
        bring("paste-go", inSheet: true)
        XCTAssertTrue(waitUntil(timeout: 5) { self.byId("paste-go").isEnabled }, "都選完了要能按")
        shot("貼行程-最下面")
        tapId("paste-go", inSheet: true)
        see("day-tab-3", timeout: 20)
        showDay(1)
        see("stop-row-p0")
        pause()
        shot("貼行程-排進來了")
    }

    /* ---------- 3. 回住的地方、排順序 ---------- */

    /// 旅途中第 2 天晚上 8 點：今日那張攤開，這趟那張收成一列。同一趟的第 3 天下午有兩站，拿來排順序
    func test03回住的地方和排順序() {
        openScene("trip", ["-uitest-hour", "20"])
        // 旅途中打開會自己把天數捲到頂，等它捲完
        pause(2)
        if !isThere("day-head-2") { showDay(2) }
        tapId("go-home-row")
        see("home-route")
        bring("home-driver")
        pause()
        shot("這趟-回住的地方展開")

        // 排順序：原宿、咖啡店都在第 3 天下午
        let first: String = "order-stop-tk-harajuku"
        let second: String = "order-stop-tk-cafe"
        openDaySheet(3)
        tapId("day-order", inSheet: true)
        see("order-go")
        waitAbove(first, second, "還沒排，原宿要在咖啡店前面")
        pause()
        shot("排順序-還沒排")
        tapArrow(first, later: true)
        waitAbove(second, first, "原宿按了往後，順序沒有變")
        shot("排順序-按了往後")
        tapArrow(first, later: false)
        waitAbove(first, second, "原宿按了往前，沒有排回去")
        tapArrow(first, later: true)
        waitAbove(second, first, "原宿再按往後，順序沒有變")
        byId("order-go").tap()
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("order-go") }, "按了好，半頁沒有收掉")
        waitAbove("stop-row-tk-cafe", "stop-row-tk-harajuku", "按了好，這趟的清單沒有照排好的順序")
        shot("排順序-清單跟著變")

        openTab("today")
        see("go-home")
        XCTAssertFalse(isThere("go-home-row"), "晚上要攤開，不該還是收著的一列")
        bring("home-driver")
        pause()
        shot("今日-晚上回住的地方")
        tapId("home-driver")
        see("driver-close")
        see("driver-addr")
        XCTAssertFalse(isThere("driver-wheelchair"), "沒選坐輪椅，不該有那一句")
        pause()
        shot("住的地方給司機看")

        // 沒填住處：同一個位置放一列去填
        openScene("try-solo")
        openTab("today")
        bring("today-stay-fill")
        XCTAssertFalse(isThere("go-home-row"), "沒填住處，不該有回住的地方")
        pause()
        shot("今日-沒填住處")
        tapId("today-stay-fill")
        see("stay-pick")
        see("settings-save")
        pause()
        shot("今日-點了去填住處")
    }

    /* ---------- 4. 從哪裡出發 ---------- */

    /// 測試時手機的地區固定當台灣（RadishApp.swift）
    func test04從哪裡出發_改香港再復原() {
        openScene("start", ["-uitest-notice-keep"])
        openTab("me")
        tapId("me-row-usual")
        bring("me-row-home")
        waitLabel("me-row-home", "台灣", "沒選過要照手機的地區")
        pause()
        shot("平常的我-從哪裡出發")
        tapId("me-row-home")
        // 選單的列沒有識別碼，用名字認
        let hongKong: XCUIElementQuery = app.buttons.matching(named("香港"))
        requireVisible(hongKong, "選單裡的香港")
        pause()
        shot("從哪裡出發-選單")
        tapButton("香港")
        XCTAssertTrue(waitUntil(timeout: 10) { hongKong.count == 0 }, "選了香港，半頁沒有收掉")
        waitLabel("me-row-home", "香港", "選了香港，那一列沒有換")
        pause()
        shot("改成香港")
        see("notice-undo").tap()
        waitLabel("me-row-home", "台灣", "復原之後沒有回到台灣")
        pause()
        shot("復原")
    }

    /* ---------- 5. 給店員看、給司機看 ---------- */

    func test05深色大字_輪椅和懷孕的卡() {
        openScene("trip-body", bigDark)
        openGuide("須知")
        see("wheelchair-copy")
        see("pregnant-copy")
        // 東京放日文
        waitText("車いす", "坐輪椅那張不是日文")
        waitText("妊娠", "懷孕那張不是日文")
        pause()
        shot("當地須知-坐輪椅")
        bring("wheelchair-copy")
        pause()
        shot("當地須知-坐輪椅-下半")
        scrollDown()
        pause()
        shot("當地須知-懷孕")
        bring("pregnant-copy")
        pause()
        shot("當地須知-懷孕-下半")

        openTab("today")
        tapId("next-driver")
        see("driver-close")
        see("driver-ask")
        XCTAssertTrue(see("driver-wheelchair").label.contains("車いす"), byId("driver-wheelchair").label)
        pause()
        shot("給司機看-坐輪椅")
        bring("driver-wheelchair", inSheet: true)
        // 那一句下面還有中文意思，再往下捲一點；一頁放得下時捲不動，沒有影響
        scrollDown()
        pause()
        shot("給司機看-坐輪椅-下半")
    }

    /* ---------- 6. 幾點的飛機 ---------- */

    /// 半頁中間是時間滾輪，從中間拖會轉到它：貼著左邊拖，拖到那個東西整個看得到
    @discardableResult
    private func bringBeside(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let element: XCUIElement = see(id, file: file, line: line)
        for _ in 0..<10 {
            let box: CGRect = element.frame
            let low: Bool = !placed(box) || box.maxY > bottomLimit(true)
            if !low && box.minY >= 64 { break }
            let from: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: low ? 0.7 : 0.4))
            let to: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: low ? 0.4 : 0.7))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0.2)
            if placed(box) && element.frame == box { break }
        }
        return element
    }

    /// 在表單半頁按存起來，等半頁收掉
    private func saveEnds(file: StaticString = #filePath, line: UInt = #line) {
        bringBeside("settings-save", file: file, line: line).tap()
        let gone: Bool = waitUntil(timeout: 10) { !self.isThere("settings-save") }
        XCTAssertTrue(gone, "按了存起來，半頁沒有收掉", file: file, line: line)
        pause(0.6)
    }

    /// 在這趟的設定：填 20:00 從仁川機場飛，存起來。起飛前 3 小時、路上 1 個半小時，15:30 前要出發
    private func fillFlight(_ shotName: String? = nil) {
        tapId("set-row-ends")
        tapId("depart-open", inSheet: true)
        see("depart-wheel")
        let hour: XCUIElement = app.pickerWheels.element(boundBy: 0)
        XCTAssertTrue(hour.waitForExistence(timeout: 8), "按了寫幾點的飛機，沒有時間滾輪")
        hour.adjust(toPickerWheelValue: "20")
        pause()
        bringBeside("depart-incheon").tap()
        waitChosen("depart-incheon")
        bringBeside("depart-note")
        waitLabel("depart-note", "15:30 前要出發", "沒有照 20:00 從仁川算幾點前要出發")
        if let shotName {
            pause()
            shot(shotName)
        }
        saveEnds()
        waitLabel("set-row-ends", "20:00 的飛機", "存了，那一列沒有寫幾點的飛機")
    }

    func test06最後一天幾點的飛機_填了再清掉() {
        // 還沒出發：填好、改日期會提醒對一下飛機時間。十天後出發，五天（UITestScenes 的 seoulPlan）
        openScene("seoul-plan")
        openTripSettings()
        fillFlight("設定-填好飛機時間")
        shot("設定-那一列寫幾點的飛機")
        tapId("set-row-dates")
        tapDay(dayISO(11), inSheet: true)
        tapDay(dayISO(15), inSheet: true)
        bring("settings-depart-check", inSheet: true)
        waitLabel("settings-depart-check", "20:00 的飛機", "改了日期，沒有提醒對一下飛機時間")
        pause()
        shot("設定-改日期提醒對飛機")

        // 旅途中最後一天早上 9 點：今日和回程都講幾點前要出發
        openScene("seoul-ready-last")
        openTripSettings()
        fillFlight()
        openTab("today")
        bring("today-leave-by")
        waitLabel("today-leave-by", "15:30 前要出發去仁川機場", "最後一天的今日沒有講幾點前要出發")
        XCTAssertTrue(byId("today-leave-by").label.contains("估"), "推出來的時間要寫是估的")
        pause()
        shot("今日-幾點前要出發")
        tapId("today-open-back")
        waitLabel("back-depart", "15:30 前要出發", "回程和退稅沒有講幾點前要出發")
        pause()
        shot("回程-幾點前要出發")

        // 不填了：三個地方都收掉
        openTab("trip")
        if !isThere("set-row-ends") { openTripSettings() }
        tapId("set-row-ends")
        see("depart-wheel")
        bringBeside("depart-clear").tap()
        see("depart-open")
        XCTAssertFalse(isThere("depart-wheel"), "按了不填了，滾輪還在")
        saveEnds()
        XCTAssertFalse(byId("set-row-ends").label.contains("飛機"), byId("set-row-ends").label)
        shot("設定-不填了")
        openTab("today")
        if !isThere("today-focus") { goBack() }
        see("today-focus")
        XCTAssertFalse(isThere("today-leave-by"), "不填了，今日不該還講幾點前要出發")
    }

    /* ---------- 7. 過了半夜 ---------- */

    /// 場景 trip 是昨天出發，手機日期算第 2 天。凌晨一點還是第 1 天晚上：回住的地方攤開，明天第一站是第 2 天的
    func test07凌晨一點的今日還是前一天() {
        openScene("trip", ["-uitest-hour", "1"])
        openTab("today")
        waitLabel("today-focus", "第 1 天", "凌晨一點要算前一天")
        let head: String = byId("today-focus").label
        XCTAssertTrue(head.contains("深夜 1:"), "要寫深夜幾點：\(head)")
        XCTAssertFalse(head.contains("第 2 天"), head)
        see("go-home")
        see("today-tomorrow")
        waitAbove("go-home", "next-spend", "凌晨要先放回住的地方，再來才是下一站卡")
        pause()
        shot("今日-凌晨一點")
        bring("today-tomorrow")
        pause()
        shot("今日-凌晨一點-下半")

        // 同一趟早上 9 點就是第 2 天
        openScene("trip")
        openTab("today")
        waitLabel("today-focus", "第 2 天", "早上要換到第 2 天")

        // 沒填住處：最上面放那一列去填
        openScene("try-solo", ["-uitest-hour", "1"])
        openTab("today")
        waitAbove("today-stay-fill", "next-spend", "凌晨沒填住處，那一列也要在下一站卡上面")
        shot("今日-凌晨一點沒填住處")
    }
}
