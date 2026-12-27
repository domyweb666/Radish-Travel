import XCTest

/// UI 測試的共用底座：開 app、找元件、截圖。
///
/// 這台開發機是 Windows，沒有模擬器。畫面的機器自審靠這個：GitHub Actions 的 macOS 機器
/// 開模擬器跑這些測試，每個畫面截一張圖，下載回來看。
/// 截圖兩份：寫成 PNG 到環境變數 RADISH_SCREENSHOT_DIR 指的資料夾（xcodebuild 用
/// TEST_RUNNER_RADISH_SCREENSHOT_DIR 傳進來），也附進 .xcresult。
///
/// app 收到啟動參數 -uitest-reset 時會先刪掉存檔，從空白開始。
class RadishUITestCase: XCTestCase {
    var app: XCUIApplication!
    private var shotIndex = 0
    private var shotDir: URL?
    /// 正在截「失敗現場」。截圖自己出錯時不要再截一次。
    private var isShootingFailure = false

    /// 任何一個檢查沒過，先截一張「失敗現場」再照常記錄，看圖就知道當時畫面停在哪。
    override func record(_ issue: XCTIssue) {
        if !isShootingFailure {
            isShootingFailure = true
            shot("失敗現場")
            isShootingFailure = false
        }
        super.record(issue)
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        if let dir = ProcessInfo.processInfo.environment["RADISH_SCREENSHOT_DIR"], !dir.isEmpty {
            let url = URL(fileURLWithPath: dir, isDirectory: true)
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            shotDir = url
        }
        // 萬一跳出系統對話框（通知、定位），按同意讓流程走下去
        addUIInterruptionMonitor(withDescription: "系統對話框") { alert in
            for title in ["允許", "使用 App 期間允許", "Allow", "Allow While Using App", "好", "OK"]
            where alert.buttons[title].exists {
                alert.buttons[title].tap()
                return true
            }
            return false
        }
    }

    /// 開 app。reset 為 true 時從空白開始；重開看資料還在不在時傳 false。
    /// toTrip 傳 false 就不先切到「這趟」，停在 app 自己打開的那個分頁（測第一次打開在哪用）
    /// longNotice：提示條停 30 秒，慢的雲端機器才按得到「復原」。要測提示條自己收掉就傳 false，照正式的 8 秒
    func launch(reset: Bool = true, _ extra: [String] = [], toTrip: Bool = true, longNotice: Bool = true) {
        let base: [String] = (reset ? ["-uitest-reset"] : []) + ["-uitest"]
        app.launchArguments = base + (longNotice ? ["-uitest-notice-long"] : []) + extra
        app.launch()
        if !toTrip { return }
        // 2026-12-10 起 app 打開在「今日」（沒有這趟時在「這趟」）。原本的測試都從「這趟」開始，先切過去
        let trip = tabButton("trip")
        if trip.waitForExistence(timeout: 40), trip.isHittable, !trip.isSelected {
            trip.tap()
            _ = waitUntil(timeout: 5) { trip.isSelected }
        }
    }

    /// 截圖檔名的開頭。流水號每條測試都從 1 開始，一個類別有很多條短測試時蓋掉這個，檔名才不會互蓋。
    var shotPrefix: String {
        String(describing: type(of: self)).replacingOccurrences(of: "UITests", with: "")
    }

    /// 截一張圖。檔名前面自動加流水號，照走的順序排。
    func shot(_ name: String) {
        shotIndex += 1
        let fileName = String(format: "%@-%02d-%@", shotPrefix, shotIndex, name)
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = fileName
        attachment.lifetime = .keepAlways
        add(attachment)
        guard let shotDir else { return }
        do {
            let url = shotDir.appendingPathComponent(fileName + ".png")
            try screenshot.pngRepresentation.write(to: url)
        } catch {
            XCTFail("截圖寫不進 \(shotDir.path)：\(error)")
        }
    }
}

// MARK: 等待與尋找

