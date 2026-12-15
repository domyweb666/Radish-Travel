import XCTest

/// 場景測試：旅程須知（花費打字、檢查這趟的要先訂和 K-ETA、須知按天、大字、旅途中標訂好了）。歸 P7。
/// 2026-12-15 從 SceneUITests.swift 拆出來，測試內容一字沒改。找、捲、點在 SceneShared.swift
final class SceneCheckUITests: SceneUITestCase {
    /// 旅程須知分頁的檢查這趟，一頁一頁截
    private func checkShots(_ title: String, _ count: Int) {
        openGuide("檢查這趟")
        pause()
        shot(title)
        for index in 1...count {
            drag(0.75, 0.3)
            shot(title + "-往下捲\(index)")
        }
    }

    /* ---------- 鍵盤出來時，分頁列不蓋輸入框 ---------- */

    func test22花費打字() {
        openScene("trip")
        toTop()
        see("open-more").tap()
        tapId("more-cost", inSheet: true)
        typeAndCheck("spend-krw", "12000", "花費-鍵盤出來")
    }

    /* ---------- 檢查這趟、須知 ---------- */

    func test29檢查這趟要先訂的() {
        openScene("book")
        checkShots("檢查這趟-要先訂的", 5)
        bring("check-c2")
        pause()
        shot("檢查這趟-KETA在期限內")
    }

    /// 改版研究 5-7（R02、R11）：旅途中出發前的事收成一行；左邊圓圈只管標訂好了，跳可以復原的提示條，
    /// 提示條還在時那站留在原位、訂票那段還在；右邊站名進那一站
    func test44旅途中檢查這趟_圓圈標訂好了可以復原() {
        openScene("book-trip")
        openGuide("檢查這趟")
        pause()
        shot("旅途中-檢查這趟")
        // 出發前的事收成一行，不攤開、不寫做了幾件
        let fold: XCUIElement = bring("check-before-fold")
        XCTAssertTrue(fold.label.contains("要辦的"), "旅途中出發前的事沒有收成一行：\(fold.label)")
        XCTAssertFalse(fold.label.contains("／"), "收起來的那一行不該有計數")
        XCTAssertFalse(byId("check-c1").exists, "旅途中入境卡還攤著")

        // 點圓圈：標訂好了，提示條可以復原
        let mark: XCUIElement = bring("book-mark-p6")
        XCTAssertEqual(mark.value as? String, "還沒標訂好")
        mark.tap()
        pause()
        seeText("標成訂好了")
        XCTAssertEqual(byId("book-mark-p6").value as? String, "已標訂好", "點了圓圈沒有標起來")
        XCTAssertTrue(byId("book-open-p6").exists, "提示條還在，訂票那段不該立刻收掉")
        shot("旅途中-檢查這趟-標訂好了")
        see("notice-undo").tap()
        pause()
        XCTAssertEqual(byId("book-mark-p6").value as? String, "還沒標訂好", "按了復原沒有退回還沒標訂好")
        shot("旅途中-檢查這趟-復原之後")

        // 展開出發前的事
        tapId("check-before-fold")
        see("check-c1")
        pause()
        shot("旅途中-檢查這趟-展開出發前的事")

        // 點站名進那一站，不會標成訂好了
        tapId("book-stop-p6")
        see("stop-show")
        pause()
        shot("旅途中-檢查這趟-點站名進那一站")
    }

    func test30期限後的KETA與塔不開() {
        openScene("late")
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
        shot("期限後-N首爾塔-開放")
        goBack()
        openGuide("檢查這趟")
        pause()
        bring("check-c2")
        pause()
        shot("檢查這趟-KETA期限後")
    }

    func test31須知按天() {
        openScene("book")
        openGuide("須知")
        pause()
        tapButton("按天")
        tapId("day-tab-2")
        pause()
        shot("須知-按天")
        drag(0.75, 0.3)
        shot("須知-按天-往下捲")
    }

    /* ---------- 大字 ---------- */

    func test34大字的檢查這趟() {
        openScene(
            "book", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        checkShots("大字-檢查這趟", 3)
    }
}
