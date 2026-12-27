import XCTest

/// 場景測試：準備分頁推進去的幾頁（花費打字、行李箱那一頁的要先訂和 K-ETA、須知按天、大字、旅途中標訂好了）。歸 P7。
/// 2026-12-24 介面重新規劃片 1：旅程須知改叫準備，四段切換拿掉，openGuide 改成點準備的那一列進去（SceneShared.swift）；
/// 先辦這幾件搬到準備最上層。準備最上層自己的測試在 PrepHomeUITests。
/// 2026-12-15 從 SceneUITests.swift 拆出來。找、捲、點在 SceneShared.swift。
/// 同一天 P7 改版跟著改：最上面那張卡（check-summary）、入境卡的官方頁（check-link-c1）、匯率那一列（spend-rate-line）、
/// 須知按天不再有天數分頁。2026-12-26 起這個檔全部開 seoul- 場景：要先訂、K-ETA、匯率、這天要注意只有首爾有資料。
/// K-ETA 免申請 2026-12-16 查到延長到 2027/12/31，場景 seoul-late（2027 年 1 月到）不再是「過期」
final class SceneCheckUITests: SceneUITestCase {
    /// 準備的行李箱那一列點進去的那一頁，一頁一頁截
    private func checkShots(_ title: String, _ count: Int) {
        openGuide("行李箱")
        pause()
        shot(title)
        for index in 1...count {
            drag(0.75, 0.3)
            shot(title + "-往下捲\(index)")
        }
    }

    /* ---------- 鍵盤出來時，分頁列不蓋輸入框 ---------- */

    func test22花費打字() {
        openScene("seoul-trip")
        openGuide("花費")
        // 還沒填匯率：先用估的，寫明是估的，第一次打金額就換得出台幣
        let rate: XCUIElement = see("spend-rate-line")
        XCTAssertTrue(rate.label.contains("估"), "沒填匯率時沒有寫是估的：\(rate.label)")
        typeAndCheck("spend-krw", "12000", "花費-鍵盤出來")
        // 換算那張卡可能在鍵盤後面，只看有沒有，不看點不點得到
        XCTAssertTrue(anyElements(containing: "照估的匯率算").firstMatch.exists, "打了金額沒有換成台幣")
    }

    /* ---------- 行李箱那一頁、須知 ---------- */

    func test29檢查這趟要先訂的() {
        openScene("seoul-book")
        // 先辦哪幾件 2026-12-24 搬到準備最上層（2026-12-21 起不寫還剩幾件）
        openPrep()
        XCTAssertTrue(has("check-next"), "準備最上層沒有寫先辦哪幾件")
        openGuide("行李箱")
        // 行李箱那一頁那張白卡：還有幾天出發；提醒是卡裡的開關
        let summary: XCUIElement = see("check-summary")
        XCTAssertTrue(summary.label.contains("出發"), "最上面那張卡沒有寫還有幾天出發：\(summary.label)")
        XCTAssertTrue(has("prep-remind"), "沒有「到時候提醒我」的開關")
        checkShots("行李箱-要先訂的", 5)
        // 電子入境卡下面接官方頁；官網停用、填紙本的那段時間是維護公告，同一個識別碼
        bring("check-link-c1")
        pause()
        shot("行李箱-入境卡官方頁")
        bring("check-c2")
        pause()
        shot("行李箱-KETA在期限內")
        see("prep-sources")
    }

    /// 改版研究 5-7（R02、R11）：旅途中出發前的事收成一行；左邊圓圈只管標訂好了，跳可以復原的提示條，
    /// 提示條還在時那站留在原位、訂票那段還在；右邊站名進那一站
    func test44旅途中檢查這趟_圓圈標訂好了可以復原() {
        openScene("seoul-book-trip")
        openGuide("行李箱")
        pause()
        shot("旅途中-行李箱")
        let summary: XCUIElement = see("check-summary")
        XCTAssertTrue(summary.label.contains("旅途中第 1 天"), "旅途中最上面那張卡沒有寫第幾天：\(summary.label)")
        // 出發前的事收成一行，不攤開、不寫做了幾件
        let fold: XCUIElement = bring("check-before-fold")
        XCTAssertTrue(fold.label.contains("要辦的"), "旅途中出發前的事沒有收成一行：\(fold.label)")
        XCTAssertFalse(fold.label.contains("／"), "收起來的那一行不該有計數")
        XCTAssertFalse(isThere("check-c1"), "旅途中入境卡還攤著")

        // 點圓圈：標訂好了，提示條可以復原
        let mark: XCUIElement = bring("book-mark-p6")
        XCTAssertEqual(mark.value as? String, "還沒標訂好")
        mark.tap()
        pause()
        seeText("標成訂好了")
        XCTAssertEqual(byId("book-mark-p6").value as? String, "已標訂好", "點了圓圈沒有標起來")
        XCTAssertTrue(byId("book-open-p6").exists, "提示條還在，訂票那段不該立刻收掉")
        shot("旅途中-行李箱-標訂好了")
        see("notice-undo").tap()
        pause()
        XCTAssertEqual(byId("book-mark-p6").value as? String, "還沒標訂好", "按了復原沒有退回還沒標訂好")
        shot("旅途中-行李箱-復原之後")

        // 展開出發前的事
        tapId("check-before-fold")
        see("check-c1")
        pause()
        shot("旅途中-行李箱-展開出發前的事")

        // 點站名進那一站，不會標成訂好了
        tapId("book-stop-p6")
        // 片 7：不是今天的站，給司機看搬到第二層了，認一站頁用標題下面那幾行
        see("stop-title")
        pause()
        shot("旅途中-行李箱-點站名進那一站")
    }

