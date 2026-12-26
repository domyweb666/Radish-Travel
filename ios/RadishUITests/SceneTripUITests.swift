import XCTest

/// 場景測試：這趟頁的版面（大字、這天休館、點分頁換天、整趟、旅途中打開就是今天）。歸 P1a。
/// 2026-12-15 從 SceneUITests.swift 拆出來；同一天照 0.10.0 的定案改：下一站卡只放今日（這趟的清單標「下一站」）、
/// 天數分頁最前面多一格「整趟」、點天數換天時天數那一排停在原位（2026-12-25）、這天有站不開換成修法那一塊。找、捲、點在 SceneShared.swift。
/// 2026-12-24 介面重新規劃片 5：頁面上的地圖收成這天標題右邊的「地圖」（day-map-N），整趟改成一張白卡、一天一列
final class SceneTripUITests: SceneUITestCase {
    /* ---------- 這趟：一次看一天，點分頁換天（2026-12-10 起拿掉一路滑） ---------- */

    /// 現在標到第幾天。都沒標到（例：標的是「整趟」）是 nil
    private func selectedDay(_ days: Int) -> Int? {
        for d in 1...days where byId("day-tab-\(d)").isSelected {
            return d
        }
        return nil
    }

    /// 天數那一排橫著滑一下。toLeft 是手指往左滑（看後面的天）
    private func slideTabs(toLeft: Bool) {
        let row: CGRect = byId("day-tab-1").frame
        guard placed(row) else { return }
        let y: CGFloat = row.midY
        let width: CGFloat = app.frame.width
        let origin: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
        let from: XCUICoordinate = origin.withOffset(CGVector(dx: width * (toLeft ? 0.75 : 0.25), dy: y))
        let to: XCUICoordinate = origin.withOffset(CGVector(dx: width * (toLeft ? 0.25 : 0.75), dy: y))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0.2)
        pause()
    }

    /// 那一格整個在畫面裡、點得到
    private func tabOnScreen(_ tab: XCUIElement) -> Bool {
        let box: CGRect = tab.frame
        return placed(box) && box.minX >= 0 && box.maxX <= app.frame.maxX && tab.isHittable
    }

    /// 點天數那一排的某一格。多了「整趟」之後後面幾天會排到畫面右邊外面，先橫著滑到看得到
    private func tapDayTab(_ id: String, toLeft: Bool = true) {
        let tab: XCUIElement = see(id)
        for _ in 0..<4 where !tabOnScreen(tab) {
            slideTabs(toLeft: toLeft)
        }
        tab.tap()
    }

    func test42這趟點分頁換天() {
        openScene("plan")
        see("day-tab-1")
        see("day-head-1")
        pause(2)
        shot("最上面-天數切換")
        XCTAssertFalse(isThere("talk-input"), "這趟分頁最下面不該再有講的那一列")
        // 這天標題右邊兩顆：地圖、調整這天。日期長、字放大會換到標題正下面，都算貼著標題
        let head: CGRect = see("day-head-1").frame
        for id in ["day-map-1", "day-adjust-1"] {
            let button: CGRect = see(id).frame
            XCTAssertLessThan(abs(button.midY - head.midY), button.height, "\(id) 沒有跟第 1 天的標題放在一起")
        }
        XCTAssertEqual(selectedDay(5), 1, "一打開要標第 1 天")
        XCTAssertTrue(byId("day-tab-all").exists, "天數分頁最前面要有「整趟」那一格")
        XCTAssertFalse(byId("day-tab-all").isSelected, "一打開標的是第 1 天，不是整趟")
        XCTAssertFalse(isThere("day-head-2"), "一次只看一天，第 2 天不該排在下面")
        // 標題和右上角的這趟的設定同一排
        let title: XCUIElement = app.staticTexts.matching(named("東京 5 天")).firstMatch
        let settings: XCUIElement = see("open-settings")
        if title.exists && placed(title.frame) {
            let gap: CGFloat = abs(title.frame.midY - settings.frame.midY)
            XCTAssertLessThan(gap, settings.frame.height, "標題和右上角的這趟的設定要在同一排")
        }
        // 點分頁：換成那一天，其他天不在頁面上；天數那一排停在原位
        let tabBefore: CGFloat = byId("day-tab-1").frame.minY
        tapDayTab("day-tab-4")
        pause(2)
        shot("點了第4天")
        XCTAssertEqual(selectedDay(5), 4, "點了第 4 天，分頁沒有標到第 4 天")
        XCTAssertTrue(see("day-head-4").exists, "點了第 4 天，沒看到第 4 天")
        XCTAssertFalse(isThere("day-head-1"), "點了第 4 天，第 1 天還在")
        XCTAssertEqual(byId("day-tab-4").frame.minY, tabBefore, accuracy: 1, "點了天數，那一排不該跟著動")
        // 清單最後一列是下一天，按了換天
        tapId("day-next-4")
        pause(2)
        XCTAssertEqual(selectedDay(5), 5, "按了下一天，分頁沒有標到第 5 天")
        XCTAssertTrue(see("day-head-5").exists, "按了下一天，沒看到第 5 天")
        XCTAssertFalse(isThere("day-next-5"), "最後一天不該有下一天那一列")
        shot("按下一天到第5天")
        // 最後一天在路上的時段在站的後面，那一列要排在下面
        let road: XCUIElement = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", "在路上")).firstMatch
        XCTAssertTrue(road.exists, "最後一天下午起在路上，清單沒有寫")
        XCTAssertGreaterThan(
            road.frame.minY, see("stop-row-tk-station").frame.minY, "下午、晚上在路上要排在上午那站後面")
        // 整趟：一天一列；沒有某一天的地圖和加一站
        tapDayTab("day-tab-all", toLeft: false)
        see("all-day-1")
        pause(2)
        shot("整趟")
        XCTAssertTrue(byId("day-tab-all").isSelected, "點了整趟，那一格沒有標起來")
        XCTAssertNil(selectedDay(5), "看整趟的時候，不該還標著某一天")
        XCTAssertFalse(isThere("day-map-5"), "看整趟的時候不放某一天的地圖")
        XCTAssertFalse(isThere("day-add-5"), "看整趟的時候不放在這天加一站")
        XCTAssertGreaterThan(
            byId("all-day-1").frame.minY, byId("day-tab-all").frame.minY, "一天一列要在天數切換下面")
        XCTAssertFalse(isThere("day-head-5"), "看整趟的時候，不該還排著某一天的清單")
        XCTAssertTrue(byId("all-day-5").exists, "整趟要一天一列，少了第 5 天")
        // 點那一列切到那一天
        tapId("all-day-3")
        pause(2)
        shot("整趟-點了第3天")
        XCTAssertEqual(selectedDay(5), 3, "點了第 3 天那一列，分頁沒有標到第 3 天")
        XCTAssertTrue(see("day-head-3").exists, "點了第 3 天那一列，沒看到第 3 天")
        XCTAssertTrue(see("day-map-3").exists, "切回一天，標題右邊要有地圖")
        XCTAssertTrue(see("day-add-3").exists, "這天清單下面要有「在這天加一站」")
        XCTAssertTrue(see("day-nearby-3").exists, "不是今天的天，清單下面要有「這天附近還有什麼」")
        // 點回第 1 天
        tapDayTab("day-tab-1", toLeft: false)
        pause(2)
        shot("點回第1天")
        XCTAssertEqual(selectedDay(5), 1, "點了第 1 天，分頁沒有標回第 1 天")
        XCTAssertTrue(see("day-head-1").exists, "點回第 1 天，沒看到第 1 天")

        // 剛排好那張卡只有手機排的才有，用首爾看：在天數切換下面、一天一列的上面
        openScene("seoul-plan")
        see("day-head-1")
        tapDayTab("day-tab-all", toLeft: false)
        see("all-day-1")
        pause(2)
        let planned: CGRect = see("planned-card").frame
        XCTAssertGreaterThan(planned.minY, byId("day-tab-all").frame.minY, "剛排好那張卡要在天數切換下面")
        XCTAssertLessThan(planned.minY, byId("all-day-1").frame.minY, "剛排好那張卡要在一天一列的上面")
        shot("整趟-首爾剛排好那張卡")
    }

    /// 標題下面的日期點了直接開「日期和天數」那一張
    func test47點日期改日期和天數() {
        openScene("plan")
        let dates: XCUIElement = see("trip-dates")
        XCTAssertTrue(dates.label.contains("改日期和天數"), "日期那一行要念得出能改：\(dates.label)")
        XCTAssertGreaterThanOrEqual(dates.frame.height, 43, "日期那一行的點擊範圍不夠高")
        pause()
        shot("標題下面的日期")
        dates.tap()
        see("trip-range")
        pause()
        shot("點日期-日期和天數")
        closeSheetAndWait()
        see("trip-dates")
    }

    func test43旅途中打開就是今天() {
        openScene("trip")
        see("day-tab-1")
        // 旅途中第 2 天打開：等版面排好會把天數那一排捲到頂
        pause(3)
        shot("旅途中-打開就是今天")
        XCTAssertEqual(selectedDay(8), 2, "旅途中第 2 天打開，分頁要標第 2 天")
        XCTAssertLessThan(byId("day-tab-2").frame.minY, 140, "旅途中第 2 天打開，天數那一排要捲到頂")
        // 下一站卡只放今日。這趟的清單裡，下一站那一列有小標
        let pull: XCUIElement = byId("next-pull")
        XCTAssertFalse(pull.exists && pull.isHittable, "這趟分頁不該再有下一站卡")
        let rows: XCUIElementQuery = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-", "下一站"))
        let next: XCUIElement = rows.firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 10), "今天的清單裡，下一站那一列要標「下一站」")
        XCTAssertGreaterThan(next.frame.minY, see("day-head-2").frame.minY, "下一站那一列要在今天那一行下面")
        XCTAssertFalse(isThere("day-nearby-2"), "今天的附近在今日分頁，這趟的今天不放")
        // 點地圖開這一天的路線
        openDayMap(2)
        shot("旅途中-點地圖開今天的路線")
    }

    /* ---------- 核對過的資料：這天休館 ---------- */

    func test25這天休館() {
        openScene("seoul-closed")
        tapId("day-tab-2")
        see("day-closed-2")
        bring("day-closed-2")
        pause()
        shot("這天休館-這趟")
        XCTAssertTrue(byId("day-fix-p0").exists, "這天休館那一塊要有一顆能按的（照修法移、移到別的時段或看這一站）")
        XCTAssertTrue(byId("day-tab-2").label.contains("這天有站不開"), "有站不開的那天，分頁要標出來")
        tapId("stop-row-p0")
        // 片 7：不是今天的站，給司機看搬到第二層了，認一站頁用標題下面那幾行
        see("stop-title")
        pause()
        shot("這天休館-一站")
        see("stop-closed")
        bring("stop-open")
        shot("這天休館-一站-開放")
    }

    /// 手機算得出移到哪裡，按了直接移過去、可以復原。算不出（按鈕是「移到別的時段」）就只拍一張，不往下按
    func test46這天休館照手機算的移() {
        openScene("seoul-closed")
        tapId("day-tab-2")
        see("day-closed-2")
        let fix: XCUIElement = bring("day-fix-p0")
        pause()
        shot("這天休館-修法")
        guard fix.label.hasPrefix("移到第") else { return }
        fix.tap()
        XCTAssertTrue(has("notice-undo", 6), "照修法移過去之後，提示條上沒有復原")
        pause()
        shot("這天休館-移過去了")
        XCTAssertFalse(isThere("stop-row-p0"), "移到別天之後，這天的清單不該還有那一站")
        see("notice-undo").tap()
        XCTAssertTrue(has("stop-row-p0", 6), "按了復原，那一站要回到這天")
    }

    /* ---------- 排太滿的那天、走完問一句（2026-12-23） ---------- */

    func test53排太滿的那天有一句() {
        openScene("full")
        see("day-head-1")
        XCTAssertFalse(isThere("day-full-1"), "第 1 天沒有排太滿，不該有那一句")
        tapDayTab("day-tab-2")
        let line: XCUIElement = see("day-full-2")
        XCTAssertTrue(line.label.contains("3 個主要景點"), line.label)
        XCTAssertGreaterThan(line.frame.minY, see("day-head-2").frame.minY, "那一句要在第 2 天那一行下面")
        pause(2)
        shot("排太滿-那天")
        tapDayTab("day-tab-all", toLeft: false)
        let card: XCUIElement = bring("all-day-2")
        XCTAssertTrue(card.label.contains("3 個主要景點"), card.label)
        pause()
        shot("排太滿-整趟")
    }

    func test54走完問下次要記得什麼() {
        openScene("done")
        bring("next-time-pace")
        XCTAssertTrue(byId("next-time-walk").exists, "少了「少走一點路」")
        XCTAssertTrue(byId("next-time-wake").exists, "少了「晚一點出門」")
        XCTAssertTrue(byId("next-time-same").exists, "少了「這次這樣就好」")
        pause()
        shot("下次要記得-選項")
        tapId("next-time-pace")
        let line: XCUIElement = see("next-time-done")
        XCTAssertTrue(line.label.contains("一天少排一點"), line.label)
        XCTAssertFalse(isThere("next-time-walk"), "答過了，選項還在")
        XCTAssertFalse(app.buttons["照新的設定重排"].exists, "走完的這趟不該叫人重排")
        shot("下次要記得-答過")
        see("notice-undo", timeout: 6).tap()
        see("next-time-pace")
        pause()
        shot("下次要記得-復原")
    }

    /* ---------- 大字 ---------- */

    func test55深色大字_下次要記得什麼() {
        openScene(
            "done",
            ["-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        bring("next-time-pace")
        pause()
        shot("深色大字-下次要記得-選項")
        bring("next-time-same")
        pause()
        shot("深色大字-下次要記得-選項-往下")
        tapId("next-time-pace")
        see("next-time-done")
        pause()
        shot("深色大字-下次要記得-答過")
    }

    func test20大字級的這趟() {
        openScene(
            "trip", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        see("day-tab-1")
        pause()
        shot("大字-這趟")
        for index in 1...2 {
            drag(0.55, 0.15)
            shot("大字-這趟-往下捲\(index)")
        }
    }
}
