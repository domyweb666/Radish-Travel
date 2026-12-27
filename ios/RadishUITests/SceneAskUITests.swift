import XCTest

/// 場景測試：問 AI 旅程（沒網路、句數用完、沒回好、改了行程、第一次同意、打字）和路線半頁請 AI 提改法。歸 P6。
/// 2026-12-15 從 SceneUITests.swift 拆出來。找、捲、點在 SceneShared.swift。test46、47 是 P6 加的（沒接 AI 的說法卡），test51 是 47 的首爾版
final class SceneAskUITests: SceneUITestCase {
    /* ---------- 跟 AI 講 ---------- */

    // 進問 AI 分頁的 openAsk() 在 SceneShared.swift。
    // 問 AI 分頁送出後不升半頁，回覆、復原、再送一次、同意都接在對話裡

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

    /* ---------- 深色大字 ---------- */

    private let bigDark: [String] = [
        "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
    ]

    /// 對話裡往下捲到點得到。bring 只避開分頁列，這裡還有講的那一列蓋在上面
    private func reach(_ id: String) -> XCUIElement {
        let element: XCUIElement = see(id)
        for _ in 0..<8 where !element.isHittable {
            drag(0.5, 0.3)
            pause(0.5)
        }
        return element
    }

    private func consentBig(_ dest: String, _ title: String) {
        openScene("plan", ["-uitest-dest", dest, "-uitest-ai", "fail"] + bigDark)
        openAsk()
        reach("chat-hint-1").tap()
        see("chat-consent-where")
        pause()
        shot("深色大字-" + title)
        let yes: XCUIElement = reach("chat-consent")
        pause()
        shot("深色大字-" + title + "-按鈕")
        XCTAssertTrue(yes.isHittable, "大字時「同意並送出」捲不到")
    }

    func test48深色大字_同意電腦CLI() {
        consentBig("bridge", "同意-電腦CLI")
    }

    func test49深色大字_同意後端() {
        consentBig("endpoint", "同意-後端")
    }

    func test50深色大字_句數用完() {
        openScene("quota", ["-uitest-dest", "endpoint", "-uitest-agreed"] + bigDark)
        openAsk()
        see("chat-hold")
        pause()
        shot("深色大字-句數用完")
    }

    /* ---------- 沒接 AI：說法卡都是手機做得成的（2026-12-15） ---------- */

    /// 出發前、沒接 AI：列的是手機做得成的幾句，點第一張，回的那則接在對話裡
    func test46沒接AI的說法卡() {
        openScene("plan")
        openAsk()
        see("chat-hint-0")
        pause()
        shot("沒接AI-說法卡")
        byId("chat-hint-0").tap()
        pause(2)
        shot("沒接AI-點了第一張")
    }

    /// 旅途中、沒接 AI：「附近還有什麼」那張不送成一句話，直接開附近半頁
    /// ready 是那張半頁裡一定有的東西
    private func nearbyCard(_ scene: String, _ title: String, ready: String) {
        openScene(scene)
        openAsk()
        see("chat-hint-0")
        let card: XCUIElement = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "附近還有什麼")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 15), "旅途中沒有「附近還有什麼」那張卡")
        pause()
        shot("\(title)-說法卡")
        if !card.isHittable {
            drag(0.4, 0.7)
            pause()
        }
        card.tap()
        // 附近半頁右上有「關閉」
        seeText("關閉")
        see(ready)
        pause()
        shot("\(title)-附近半頁")
    }

    /// 東京沒有資料包：半頁裡沒有手機算的，叫不到 AI 就講原因、附自己加一站（2026-12-26 起東京也有這張卡）
    func test47旅途中的附近卡開半頁() {
        nearbyCard("trip", "旅途中", ready: "nearby-ai-off")
        see("nearby-ai-own")
        XCTAssertFalse(isThere("nearby-origin"), "找不了，不該寫找 5 公里內的")
        XCTAssertFalse(isThere("nearby-pick-0"), "東京沒有手機算的")
    }

    /// 首爾：開的半頁上面是手機算的
    func test51首爾旅途中的附近卡開半頁() {
        nearbyCard("seoul-trip", "首爾旅途中", ready: "nearby-origin")
        see("nearby-pick-0")
    }

    /* ---------- 路線 ---------- */

    /// 「路上大約 75 分鐘」「原本大約 75 分鐘」裡的那個數字
    private func minutes(after word: String, in text: String) -> String {
        guard let r = text.range(of: word + " ") else { return "" }
        return String(text[r.upperBound...].prefix { (ch: Character) -> Bool in ch.isNumber })
    }

    /// 第 2 天有一段是 AI 估的：清單、地圖、改法的「原本」要是同一個數字
    func test15路線這次會改與半頁提示條() {
        openScene("route")
        tapId("day-tab-2")
        pause()
        // 這天的地圖是這天標題右邊那一顆（2026-12-24 片 5），點了開這一天的路線
        XCTAssertTrue(byId("day-tab-2").isSelected, "點了第 2 天，分頁沒有標到第 2 天")
        let list: String = minutes(after: "路上大約", in: see("day-total-2").label)
        XCTAssertFalse(list.isEmpty, "清單最下面沒有寫幾分鐘：\(byId("day-total-2").label)")
        openDayMap(2)
        XCTAssertEqual(minutes(after: "路上大約", in: byId("route-total").label), list, "地圖的合計跟清單不一樣")
        see("route-ask")
        pause(2)
        byId("route-ask").tap()
        see("route-apply")
        let saving: String = see("route-saving").label
        XCTAssertEqual(minutes(after: "原本大約", in: saving), list, "改法寫的原本跟清單不一樣：\(saving)")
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