extension RadishUITestCase {
    /// 等到條件成立，沒等到回 false。每隔一小段重看一次，不是固定睡幾秒。
    /// 至少問兩次：慢的雲端機器上，半頁正在收的時候問一次就要 15 到 26 秒，答的還是剛開始問那一刻的樣子，
    /// 只問一次就過了期限，會把已經收好的半頁誤判成沒收（2026-12-24，StopMenu test04 三次都這樣紅）
    @discardableResult
    func waitUntil(timeout: TimeInterval = 10, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        var asked: Int = 0
        while true {
            if condition() { return true }
            asked += 1
            if asked >= 2 && Date() >= deadline { return false }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
    }

    /// 用 identifier 找元素，不管它是哪一種元件。
    func idQuery(_ identifier: String) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(identifier: identifier)
    }

    /// label 含某段字的元素，不管哪一種元件（合併成一個元素的列、卡片用這個找）。
    func anyElements(containing part: String) -> XCUIElementQuery {
        let predicate = NSPredicate(format: "label CONTAINS %@", part)
        return app.descendants(matching: .any).matching(predicate)
    }

    /// label 或 identifier 剛好是這個字。
    func named(_ text: String) -> NSPredicate {
        NSPredicate(format: "label == %@ OR identifier == %@", text, text)
    }

    /// 查詢結果裡現在真的在畫面上、點得到的那一個。被表單蓋住的不算。
    func visibleElement(in query: XCUIElementQuery) -> XCUIElement? {
        query.allElementsBoundByIndex.first { element in
            guard element.exists else { return false }
            // 表單還在長出來的那一瞬間，元素的 frame 是空的；這時問 isHittable 會記一條失敗。
            let frame = element.frame
            guard !frame.isEmpty, frame.minX.isFinite, frame.minY.isFinite else { return false }
            return element.isHittable
        }
    }

