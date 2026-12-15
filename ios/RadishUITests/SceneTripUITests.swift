import XCTest

/// 場景測試：這趟頁的版面（大字、這天休館、點分頁換天、旅途中打開就是今天）。歸 P1a。
/// 2026-12-15 從 SceneUITests.swift 拆出來，測試內容一字沒改。找、捲、點在 SceneShared.swift
final class SceneTripUITests: SceneUITestCase {
    /* ---------- 這趟：一次看一天，點分頁換天（2026-12-10 起拿掉一路滑） ---------- */

    /// 現在標到第幾天。都沒標到是 nil
    private func selectedDay(_ days: Int) -> Int? {
        for d in 1...days where byId("day-tab-\(d)").isSelected {
            return d
        }
        return nil
    }

    func test42這趟點分頁換天() {
        openScene("plan")
        see("open-map")
        see("day-head-1")
        pause(2)
        shot("最上面-地圖與天數分頁")
        XCTAssertFalse(byId("talk-input").exists, "這趟分頁最下面不該再有講的那一列")
        XCTAssertLessThan(byId("open-map").frame.maxY, byId("day-tab-1").frame.maxY, "地圖要在天數分頁上面")
        XCTAssertEqual(selectedDay(5), 1, "一打開要標第 1 天")
        XCTAssertFalse(byId("day-head-2").exists, "一次只看一天，第 2 天不該排在下面")
        // 點分頁：換成那一天，其他天不在頁面上
        byId("day-tab-4").tap()
        pause(2)
        shot("點了第4天")
        XCTAssertEqual(selectedDay(5), 4, "點了第 4 天，分頁沒有標到第 4 天")
        XCTAssertTrue(see("day-head-4").exists, "點了第 4 天，沒看到第 4 天")
        XCTAssertFalse(byId("day-head-1").exists, "點了第 4 天，第 1 天還在")
        // 分頁列把第 4 天捲到中間，第 1 天可能在畫面左邊外面：先往右滑分頁列
        let first: XCUIElement = byId("day-tab-1")
        for _ in 0..<3 where !(placed(first.frame) && first.frame.minX >= 0 && first.isHittable) {
            byId("day-tab-4").swipeRight()
            pause()
        }
        first.tap()
        pause(2)
        shot("點回第1天")
        XCTAssertEqual(selectedDay(5), 1, "點了第 1 天，分頁沒有標回第 1 天")
        XCTAssertTrue(see("day-head-1").exists, "點回第 1 天，沒看到第 1 天")
    }

    func test43旅途中打開就是今天() {
        openScene("trip")
        see("next-pull")
        pause(2)
        shot("旅途中-打開就是今天")
        XCTAssertEqual(selectedDay(8), 2, "旅途中第 2 天打開，分頁要標第 2 天")
        let head: CGFloat = see("day-head-2").frame.minY
        XCTAssertGreaterThan(byId("next-pull").frame.minY, head, "下一站要接在今天那一行下面")
        // 點地圖開這一天的路線
        byId("open-map").tap()
        see("route-total")
        pause()
        shot("旅途中-點地圖開今天的路線")
    }

    /* ---------- 核對過的資料：這天休館 ---------- */

    func test25這天休館() {
        openScene("closed")
        tapId("day-tab-2")
        see("day-closed-2")
        bring("day-closed-2")
        pause()
        shot("這天休館-這趟")
        tapId("stop-row-p0")
        see("stop-show")
        pause()
        shot("這天休館-一站")
        see("stop-closed")
        bring("stop-open")
        shot("這天休館-一站-開放")
    }

    /* ---------- 大字 ---------- */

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
