import XCTest

/// 第一趟之前的旅行牌（.vibe/每個城市拉齊-施工規格.md 第 0 節）。牌在 Radish/TravelCard/，入口和存檔在 Components/TravelDoor.swift。
/// 自動跳出來要帶 -uitest-travel；別的測試沒帶，開一趟照舊從月曆開始。
/// 動畫要好幾秒，等的時間都放寬；牌還在飛的時候點不到，等到點得到才點
final class TravelCardUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "Travel-" + method
    }

    private let on: [String] = ["-uitest-travel"]
    /// 五題各選哪一張，照問的順序
    private let answers: [(q: String, pick: String)] = [
        (q: "who", pick: "friends"), (q: "why", pick: "eat"), (q: "food", pick: "street"),
        (q: "stay", pick: "cheap"), (q: "pace", pick: "slow"),
    ]

    /// 全螢幕那一張蓋住分頁列，不能用 tapId（它會照分頁列捲）
    private func press(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        requireVisible(idQuery(id), id, timeout: 30, file: file, line: line).tap()
    }

    private func pick(_ q: String, _ option: String, file: StaticString = #filePath, line: UInt = #line) {
        press("travel-pick-\(q)-\(option)", file: file, line: line)
    }

    private func toCard(file: StaticString = #filePath, line: UInt = #line) {
        press("travel-start", file: file, line: line)
        for a in answers { pick(a.q, a.pick, file: file, line: line) }
        press("travel-tag-noBeef", file: file, line: line)
        press("travel-finish", file: file, line: line)
        requireVisible(idQuery("travel-use"), "用這張開一趟", timeout: 30, file: file, line: line)
    }

    private func onStart(file: StaticString = #filePath, line: UInt = #line) {
        let closed: Bool = waitUntil(timeout: 20) { !self.isThere("travel-use") && !self.isThere("travel-start") }
        XCTAssertTrue(closed, "旅行牌沒有收掉", file: file, line: line)
        requireVisible(idQuery("travel-row"), "第一步上面那張小牌", timeout: 20, file: file, line: line)
    }

    func test01走完五題_小牌寫得出來_重開不再問() {
        launch(on, toTrip: false)
        toCard()
        see("travel-card")
        shot("旅行牌")
        press("travel-use")
        onStart()
        let label: String = byId("travel-row").label
        XCTAssertTrue(label.contains("跟朋友") && label.contains("吃到爽"), label)
        XCTAssertTrue(label.contains("不吃牛"), label)
        shot("開一趟-上面有小牌")
        // 等存檔寫好再重開
        pause(2)
        app.terminate()
        launch(reset: false, on, toTrip: false)
        onStart()
        XCTAssertTrue(byId("travel-row").label.contains("跟朋友"), "重開之後牌不見了")
    }

    func test02跳過_直接開一趟_不再跳出來() {
        launch(on, toTrip: false)
        press("travel-skip")
        onStart()
        XCTAssertTrue(byId("travel-row").label.contains("還沒做"), byId("travel-row").label)
        openTab("me")
        openTab("trip")
        pause(2)
        XCTAssertFalse(isThere("travel-start"), "跳過了，不該再自動跳出來")
        seeStartStep(1)
    }

    func test03設過的人不問_第二趟直接開() {
        openScene("start", on)
        onStart()
        seeStartStep(1)
        XCTAssertFalse(isThere("travel-start"))
    }

    func test04改一張() {
        launch(on, toTrip: false)
        toCard()
        press("travel-use")
        onStart()
        tapId("travel-row")
        press("travel-change-stay")
        pick("stay", "lux")
        press("travel-use")
        onStart()
        let changed: Bool = waitUntil(timeout: 10) { self.byId("travel-row").label.contains("五星") }
        XCTAssertTrue(changed, byId("travel-row").label)
        XCTAssertTrue(byId("travel-row").label.contains("跟朋友"), "只改住宿，其他要留著")
        shot("改了住宿")
    }

    func test05返回上一題() {
        launch(on, toTrip: false)
        press("travel-start")
        pick("who", "solo")
        requireVisible(idQuery("travel-pick-why-eat"), "第二題", timeout: 30)
        press("travel-back")
        requireVisible(idQuery("travel-pick-who-couple"), "回到第一題", timeout: 30)
        shot("回到第一題")
    }

    func test06減少動態效果也走得完() {
        launch(on + ["-UIAccessibilityReduceMotionEnabled", "YES"], toTrip: false)
        toCard()
        shot("減少動態效果-旅行牌")
        press("travel-use")
        onStart()
    }

    /// 正式版的預設：不帶 -uitest（也就不帶 -uitest-travel），第一次打開就要跳出來。只看，不往下走。
    /// 牌扇一直呼吸、背景一直轉的時候，雲端機器問一次畫面超過 30 秒（別條帶 -uitest 停著，不到 2 秒），
    /// 所以帶 -uitest-still 只停那些小動作。要不要跳出來（TravelGate）不看這個參數
    func test07正式版預設會跳() {
        app.launchArguments = ["-uitest-reset", "-uitest-still"]
        app.launch()
        requireVisible(idQuery("travel-start"), "第一次打開的旅行牌", timeout: 40)
    }

    /// 過敏四種旅行共用一份：在個人遊點的，換成親子遊還看得到
    func test09過敏換一種旅行還在() {
        openScene("start")
        openTab("me")
        tapId("me-row-usual")
        scrollToSee(idQuery("me-row-avoid"), "過敏和不吃的那一列").tap()
        tapId("me-allergy-蝦蟹", inSheet: true)
        tapId("me-done", inSheet: true)
        see("me-row-avoid")
        XCTAssertTrue(byId("me-row-avoid").label.contains("過敏 1 樣"), byId("me-row-avoid").label)
        drag(0.3, 0.8)
        tapId("me-kind-family")
        seeText("親子遊那一套")
        let row: XCUIElement = scrollToSee(idQuery("me-row-avoid"), "過敏和不吃的那一列")
        XCTAssertTrue(row.label.contains("過敏 1 樣"), row.label)
        shot("換成親子遊-過敏還在")
    }

    func test08平常的我也打得開() {
        openScene("start")
        openTab("me")
        tapId("me-row-usual")
        tapId("travel-row")
        let opened: Bool = waitUntil(timeout: 20) { self.isThere("travel-start") || self.isThere("travel-use") }
        XCTAssertTrue(opened, "平常的我點小牌沒有打開旅行牌")
    }
}