    /// 等查詢裡有一個元素真的出現在畫面上，沒等到就 fail。
    @discardableResult
    func requireVisible(
        _ query: XCUIElementQuery, _ what: String, timeout: TimeInterval = 15,
        file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIElement {
        var found: XCUIElement?
        let isSeen = waitUntil(timeout: timeout) {
            found = visibleElement(in: query)
            return found != nil
        }
        XCTAssertTrue(isSeen, "畫面上沒看到\(what)", file: file, line: line)
        return found ?? query.firstMatch
    }

    /// 等含某段字的東西出現在畫面上。
    @discardableResult
    func seeText(
        _ part: String, timeout: TimeInterval = 15, file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIElement {
        requireVisible(
            anyElements(containing: part), "「\(part)」", timeout: timeout, file: file, line: line)
    }

    /// 畫面上現在有沒有含這段字的東西（不等、不 fail）。
    func hasText(_ part: String) -> Bool {
        visibleElement(in: anyElements(containing: part)) != nil
    }

    /// 點畫面上看得到的那顆按鈕（label 或 identifier 剛好是這個字）。
    func tapButton(
        _ label: String, timeout: TimeInterval = 15, file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let query = app.buttons.matching(named(label))
        requireVisible(query, "按鈕「\(label)」", timeout: timeout, file: file, line: line).tap()
    }

    /// 點 label 含某段字的按鈕。
    func tapButton(
        containing part: String, timeout: TimeInterval = 15, file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let predicate = NSPredicate(format: "label CONTAINS %@", part)
        let query = app.buttons.matching(predicate)
        requireVisible(query, "含「\(part)」的按鈕", timeout: timeout, file: file, line: line).tap()
    }

    /// 分頁列那一格的名字：today 今日、trip 這趟、guide 準備、ask 問 AI 旅程、me 我。
    /// 分頁列是系統 TabView（2026-12-09 起），系統分頁按鈕設不了 identifier，用名字找。
    /// 2026-12-24 介面重新規劃片 1：「旅程須知」改叫「準備」，代號 guide 沒換（Nav.swift 的 TabKey）
    func tabLabel(_ key: String) -> String {
        switch key {
        case "today": return "今日"
        case "trip": return "這趟"
        case "guide": return "準備"
        case "ask": return "問 AI 旅程"
        case "me": return "我"
        default: return key
        }
    }

    /// 「我」分頁裡的「我的旅行」那一列（2026-12-10 起旅行清單從分頁列搬到這裡；2026-12-15 起下次再來自己一列）
    func openTrips(file: StaticString = #filePath, line: UInt = #line) {
        openTab("me", file: file, line: line)
        let row = app.descendants(matching: .any).matching(identifier: "me-row-trips")
        // 「我的旅行」在最上面；這個分頁之前捲下去過的話先捲回來
        // 看到了就停。寫成 for … where 的話，看到之後還會把剩下的次數問完
        for _ in 0..<6 {
            if visibleElement(in: row) != nil { break }
            scrollUp()
        }
        requireVisible(row, "我的旅行那一列", timeout: 10, file: file, line: line).tap()
    }

    // openGuide（準備分頁點某一列進去）2026-12-24 搬到 SceneShared.swift：四段切換拿掉了，
    // 改成捲到那一列再點，要用那邊的 bring、tapId。每個測試類別都繼承 SceneUITestCase，呼叫的地方不用改

    /// 系統分頁列上的那一格
    func tabButton(_ key: String) -> XCUIElement {
        app.tabBars.buttons.matching(named(tabLabel(key))).firstMatch
    }

    /// 等分頁列出來（app 開好了）。沒等到就 fail
    func seeTabBar(
        timeout: TimeInterval = 15, file: StaticString = #filePath, line: UInt = #line
    ) {
        let ok = tabButton("trip").waitForExistence(timeout: timeout)
        XCTAssertTrue(ok, "沒看到分頁列的「這趟」", file: file, line: line)
    }

    /// 分頁列的上緣。內容（不在半頁裡的）要在這上面才點得到。沒有分頁列回 nil。
    /// 開一趟有一條釘在分頁列上方（start-bar：還沒填、幫我排），它也會蓋住內容：畫面上有它就回它的上緣。提示條一樣
    func tabBarTop() -> CGFloat? {
        guard let bar = systemTabBarTop() else { return nil }
        // 兩個一起問，只抓一次畫面
        return min(bar, topEdge(of: ["notice-bar", "start-bar"]) ?? bar)
    }

    /// 提示條的上緣，沒有提示條回 nil。被它蓋住的東西點下去會點到提示條
    func noticeTop() -> CGFloat? {
        return topEdge(of: ["notice-bar"])
    }

    /// 這幾個識別碼裡最高的那個上緣，都不在回 nil。
    /// 這些東西多半不在畫面上。用 firstMatch 問不在的東西，雲端機器平均要 2 到 6 秒，最久 32.9 秒（超過 30 秒直接判失敗）；
    /// 整批抓平均不到 2 秒，所以這裡用 allElementsBoundByIndex（2026-12-24 照紀錄量的）
    func topEdge(of identifiers: [String]) -> CGFloat? {
        let rules: [NSPredicate] = identifiers.map { NSPredicate(format: "identifier == %@", $0) }
        let rule = NSCompoundPredicate(orPredicateWithSubpredicates: rules)
        let query: XCUIElementQuery = app.descendants(matching: .any).matching(rule)
        var top: CGFloat?
        for element in query.allElementsBoundByIndex {
            // 抓完之後可能剛好收掉了：先問在不在、再讀位置，中間還是會收掉，讀不到就直接判失敗。
            // snapshot 一次抓完，不在是丟錯，跳過這一個就好
            guard let frame: CGRect = try? element.snapshot().frame else { continue }
            guard !frame.isEmpty, frame.minY.isFinite else { continue }
            top = min(top ?? frame.minY, frame.minY)
        }
        return top
    }

    /// 鍵盤的上緣，鍵盤沒開回 nil。整批抓的原因同 topEdge
    func keyboardTop() -> CGFloat? {
        guard let keyboard = app.keyboards.allElementsBoundByIndex.first, keyboard.exists else { return nil }
        let frame: CGRect = keyboard.frame
        guard !frame.isEmpty, frame.minY.isFinite else { return nil }
        return frame.minY
    }

    /// 系統分頁列自己的上緣，不管上面有沒有釘東西
    func systemTabBarTop() -> CGFloat? {
        let bar = app.tabBars.firstMatch
        guard bar.exists else { return nil }
        let frame = bar.frame
        guard !frame.isEmpty, frame.minY.isFinite else { return nil }
        return frame.minY
    }

    /// 分頁列有沒有露在鍵盤上面。系統分頁列在鍵盤出來時被鍵盤蓋住（不會被推上來蓋住輸入框），露出來才算錯
    func tabBarAboveKeyboard() -> Bool {
        guard let top = systemTabBarTop() else { return false }
        guard let keyboard = keyboardTop() else { return true }
        return top < keyboard - 1
    }

    /// 點底部分頁列的那一格：today、trip、guide、ask、me。
    func openTab(
        _ key: String, timeout: TimeInterval = 15, file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let query = app.tabBars.buttons.matching(named(tabLabel(key)))
        let tab = requireVisible(query, "分頁列的 \(key)", timeout: timeout, file: file, line: line)
        tab.tap()
        var isSelected = waitUntil(timeout: 5) { tab.isSelected }
        if !isSelected {
            // 模擬器很慢的時候，點一下會被當成按住，頁面沒換。再點一次。
            tab.tap()
            isSelected = waitUntil(timeout: 5) { tab.isSelected }
        }
        XCTAssertTrue(isSelected, "點了分頁列的 \(key)，它沒有變成選中", file: file, line: line)
    }

    /// 推進頁左上角的系統返回。
    func goBack(file: StaticString = #filePath, line: UInt = #line) {
        let query = app.navigationBars.buttons
        requireVisible(query, "左上角的返回", timeout: 10, file: file, line: line).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1))
    }
}

