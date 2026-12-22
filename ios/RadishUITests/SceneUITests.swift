import XCTest

/// 一個畫面一條短測試：用場景（Radish/App/UITestScenes.swift）直接開到那個狀態，截圖就結束，互相不依賴。
/// 主流程在 FlowUITests；這裡補它走不到的畫面。找元件一律用識別碼的 firstMatch，比用字找快。
/// 2026-12-15 拆成八個檔（各包改自己的）：這趟 SceneTripUITests、下一站 SceneTodayUITests、改行程的半頁 SceneMoveUITests、
/// 一站 SceneStopUITests、開一趟 SceneStartUITests、問 AI SceneAskUITests、旅程須知 SceneCheckUITests，
/// 這個檔留外殼和「我」（歸 P8）；「我」2026-12-15 拆成短清單，金鑰在「AI 和資料」、連電腦在「開發測試用」、旅遊類型在「平常的我」。共用的找、捲、點在 SceneShared.swift，測試內容一字沒改；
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
        XCTAssertFalse(byId("basket-card-uitest").exists, "去過的那一趟不該還列在我的旅行")
        goBack()
        tapId("me-row-world")
        see("world-line")
        pause()
        shot("去過的地方")
        tapId("world-trip-uitest")
        see("album-share")
        pause()
        shot("去過的那一趟")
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

    /* ---------- 2026-12-10 改版第二批：去過的地方、成就、旅遊類型 ---------- */

    func test45去過的地方成就和旅遊類型() {
        openScene("trips")
        openTab("me")
        scrollToSee(idQuery("me-row-world"), "去過的地方那一列").tap()
        see("world-line")
        pause()
        shot("去過的地方")
        goBack()
        scrollToSee(idQuery("me-row-achievements"), "成就那一列").tap()
        see("achievements-line")
        pause()
        shot("成就")
        goBack()
        tapId("me-row-usual")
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
        openScene("trips")
        openTab("me")
        see("me-row-trips")
        see("me-row-usual")
        see("me-row-data")
        see("me-version")
        XCTAssertFalse(byId("me-row-claude").exists, "金鑰收進 AI 和資料，不該還在最上層")
        XCTAssertFalse(byId("me-row-stay").exists, "住宿偏好收進平常的我，不該還在最上層")
        pause()
        shot("我")
        tapId("me-row-usual")
        see("me-kind-solo")
        pause()
        shot("平常的我")
        drag(0.68, 0.22)
        shot("平常的我-往下捲")
        goBack()
        tapId("me-row-data")
        see("me-row-claude")
        XCTAssertFalse(byId("me-row-bridge").exists, "連電腦那一列收進開發測試用")
        pause()
        shot("AI和資料")
        goBack()
        if has("me-row-later", 2) {
            tapId("me-row-later")
            pause()
            shot("下次再來")
        }
    }
}
