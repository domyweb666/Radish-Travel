import XCTest

/// 場景測試：改行程的半頁（附近還有什麼、移到別的時段、加一站裡的順路清單），和這趟的設定的排法。歸 P3。
/// 2026-12-15 從 SceneUITests.swift 拆出來。找、捲、點在 SceneShared.swift。
/// test03、38、41 從下一站卡的「附近還有什麼」（next-nearby）進來，test04 從下一站卡點進一站；
/// 下一站卡只放今日（多米 2026-12-15 決定 2），所以那幾條先 openTab("today")
final class SceneMoveUITests: SceneUITestCase {
    /// 一站頁的「移到別天」（stop-move，2026-12-24 片 7 起在第一屏，原本寫「移到別的時段」）：整顆露出來才按
    private func openMove() {
        see("stop-title")
        see("stop-move")
        // 一般字級不用捲；字放大時第一屏放不下，起點放高一點才捲得動
        for _ in 0..<8 where byId("stop-move").frame.maxY > bottomLimit(false) {
            drag(0.55, 0.25)
        }
        let button: XCUIElement = bring("stop-move")
        XCTAssertGreaterThanOrEqual(button.frame.minY, 64, "移到別天被上面蓋住")
        XCTAssertLessThanOrEqual(button.frame.maxY, bottomLimit(false) + 8, "移到別天沒有整顆露出來")
        button.tap()
        see("move-go")
        pause()
    }

    /// 還沒選的時候點一格：格子在中間那塊捲，要整格在下面那塊字的上面才按
    private func pickCell(_ id: String) {
        let cell: XCUIElement = see(id)
        let floor: CGFloat = see("move-summary").frame.minY
        for _ in 0..<6 {
            if cell.frame.maxY <= floor { break }
            drag(0.6, 0.48)
        }
        XCTAssertLessThanOrEqual(cell.frame.maxY, floor, "\(id) 沒有整格露出來")
        cell.tap()
        pause()
    }

    /* ---------- 旅途中 ---------- */

    func test03附近還有什麼往下捲() {
        openScene("trip")
        openTab("today")
        tapId("next-nearby")
        see("nearby-ai-off")
        XCTAssertFalse(isThere("nearby-origin"), "找不了，不該寫找 5 公里內的")
        pause()
        shot("附近-東京沒接AI")

        // 手機算的那一串只有首爾有，往下捲用首爾看
        openScene("seoul-trip")
        openTab("today")
        tapId("next-nearby")
        see("nearby-origin")
        pause()
        shot("附近")
        for index in 1...2 {
            drag(0.75, 0.3)
            shot("附近-往下捲\(index)")
            XCTAssertTrue(isThere("nearby-origin"), "只是往上拉，半頁就收掉了：手指底下的按鈕被按到")
        }
    }

    func test04移到別的時段往下捲() {
        openScene("trip")
        openTab("today")
        tapId("next-detail")
        tapId("stop-move")
        see("move-go")
        // 下面那一塊一直都在（還沒選的時候寫這一站現在在哪）；右上角有關閉，下面不另外放取消
        see("move-summary")
        XCTAssertFalse(isThere("move-cancel"), "移站半頁下面還有取消")
        pause()
        shot("移到別的時段")
        for index in 1...2 {
            drag(0.68, 0.4)
            shot("移到別的時段-往下捲\(index)")
            XCTAssertFalse(byId("move-go").isEnabled, "只是往上拉，就選了一格：手指底下的格子被按到")
        }
    }

    /* ---------- 加一站半頁裡的順路清單（2026-12-24 片 4 從更多搬過來） ---------- */