// MARK: 手勢與輸入

extension RadishUITestCase {
    private func drag(fromY: CGFloat, toY: CGFloat) {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: fromY))
        let target = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: toY))
        from.press(
            forDuration: 0.05, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// 把現在這頁往下捲大約半個螢幕。慢慢拖、放開前停一下，不會滑過頭漏掉中間的內容。
    func scrollDown() {
        drag(fromY: 0.72, toY: 0.28)
    }

    /// 往回捲同樣的距離。
    func scrollUp() {
        drag(fromY: 0.28, toY: 0.72)
    }

    /// 往下捲幾次，每捲一次截一張。
    func scrollShots(_ name: String, count: Int) {
        for index in 1...count {
            scrollDown()
            shot("\(name)-往下捲\(index)")
        }
    }

    /// 一直往下捲到某個元素出現在畫面上。
    @discardableResult
    func scrollToSee(
        _ query: XCUIElementQuery, _ what: String, maxDrags: Int = 8,
        file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIElement {
        // 看到了就停。原本寫成 for … where，看到之後還會把剩下的次數問完，一次白花 7 秒以上
        var seenAt: CGRect?
        for _ in 0..<maxDrags {
            if let hit = visibleElement(in: query) {
                seenAt = hit.frame
                break
            }
            scrollDown()
        }
        let element = requireVisible(query, what, timeout: 5, file: file, line: line)
        // 原本多問的那幾次順便等到了動畫停。現在改成明確地等：位置跟上一次看的一樣才算停，最多等 3 秒
        if var last = seenAt {
            waitUntil(timeout: 3) {
                guard element.exists else { return false }
                let now: CGRect = element.frame
                let isStill: Bool = now == last
                last = now
                return isStill
            }
        }
        return element
    }

    /// 往下捲到看得到那顆按鈕再點。
    func scrollAndTap(
        _ label: String, maxDrags: Int = 8, file: StaticString = #filePath, line: UInt = #line
    ) {
        let query = app.buttons.matching(named(label))
        scrollToSee(query, "按鈕「\(label)」", maxDrags: maxDrags, file: file, line: line).tap()
    }
}