    func test30期限後的KETA與塔不開() {
        openScene("seoul-late")
        // 整趟那頁也要講哪一站要留意，不用點進那一天才知道
        showAllDays()
        let wholeText: String = byId("all-day-2").label
        XCTAssertTrue(wholeText.contains("首爾塔這天要留意"), "整趟第 2 天沒有講 N 首爾塔要留意：\(wholeText)")
        tapId("day-tab-2")
        pause()
        shot("期限後-這趟")
        let rowText: String = see("stop-row-p11").label
        XCTAssertTrue(rowText.contains("這天要注意"), "N 首爾塔那一列沒有寫這天要注意")
        tapId("stop-row-p11")
        see("stop-move")
        pause()
        // 那陣子展望台限制使用，寫在標題下面，進來就看得到
        XCTAssertTrue(has("stop-caution"), "N 首爾塔沒有寫這天要注意")
        shot("期限後-N首爾塔")
        bring("stop-open")
        XCTAssertTrue(byId("stop-open").label.contains("平常的時間"), "展望台限制使用那天，開放時間沒寫是平常的：\(byId("stop-open").label)")
        shot("期限後-N首爾塔-開放")
        goBack()
        openGuide("行李箱")
        pause()
        // 2026-12-16 查到 K-ETA 免申請延長到 2027/12/31：2027 年 1 月到的這趟還在期限內，這一列是說明，不是要再查
        bring("check-c2")
        pause()
        shot("行李箱-KETA-2027年出發")
    }

    /// 過了公告期限的檢查項（K-ETA）：準備最上層和行李箱那一頁最上面各一條、用資料原句；今日還沒出發時也先講這件。
    /// 場景 seoul-keta-late 是 2028-01-10 才到的一趟（整合時加的）
    func test64過了期限的KETA要再查() {
        openScene("seoul-keta-late")
        // 準備最上層：最急，排在先辦這幾件前面
        openPrep()
        let top: XCUIElement = see("check-late-c2")
        pause()
        shot("過期-準備")
        XCTAssertTrue(placed(top.frame), "準備最上層沒有畫出過期要再查那一條")
        let next: XCUIElement = byId("check-next")
        if next.exists && placed(next.frame) {
            XCTAssertLessThan(top.frame.minY, next.frame.minY, "過期要再查的要排在先辦這幾件前面")
        }
        openGuide("行李箱")
        let late: XCUIElement = see("check-late-c2")
        pause()
        shot("過期-行李箱")
        XCTAssertTrue(placed(late.frame), "過期要再查那一條沒有畫出來")
        XCTAssertTrue(anyElements(containing: "再查一次").firstMatch.exists, "過期那一條沒有寫再查一次")
        openTab("today")
        pause()
        shot("過期-今日")
    }

    func test31須知按天() {
        openScene("seoul-book")
        // 準備的「當地須知」那一列；回程那一段搬出去自己一頁，這裡只剩在當地、按天
        openGuide("須知")
        pause()
        XCTAssertFalse(app.buttons.matching(named("回程")).firstMatch.exists, "回程搬到自己一頁了，當地須知不該還有這一段")
        tapButton("按天")
        pause()
        shot("須知-按天")
        // 整趟一路列下去，不用再選第幾天：第 2 天的景福宮捲得到
        bring("note-row-p0")
        pause()
        shot("須知-按天-第2天")
        drag(0.75, 0.3)
        shot("須知-按天-往下捲")
    }

    /* ---------- 大字 ---------- */

    func test34大字的檢查這趟() {
        openScene(
            "seoul-book", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        checkShots("大字-行李箱", 3)
    }
}
