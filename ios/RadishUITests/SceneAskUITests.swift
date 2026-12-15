import XCTest

/// 場景測試：問 AI 旅程（沒網路、句數用完、沒回好、改了行程、第一次同意、打字）和路線半頁請 AI 提改法。歸 P6。
/// 2026-12-15 從 SceneUITests.swift 拆出來，測試內容一字沒改。找、捲、點在 SceneShared.swift
final class SceneAskUITests: SceneUITestCase {
    /* ---------- 跟 AI 講 ---------- */

    /// 跟 AI 講只在問 AI 分頁（QC-0013 #95）：這趟分頁和一站頁最下面都沒有講的那一列了。
    /// 問 AI 分頁送出後不升半頁，回覆、復原、再送一次、同意都接在對話裡
    private func openAsk() {
        XCTAssertFalse(byId("talk-input").exists, "這趟分頁最下面不該再有講的那一列")
        openTab("ask")
        see("chat-input")
        pause()
    }

    func test08沒網路講一句() {
        openScene("plan", ["-uitest-dest", "bridge", "-uitest-agreed", "-uitest-offline"])
        openAsk()
        see("chat-hold")
        shot("沒網路")
        typeAndCheck("chat-input", "第二天多排一間咖啡廳", "沒網路-打了一句")
    }

    func test09句數用完() {
        openScene("quota", ["-uitest-dest", "endpoint", "-uitest-agreed"])
        openAsk()
        see("chat-hold")
        pause()
        shot("句數用完")
    }

    func test10沒回好() {
        openScene("plan", ["-uitest-dest", "endpoint", "-uitest-agreed", "-uitest-ai", "fail"])
        openAsk()
        see("chat-hint-1").tap()
        see("chat-retry")
        pause()
        shot("沒回好")
    }

    func test11AI改了行程的那一則() {
        openScene("plan", ["-uitest-dest", "key", "-uitest-agreed", "-uitest-ai", "ok"])
        openAsk()
        see("chat-hint-1").tap()
        let undo: XCUIElement = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "chat-undo-")).firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 15), "AI 改了行程，對話裡沒有復原")
        pause()
        shot("AI改了")
    }

    /// 三種送去的地方，說明裡的字不一樣
    private func consent(_ dest: String, _ title: String) {
        openScene("plan", ["-uitest-dest", dest, "-uitest-ai", "fail"])
        openAsk()
        see("chat-hint-1").tap()
        see("chat-consent-where")
        pause()
        shot(title)
    }

    func test12第一次同意電腦CLI() {
        consent("bridge", "同意-電腦CLI")
    }

    func test13第一次同意金鑰() {
        consent("key", "同意-金鑰")
    }

    func test14第一次同意後端() {
        consent("endpoint", "同意-後端")
    }

    /* ---------- 路線 ---------- */

    func test15路線這次會改與半頁提示條() {
        openScene("route")
        tapId("day-tab-2")
        pause()
        // 這天的地圖黏在上面，跟著標到的那一天換。點地圖開這一天的路線
        XCTAssertTrue(byId("day-tab-2").isSelected, "點了第 2 天，分頁沒有標到第 2 天")
        byId("open-map").tap()
        see("route-ask")
        pause(2)
        byId("route-ask").tap()
        see("route-apply")
        pause()
        shot("路線-這次會改")
        byId("route-apply").tap()
        // 半頁開著超過 0.8 秒，提示條才在半頁裡出現
        pause(2)
        shot("路線-照這樣改之後的提示條")
    }

    /* ---------- 鍵盤出來時，分頁列不蓋輸入框 ---------- */

    func test21問AI打字() {
        openScene("plan")
        openTab("ask")
        typeAndCheck("chat-input", "hello", "問AI-鍵盤出來")
    }
}