    func test24順路清單與拿掉() {
        // 旅途中第 2 天。打字框空著時，下面就是順路清單
        openScene("pool")
        openAddSheet(2)
        bring("pool-remove-2", inSheet: true)
        pause()
        shot("加一站-順路清單")
        tapId("pool-remove-0", inSheet: true)
        // 半頁開著超過 0.8 秒，提示條才在半頁裡出現
        pause(2)
        shot("加一站-順路清單-拿掉之後的提示條")
        XCTAssertFalse(isThere("pool-remove-2"), "拿掉一個，清單沒有變短")
        see("notice-undo").tap()
        see("pool-remove-2")
        pause()
        shot("加一站-順路清單-復原之後")
        // 排進這一天：同一步從清單拿掉，提示條講排到哪，可以復原
        tapId("pool-plan-0", inSheet: true)
        pause(2)
        shot("加一站-順路清單-排進這一天之後的提示條")
        XCTAssertFalse(isThere("pool-remove-2"), "排進這一天之後，清單沒有變短")
        see("notice-undo").tap()
        see("pool-remove-2")
        pause()
        shot("加一站-順路清單-排進這一天-復原之後")
    }

    func test25深色大字的順路清單() {
        openScene(
            "pool",
            ["-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        openAddSheet(2)
        bring("pool-remove-0", inSheet: true)
        pause()
        shot("深色大字-加一站-順路清單")
        bring("pool-remove-2", inSheet: true)
        pause()
        shot("深色大字-加一站-順路清單-往下捲")
    }

    /* ---------- 這趟的設定（2026-12-24 片 4 取代更多）：基本資料在前，傳出去的在中間，換一趟、收起來在最後 ---------- */

    func test63這趟的設定的排法() {
        openScene("plan")
        openTripSettings()
        shot("這趟的設定")
        let dates: CGFloat = see("set-row-dates").frame.minY
        let share: CGFloat = see("set-share").frame.minY
        let trips: CGFloat = see("set-trips").frame.minY
        let archive: CGFloat = see("set-archive").frame.minY
        XCTAssertLessThan(dates, share, "這趟的基本資料要排在傳給旅伴前面")
        XCTAssertLessThan(share, trips, "傳給旅伴要排在換一趟前面")
        XCTAssertLessThan(trips, archive, "收起來要排在最下面")
        drag(0.75, 0.3)
        pause()
        shot("這趟的設定-往下捲")
    }

    func test65深色大字_這趟的設定() {
        openScene(
            "plan",
            ["-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        openTripSettings()
        shot("深色大字-這趟的設定")
        bring("set-archive")
        pause()
        shot("深色大字-這趟的設定-往下捲")
    }

    /* ---------- 移站的格子寫站名（2026-12-25 新手走查） ---------- */

    /// 場景 day-adjust 第 2 天：上午淺草寺、下午上野公園（tk-ueno）、晚上新宿黃金街（tk-golden）。
    /// 一站的格子念站名；把上野公園移到上午，再從新宿黃金街打開，那一格兩站都念得到
    func test42移站的格子寫站名() {
        openScene("day-adjust")
        showDay(2)
        tapId("stop-row-tk-ueno")
        openMove()
        let one: String = see("move-2-am").label
        XCTAssertTrue(one.contains("淺草寺"), "格子沒有寫那格是哪一站：\(one)")
        XCTAssertTrue(byId("move-2-pm").label.contains("現在在這"), byId("move-2-pm").label)
        XCTAssertFalse(isThere("move-shut-note"), "沒有一格不開，不該有講紅字的那一行")
        shot("移站-格子寫站名")
        pickCell("move-2-am")
        see("move-go").tap()
        let closed: Bool = waitUntil(timeout: 10) { !self.isThere("move-go") }
        XCTAssertTrue(closed, "按了移過去，半頁沒有收掉")
        pause()
        goBack()
        tapId("stop-row-tk-golden")
        openMove()
        let two: String = see("move-2-am").label
        XCTAssertTrue(two.contains("淺草寺") && two.contains("上野公園"), "兩站的格子要兩站都念到：\(two)")
        XCTAssertTrue(two.contains("共 2 站"), "兩站的格子沒有講共幾站：\(two)")
        XCTAssertTrue(byId("move-2-pm").label.contains("空著"), byId("move-2-pm").label)
        shot("移站-格子寫站名-兩站")
    }

    /* ---------- 移站碰到休館、時段不開 ---------- */

    func test32移到休館那天() {
        openScene("seoul-closed")
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p0")
        openMove()
        pickCell("move-2-eve")
        see("move-closed")
        shot("移站-休館那天")
        drag(0.68, 0.4)
        pause()
        shot("移站-休館那天-往下捲")
    }

    func test35這個時段不開() {
        openScene("seoul-part")
        tapId("day-tab-2")
        pause()
        let rowText: String = bring("stop-row-p30c").label
        XCTAssertTrue(rowText.contains("才開"), "古都食那一列沒有寫幾點才開：\(rowText)")
        shot("時段不開-這趟")
        tapId("stop-row-p30c")
        see("stop-part-closed")
        pause()
        shot("時段不開-一站")
        openMove()
        // 手機算得出修法：打開就先選好那一格（格子寫「建議」），「移過去」直接能按
        let hint: XCUIElement = anyElements(containing: "手機建議這一格").firstMatch
        XCTAssertTrue(hint.waitForExistence(timeout: 5), "移站半頁沒有標出手機建議的那一格")
        XCTAssertTrue(byId("move-go").isEnabled, "建議的那一格沒有先選好，移過去還不能按")
        // 「不開」寫在別站的名字下面：上面一行、念出來的字都要講是要移的這一站
        let note: String = see("move-shut-note").label
        XCTAssertTrue(note.contains("古都食"), "沒有講紅字說的是哪一站：\(note)")
        let shutCell: String = byId("move-3-am").label
        XCTAssertTrue(shutCell.contains("「古都食"), "格子念的不開沒有講是哪一站：\(shutCell)")
        shot("時段不開-移站")
        pickCell("move-3-am")
        see("move-part-closed")
        shot("時段不開-移站-選了也不開的時段")
    }

    func test40輔助大字的移站() {
        openScene(
            "seoul-part", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p30c")
        see("stop-part-closed")
        openMove()
        shot("輔助大字-移站")
        // 大字時下面釘住的說明佔到螢幕快六成高：從那塊上面開始拖，拖到說明上清單不會捲。
        // 起點落在格子上沒關係，拖了就不算點
        let floor: CGFloat = see("move-summary").frame.minY / app.frame.height
        let from: CGFloat = min(0.5, floor - 0.04)
        XCTAssertGreaterThan(from, 0.3, "說明那一塊太高，清單沒剩多少地方可以捲")
        let summary: String = byId("move-summary").label
        let before: CGFloat = see("move-3-am").frame.minY
        for index in 1...3 {
            drag(from, 0.2)
            if index == 1 {
                XCTAssertLessThan(byId("move-3-am").frame.minY, before - 40, "清單沒有往下捲")
            }
            shot("輔助大字-移站-往下捲\(index)")
        }
        XCTAssertEqual(byId("move-summary").label, summary, "往下捲的時候點到了格子")
    }

    /* ---------- 附近：不開的、在路上的不能按 ---------- */

    func test38附近不開的不能按與看那站() {
        openScene("seoul-nearby-shut")
        openTab("today")
        tapId("next-nearby")
        see("nearby-origin")
        pause()
        let add: XCUIElement = bring("nearby-add-0", inSheet: true)
        pause()
        shot("附近-能排的時段都不開")
        XCTAssertFalse(add.isEnabled, "晚上不開的地方，還是可以排進晚上")
        XCTAssertTrue(add.label.contains("都不開"), "不能按的那顆沒有寫為什麼：\(add.label)")
        tapId("nearby-open-0", inSheet: true)
        see("stop-show")
        pause()
        shot("不在這趟裡的地方")
        // 跟這趟裡的站一樣：要按的在前，核對資料在後
        let show: CGFloat = byId("stop-show").frame.minY
        for id in ["stop-open", "stop-book", "stop-source"] {
            XCTAssertGreaterThan(see(id).frame.minY, show, "\(id) 排在要按的前面")
        }
        bring("stop-source")
        shot("不在這趟裡的地方-往下捲")
    }

    func test41整天在路上的附近() {
        openScene("seoul-nearby-road")
        openTab("today")
        see("next-nearby")
        pause()
        shot("整天在路上-今日")
        tapId("next-nearby")
        let add: XCUIElement = see("nearby-add-0")
        pause()
        shot("整天在路上-附近")
        XCTAssertFalse(add.isEnabled, "整天在路上，還是可以排進來")
        XCTAssertTrue(add.label.contains("在路上"), "不能按的那顆沒有寫在路上：\(add.label)")
    }
}
