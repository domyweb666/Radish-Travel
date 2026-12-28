import XCTest

/// 一個畫面一條短測試：用場景（Radish/App/UITestScenes.swift）直接開到那個狀態，截圖就結束，互相不依賴。
/// 主流程在 FlowUITests；這裡補它走不到的畫面。找元件一律用識別碼的 firstMatch，比用字找快。
/// 2026-12-15 拆成八個檔（各包改自己的）：這趟 SceneTripUITests、下一站 SceneTodayUITests、改行程的半頁 SceneMoveUITests、
/// 一站 SceneStopUITests、開一趟 SceneStartUITests、問 AI SceneAskUITests、準備推進去的幾頁 SceneCheckUITests（準備最上層在 PrepHomeUITests），
/// 這個檔留外殼和「我」（歸 P8）；「我」2026-12-15 拆成短清單，金鑰和連電腦在「AI 和資料」的「開發測試用」、旅遊類型在「平常的我」。共用的找、捲、點在 SceneShared.swift，測試內容一字沒改；
/// 原本兩條 test44，「去過的地方」那條改名 test45
final class SceneUITests: SceneUITestCase {
    /* ---------- 旅行 ---------- */

    func test07旅行分頁與去過的那一趟() {
        openScene("trips")
        openTrips()
        see("trip-card-current")
        pause()
        shot("旅行-其他排好的")
        // 2026-12-15：去過的趟只列在「我」的去過的地方，我的旅行不再放一份
        XCTAssertFalse(isThere("basket-card-uitest"), "去過的那一趟不該還列在我的旅行")
        goBack()
        tapId("me-row-world")
        see("world-line")
        pause()
        shot("去過的地方")
        tapId("world-trip-uitest")
        see("album-share")
        pause()
        shot("去過的那一趟")
        // 天數切換跟這趟同一個元件：點第 2 天，標題換成第 2 天
        tapId("visited-day-2")
        XCTAssertTrue(see("visited-day-head-2").label.hasPrefix("第 2 天"), "點了第 2 天，標題沒有換")
        XCTAssertTrue(byId("visited-day-2").isSelected, "點了第 2 天，沒有標到第 2 天")
        tapId("visited-day-1")
        for index in 1...3 {
            drag(0.68, 0.22)
            shot("去過的那一趟-往下捲\(index)")
        }
    }

    /* ---------- 平常的我 ---------- */

    func test16金鑰頁() {
        openScene("plan")
        openTab("me")
        tapId("me-row-data")
        tapId("me-data-dev")
        tapId("me-row-claude")
        see("me-claude-input")
        pause()
        shot("金鑰頁")
    }

    func test17連電腦頁() {
        openScene("plan", ["-uitest-dest", "bridge"])
        openTab("me")
        // 開發測試用那一列只有測試版有；CI 跑的是開發版，一律看得到
        tapId("me-row-dev")
        see("me-row-bridge")
        pause()
        shot("開發測試用")
        tapId("me-row-bridge")
        see("me-bridge-input")
        pause()
        shot("連電腦頁-連著")
    }

    /* ---------- 深色 ---------- */

    func test19深色的三個分頁() {
        openScene("trips", ["-uitest-dark"])
        see("day-tab-1")
        pause()
        shot("深色-這趟")
        openTab("ask")
        see("chat-input")
        pause()
        shot("深色-問AI")
        openTrips()
        see("trip-card-current")
        pause()
        shot("深色-我的旅行")
        openTab("today")
        see("today-focus")
        pause()
        shot("深色-今日")
    }

    /* ---------- 2026-12-10 改版第二批：去過的地方、旅遊類型 ---------- */

    func test45去過的地方和旅遊類型() {
        openScene("trips")
        openTab("me")
        scrollToSee(idQuery("me-row-world"), "去過的地方那一列").tap()
        see("world-line")
        pause()
        shot("去過的地方")
        goBack()
        see("me-row-usual")
        tapId("me-row-usual")
        seeText("原本那套還在")
        scrollToSee(idQuery("me-kind-family"), "旅遊類型的親子遊").tap()
        seeText("親子遊那一套")
        pause()
        shot("換成親子遊")
    }

