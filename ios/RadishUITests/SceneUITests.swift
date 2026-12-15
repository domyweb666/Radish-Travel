import XCTest

/// 一個畫面一條短測試：用場景（Radish/App/UITestScenes.swift）直接開到那個狀態，截圖就結束，互相不依賴。
/// 主流程在 FlowUITests；這裡補它走不到的畫面。找元件一律用識別碼的 firstMatch，比用字找快。
/// 2026-12-15 拆成八個檔（各包改自己的）：這趟 SceneTripUITests、下一站 SceneTodayUITests、改行程的半頁 SceneMoveUITests、
/// 一站 SceneStopUITests、開一趟 SceneStartUITests、問 AI SceneAskUITests、旅程須知 SceneCheckUITests，
/// 這個檔留外殼和「我」（歸 P8）。共用的找、捲、點在 SceneShared.swift，測試內容一字沒改；
/// 原本兩條 test44，「去過的地方」那條改名 test45
final class SceneUITests: SceneUITestCase {
    /* ---------- 旅行 ---------- */

    func test07旅行分頁與去過的那一趟() {
        openScene("trips")
        openTrips()
        see("trip-card-current")
        pause()
        shot("旅行-其他排好的")
        bring("basket-card-uitest")
        shot("旅行-往下捲")
        byId("basket-card-uitest").tap()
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
        tapId("me-row-claude")
        see("me-claude-input")
        pause()
        shot("金鑰頁")
    }

    func test17連電腦頁() {
        openScene("plan", ["-uitest-dest", "bridge"])
        openTab("me")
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
        scrollToSee(idQuery("me-kind-family"), "旅遊類型的親子遊").tap()
        seeText("「親子遊」那一套")
        pause()
        shot("換成親子遊")
    }
}