    /* ---------- 2026-12-15：「我」拆成短清單，各自一頁 ---------- */

    func test47深色大字的平常的我() {
        openScene(
            "trips",
            ["-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        openTab("me")
        tapId("me-row-usual")
        see("me-kind-solo")
        pause()
        shot("深色大字-平常的我")
        for index in 1...3 {
            drag(0.68, 0.22)
            shot("深色大字-平常的我-往下捲\(index)")
        }
    }

    func test46我的短清單和各頁() {
        // 成就種好資料的那個場景：旅途中，另外排好一趟，去過三趟，拿到 6 張貼紙
        openScene("stickers")
        openTab("me")
        // 2026-12-28 起五組：我的旅行（現在這趟、開新的一趟）、平常的我那一組、備份那一組、外觀和產品更新、使用說明那一組
        var last: CGFloat = -1
        let rows: [String] = [
            "me-row-trips", "me-row-new-trip", "me-row-usual", "me-row-achievements", "me-row-backup", "me-row-data",
            "me-row-help",
        ]
        for id in rows {
            let box: CGRect = see(id).frame
            XCTAssertTrue(placed(box), "讀不到 \(id) 的位置")
            XCTAssertGreaterThan(box.minY, last, "\(id) 排的位置不對")
            last = box.minY
        }
        see("me-version")
        let trips: String = byId("me-row-trips").label
        XCTAssertTrue(trips.contains("現在這趟"), "最上面那一列沒有寫現在這趟：\(trips)")
        XCTAssertTrue(trips.contains("一共"), "還有別趟，要寫一共幾趟：\(trips)")
        XCTAssertEqual(byId("me-row-new-trip").label, "開新的一趟")
        XCTAssertFalse(isThere("me-row-claude"), "金鑰收進開發測試用，不該還在最上層")
        XCTAssertFalse(isThere("me-row-stay"), "住宿偏好收進平常的我，不該還在最上層")
        XCTAssertFalse(isThere("me-row-backup-save"), "存備份檔收進備份那一頁，不該在最上層")
        pause()
        shot("我")
        // 成就：上面一只貼了貼紙的行李箱，下面分類；點一張開大張的
        XCTAssertTrue(byId("me-row-achievements").label.contains("6 張・有新的"), byId("me-row-achievements").label)
        tapId("me-row-achievements")
        XCTAssertEqual(see("achievements-line").label, "行李箱上貼了 6 張")
        pause()
        shot("成就")
        drag(0.75, 0.2)
        pause()
        shot("成就-往下捲")
        XCTAssertTrue(bring("achievement-later-5").label.contains("？？？"), "秘密的拿到之前不能講是什麼")
        tapId("achievement-photo-1")
        XCTAssertEqual(see("achievement-detail").label, "在一站放 1 張照片")
        see("achievement-state")
        pause()
        shot("成就-點開一張")
        closeSheetAndWait()
        goBack()
        tapId("me-row-help")
        see("help-start")
        pause()
        shot("使用說明")
        goBack()
        toTop()
        tapId("me-row-usual")
        see("me-kind-solo")
        pause()
        shot("平常的我")
        drag(0.68, 0.22)
        shot("平常的我-往下捲")
        goBack()
        tapId("me-row-data")
        see("me-row-ai")
        XCTAssertFalse(isThere("me-row-claude"), "金鑰那一列收進開發測試用")
        XCTAssertFalse(isThere("me-row-bridge"), "連電腦那一列收進開發測試用")
        XCTAssertFalse(isThere("me-row-backup-save"), "備份搬到自己一頁了，AI 和資料不該還有")
        pause()
        shot("AI和資料")
        goBack()
        // 備份自己一頁：備份檔兩列（換過才有第三列）、文字備份兩列
        tapId("me-row-backup")
        see("me-row-backup-save")
        see("me-row-backup-open")
        see("me-row-backup-copy")
        see("me-row-import")
        pause()
        shot("備份")
        goBack()
        if has("me-row-later", 2) {
            tapId("me-row-later")
            pause()
            shot("下次再來")
            goBack()
        }
        // 外觀：選深色馬上換，再換回跟著手機
        bring("me-row-look")
        shot("我-往下捲")
        app.buttons["外觀：跟著手機"].firstMatch.tap()
        app.buttons["深色"].firstMatch.tap()
        XCTAssertTrue(app.buttons["外觀：深色"].firstMatch.waitForExistence(timeout: 10), "選了深色，那一列沒有跟著換")
        pause()
        shot("我-深色")
        // 深色的成就頁：沒拿到的貼紙不能比拿到的還亮
        toTop()
        tapId("me-row-achievements")
        see("achievements-line")
        pause()
        shot("成就-深色")
        drag(0.75, 0.2)
        pause()
        shot("成就-深色-往下捲")
        goBack()
        bring("me-row-look")
        app.buttons["外觀：深色"].firstMatch.tap()
        app.buttons["跟著手機"].firstMatch.tap()
        XCTAssertTrue(app.buttons["外觀：跟著手機"].firstMatch.waitForExistence(timeout: 10), "沒有換回跟著手機")
    }

    /* ---------- 2026-12-28 成就改成行李箱貼紙 ---------- */

    /// 收第 30 站：到站那一下收掉之後，上面滑下來一條；點了直接開那一張，看過就不再標「新」
    func test51拿到新貼紙_上面滑下來一條_點了開那一張() {
        openScene("stickers", ["-uitest-stickers"])
        openTab("today")
        tapId("next-pull")
        // 到站那一下約兩秒，慢的機器可能還沒問到就收掉了，所以有看到才點掉
        if has("pull-moment", 3) { byId("pull-moment").tap() }
        let banner: XCUIElement = see("sticker-banner", timeout: 30)
        XCTAssertTrue(banner.label.contains("腿好痠"), banner.label)
        pause()
        shot("拿到新貼紙")
        banner.tap()
        XCTAssertEqual(see("achievement-detail", timeout: 20).label, "去過 30 站")
        XCTAssertTrue(see("achievement-state").label.contains("拿到"), "沒有寫哪天拿到")
        pause()
        shot("新貼紙的詳情")
        closeSheetAndWait()
        XCTAssertEqual(see("achievements-line").label, "行李箱上貼了 7 張")
        XCTAssertNotEqual(bring("achievement-pull-30").value as? String, "新的", "看過了還標著新")
    }

    /* ---------- 2026-12-24 介面重新規劃片 1：「我」最上面直接開新的一趟 ---------- */

    /// 按「開新的一趟」：先問一次，按了才把現在這趟放到其他排好的，切到這趟分頁就是開一趟；原本那趟在我的旅行找得到、點了就回來
    func test48我_開新的一趟_原本那趟還在我的旅行() {
        openScene("plan")
        openTab("me")
        let before: String = see("me-row-trips").label
        XCTAssertTrue(before.contains("東京 5 天"), "最上面那一列沒有寫這趟的名字：\(before)")
        XCTAssertFalse(before.contains("一共"), "只有一趟，不該寫一共幾趟：\(before)")
        pause()
        shot("我-只有一趟")
        tapId("me-row-new-trip")
        seeNewTripAsk().buttons["開新的一趟"].tap()
        let trip: XCUIElement = tabButton("trip")
        XCTAssertTrue(waitUntil(timeout: 10) { trip.isSelected }, "按了開新的一趟，沒有切到這趟分頁")
        see("start-bar")
        XCTAssertFalse(isThere("day-tab-1"), "按了開新的一趟，這趟分頁還是原本那趟")
        pause()
        shot("開新的一趟-開一趟")

        // 「我」：沒有現在這趟了，那一列改寫排好的旅行、幾趟；按鈕改叫開一趟
        openTab("me")
        let after: String = see("me-row-trips").label
        XCTAssertTrue(after.contains("排好的旅行"), after)
        XCTAssertTrue(after.contains("1 趟"), "原本那趟要還算在裡面：\(after)")
        XCTAssertEqual(byId("me-row-new-trip").label, "開一趟")
        pause()
        shot("我-沒有現在這趟")

        // 我的旅行：原本那趟在其他排好的，點了就回來
        tapId("me-row-trips")
        XCTAssertFalse(has("trip-card-current", 2), "沒有現在這趟，不該有現在這趟那張")
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "trip-card-", "東京 5 天")
        let card: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "其他排好的裡沒有原本那趟")
        pause()
        shot("我的旅行-原本那趟在其他排好的")
        tapId(card.identifier)
        see("day-tab-1", timeout: 20)
        XCTAssertTrue(app.staticTexts.matching(named("東京 5 天")).firstMatch.waitForExistence(timeout: 10), "沒有回到原本那趟")
        pause()
        shot("回到原本那趟")
    }

    /* ---------- 2026-12-25 新手走查第二批 ---------- */

    /// 現在這趟還沒走完，按「開新的一趟」會先問、講清楚會放到哪；按「先不要」什麼都不變
    func test49我_開新的一趟先問_按先不要什麼都不變() {
        openScene("plan")
        openTab("me")
        let before: String = see("me-row-trips").label
        tapId("me-row-new-trip")
        let box: XCUIElement = seeNewTripAsk()
        let rule: NSPredicate = NSPredicate(format: "label CONTAINS %@", "其他排好的")
        let line: XCUIElement = box.staticTexts.matching(rule).firstMatch
        XCTAssertTrue(line.exists, "沒有講現在這趟會放到哪")
        XCTAssertTrue(line.label.contains("東京 5 天"), "沒有講是哪一趟：\(line.label)")
        pause()
        shot("開新的一趟先問")
        box.buttons["先不要"].tap()
        let closed: Bool = waitUntil(timeout: 10) { self.app.alerts.count == 0 }
        XCTAssertTrue(closed, "按了先不要，問的框沒有收掉")
        XCTAssertTrue(tabButton("me").isSelected, "按了先不要，不該換分頁")
        XCTAssertEqual(see("me-row-trips").label, before, "按了先不要，現在這趟不該動到")
        XCTAssertEqual(byId("me-row-new-trip").label, "開新的一趟")
        openTab("trip")
        see("day-tab-1")
    }

    /// 「AI 和資料」：金鑰和連電腦收在開發測試用裡，全部清掉重來單獨放最下面；連過電腦的看得出來在哪
    func test50AI和資料_金鑰和連電腦收進開發測試用() {
        openScene("plan", ["-uitest-dest", "bridge"])
        openTab("me")
        tapId("me-row-data")
        see("me-row-ai")
        // 這一趟是東京：資料日期和班表講的是首爾，要寫明
        XCTAssertTrue(see("me-row-pack").label.contains("首爾的地點資料"), byId("me-row-pack").label)
        see("me-subway-sources")
        XCTAssertTrue(hasText("首爾地鐵班表的出處"), "班表的出處沒有寫明是首爾")
        XCTAssertFalse(isThere("me-row-claude"), "金鑰那一列收進開發測試用")
        XCTAssertFalse(isThere("me-row-bridge"), "連電腦那一列收進開發測試用")
        pause()
        shot("AI和資料-上面")
        let reset: CGRect = bring("me-reset").frame
        let entry: CGRect = byId("me-data-dev").frame
        XCTAssertTrue(placed(reset) && placed(entry), "讀不到最下面兩塊的位置")
        XCTAssertGreaterThan(reset.minY, entry.maxY, "全部清掉重來要在最下面")
        XCTAssertTrue(byId("me-data-dev").label.contains("有連電腦"), "連過電腦的要看得出來在哪")
        pause()
        shot("AI和資料-最下面")
        tapId("me-data-dev")
        see("me-row-claude")
        see("me-row-bridge")
        pause()
        shot("AI和資料-開發測試用")
    }
}
