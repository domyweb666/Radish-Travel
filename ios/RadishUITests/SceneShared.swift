import XCTest

/// 場景測試（Scene*UITests）共用的底座：截圖檔名，和找、捲、點、打字這幾個多個檔都用的函式。
/// 2026-12-15 打底從 SceneUITests.swift 拆出來，函式內容一字沒改，只拿掉 private。
/// 只有一個檔用的（例 openMove、fillWish）留在那個檔裡當 private。
///
/// 2026-12-24（介面重新規劃片 0）起每個測試類別都繼承這一層，Flow、FirstOpen、FormQC、StopQC、Errands
/// 原本各自一份的 byId、see、pause、drag、bring、tapId、bottomLimit 都拿掉了，用這裡的。
/// 下面的函式寫在 extension 裡，子類別不能蓋：自己的檔不要再寫同名的函式（參數不同也不要，呼叫時會分不出是哪一個），
/// 要不一樣的做法就另取名字寫一個 private 的（例 FlowUITests 的 tapSeen）。
/// 兩層底座（RadishUITestCase、SceneUITestCase）先不併，併起來是整檔搬動。
class SceneUITestCase: RadishUITestCase {
    /// 每條測試的檔名不一樣，流水號相同也不會互蓋。name 是 -[SceneTodayUITests test01給司機看與拔蘿蔔]，
    /// 截圖叫 Scene-01給司機看與拔蘿蔔-01-給司機看：前面照舊是 Scene-，跟拆檔前一樣
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "Scene-" + method
    }
}

/// 去過的地方那張地圖上，東京那顆蘿蔔的識別碼（world-radish-城市代號，代號是 RadishCore/City.swift 的 newCity 算的）。
/// 首爾那顆是 world-radish-seoul
let TOKYO_RADISH: String = "world-radish-jp-東京-36_140"

/// 開一趟表單要選的城市。東京沒有整理好的資料：第二步不問住哪一帶，開 app 要帶 -uitest-places 才搜得到
enum StartCity {
    case seoul, tokyo
}

extension SceneUITestCase {
    /* ---------- 找、捲、點 ---------- */

    /// 從空白開 app，停在那個場景。名字打錯 app 會直接停掉，訊息寫「沒有這個場景」。
    /// 平常用東京的（plan、trip、lock…，站的代號 tk-… 在 App/UITestScenes+Tokyo.swift）；
    /// 要看資料包才有的東西（休館、訂票頁、末班車、手機排的）用 seoul- 開頭的
    func openScene(_ scene: String, _ extra: [String] = []) {
        let args: [String] = ["-uitest-scene", scene] + extra
        launch(reset: true, args)
        seeTabBar(timeout: 40)
    }

    func byId(_ id: String) -> XCUIElement {
        return idQuery(id).firstMatch
    }

    /// 那個識別碼現在在不在（不等）。多半不在的東西用這個問，不要用 byId(…).exists：
    /// firstMatch 問不在的東西很慢，見 topEdge
    func isThere(_ id: String) -> Bool {
        return idQuery(id).count > 0
    }

    /// 等那個識別碼出現（不管有沒有被捲到畫面外）。
    /// 先停 1 秒再問（waitForExistence 本來也是等 1 秒才問第一次），讓換頁、換半頁的動畫先跑；
    /// 還沒出現的時候用 isThere 問：waitForExistence 用的是 firstMatch，問還不在的東西很慢，
    /// 換半頁時曾經連續三次超過 30 秒直接判失敗（2026-12-24，StopMenu test02）
    @discardableResult
    func see(
        _ id: String, timeout: TimeInterval = 15, file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIElement {
        pause()
        let found: Bool = waitUntil(timeout: timeout) { self.isThere(id) }
        if !found {
            // 圖上有、清單裡沒有的時候（Feel test13），留著當時的元件清單才查得到原因
            let tree: XCTAttachment = XCTAttachment(string: app.debugDescription)
            tree.name = "沒看到-\(id)"
            tree.lifetime = .keepAlways
            add(tree)
        }
        XCTAssertTrue(found, "沒看到識別碼 \(id)", file: file, line: line)
        return byId(id)
    }

    /// 讓動畫跑完
    func pause(_ seconds: TimeInterval = 1) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    /// 捲半個螢幕左右。起點放在中間，不會拖到最下面講的那一列
    func drag(_ from: CGFloat, _ to: CGFloat) {
        let a: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
        let b: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to))
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .default, thenHoldForDuration: 0.2)
    }

    /// 看得到、不會被蓋住的最下緣。半頁裡沒有分頁列，只看螢幕和鍵盤
    func bottomLimit(_ inSheet: Bool) -> CGFloat {
        var limit: CGFloat = app.frame.maxY - 34
        if !inSheet {
            if let top = tabBarTop() {
                limit = min(limit, top - 8)
            }
        } else if let top = noticeTop() {
            // 半頁裡的提示條也會蓋住下緣
            limit = min(limit, top - 8)
        }
        if let top = keyboardTop() {
            limit = min(limit, top - 8)
        }
        return limit
    }

    /// 位置讀得到。捲出畫面的輸入框，位置會是空的或無限大
    func placed(_ frame: CGRect) -> Bool {
        return !frame.isEmpty && !frame.isInfinite && frame.minY.isFinite && frame.maxY.isFinite
    }

    /// 捲回最上面：大標題（screen-title，Kit/Scaffold.swift 的 ScreenHeader）點得到為止。
    /// 每個分頁最上層都有這個標題（2026-12-24 以前拿這趟右上角的更多當記號）。
    /// 旅途中第 2 天起，打開這趟大約 0.4 秒後會自己把天數那一排捲到頂；按清單最後的下一天也會捲。之後要點頁頂的東西先叫這個
    func toTop() {
        for _ in 0..<10 {
            let title: XCUIElement = byId("screen-title")
            if title.exists {
                let box: CGRect = title.frame
                if placed(box) && box.minY >= 44 && title.isHittable { return }
            }
            drag(0.25, 0.8)
        }
    }

    /// 捲到整個看得到。在上面就往回捲，在下面就往下捲；捲不動了就停。
    /// 位置讀不到的（捲出畫面的輸入框）先往下找，找不到再往回找
    @discardableResult
    func bring(
        _ id: String, inSheet: Bool = false, file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIElement {
        let element: XCUIElement = see(id, file: file, line: line)
        // 超出螢幕下緣就一定要捲，不用再問被誰蓋住（bottomLimit 只會比這個更高）
        let screenBottom: CGFloat = app.frame.maxY - 34
        var lost: Int = 0
        for _ in 0..<16 {
            let before: CGRect = element.frame
            if !placed(before) {
                lost += 1
                if lost <= 5 {
                    drag(0.66, 0.3)
                } else {
                    drag(0.3, 0.62)
                }
                continue
            }
            // 狀態列底下那一條有遮底，藏在裡面的點不到
            if before.minY < 64 {
                drag(0.3, 0.62)
            } else if before.maxY > screenBottom || before.maxY > bottomLimit(inSheet) {
                drag(0.66, 0.3)
            } else {
                break
            }
            if element.frame == before { break }
        }
        return element
    }

    /// 識別碼可能掛在整格（小標加輸入框）上，先找真的輸入框
    func fieldById(_ id: String) -> XCUIElement {
        for query in [app.textFields, app.textViews] {
            let hits: XCUIElementQuery = query.matching(identifier: id)
            if hits.count > 0 { return hits.firstMatch }
        }
        return byId(id)
    }

    /// 捲到真的點得到的輸入框。捲過頭就一小步一小步往回捲
    func bringField(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        // 講的那一列釘在最下面，不用捲
        let pinned: Bool = id.hasSuffix("-input")
        // bring 自己會先 see，不用問兩遍
        if pinned {
            see(id, file: file, line: line)
        } else {
            bring(id, file: file, line: line)
        }
        for _ in 0..<10 {
            let field: XCUIElement = fieldById(id)
            let box: CGRect = field.frame
            if placed(box) && box.minY >= 64 {
                if !pinned && box.maxY > bottomLimit(false) {
                    drag(0.55, 0.4)
                    continue
                }
                if field.isHittable { return field }
            }
            drag(0.4, 0.55)
        }
        let last: XCUIElement = fieldById(id)
        let ok: Bool = placed(last.frame) && last.isHittable
        XCTAssertTrue(ok, "捲不到輸入框 \(id)", file: file, line: line)
        return last
    }

    /// 等打的字全部進到框裡。慢的機器上 typeText 回來時，字可能還沒打完；字真的掉了會停在這裡，寫出框裡剩什麼
    func waitTyped(_ id: String, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        var value: String?
        let done: Bool = waitUntil(timeout: 60) {
            value = self.fieldById(id).value as? String
            return value == text
        }
        let now: String = value ?? "讀不到"
        XCTAssertTrue(done, "\(id) 打了「\(text)」，框裡是「\(now)」", file: file, line: line)
    }

    /// 打開鍵盤，截圖，確認分頁列沒有露在鍵盤上面、輸入框整個在鍵盤上面
    func typeAndCheck(_ id: String, _ text: String, _ title: String) {
        let field: XCUIElement = bringField(id)
        field.tap()
        let keyboard: XCUIElement = app.keyboards.firstMatch
        let up: Bool = keyboard.waitForExistence(timeout: 8)
        XCTAssertTrue(up, "點了 \(id)，鍵盤沒有出來")
        field.typeText(text)
        pause()
        shot(title)
        XCTAssertFalse(tabBarAboveKeyboard(), "鍵盤出來了，分頁列還露在鍵盤上面")
        let box: CGRect = fieldById(id).frame
        if placed(box) {
            let keys: CGRect = keyboard.frame
            if placed(keys) {
                XCTAssertLessThanOrEqual(box.maxY, keys.minY + 1, "\(id) 被鍵盤蓋到")
            }
        }
    }

    func tapId(
        _ id: String, inSheet: Bool = false, file: StaticString = #filePath, line: UInt = #line
    ) {
        bring(id, inSheet: inSheet, file: file, line: line).tap()
    }

    /// 現在這趟還沒走完，按「開新的一趟」先跳出來問的那個框（「我」和我的旅行同一個）
    func seeNewTripAsk(file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let box: XCUIElement = app.alerts.firstMatch
        XCTAssertTrue(box.waitForExistence(timeout: 10), "現在這趟還沒走完，沒有先問", file: file, line: line)
        return box
    }

    /* ---------- 這趟分頁（2026-12-24 片 2 到 5：「更多」退場，復原在標題旁、只動一天的在調整這天、其餘在這趟的設定） ---------- */

    /// 用這趟標題右邊那顆「復原」（trip-undo，有得復原才出現）退回上一步，只能在這趟分頁最上層用：
    /// 人還在這趟的設定那一頁要先 goBack()。提示條的「復原」只留幾秒，CI 上看完畫面、截完圖常常就過了；
    /// 這一顆不會過時，跟提示條按的是同一個 store.undo()。
    /// 它在標題那一排，捲回頁頂就點得到，不用 tapId（bring 會當成它被狀態列那一條蓋住，白捲一次）
    func undoFromTitle(file: StaticString = #filePath, line: UInt = #line) {
        toTop()
        let button: XCUIElement = see("trip-undo", file: file, line: line)
        let ready: Bool = waitUntil(timeout: 8) { button.exists && self.placed(button.frame) && button.isHittable }
        XCTAssertTrue(ready, "這趟標題旁邊的復原點不到", file: file, line: line)
        button.tap()
        pause(0.6)
    }

    /// 天數那一排橫著滑一下（天數多、字放大時那一排可以左右滑）。toLeft 是手指往左滑（看後面的天）
    func slideDayTabs(toLeft: Bool) {
        let row: CGRect = byId("trip-pinned").frame
        guard placed(row) else { return }
        let y: CGFloat = row.midY
        let width: CGFloat = app.frame.width
        let origin: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
        let from: XCUICoordinate = origin.withOffset(CGVector(dx: width * (toLeft ? 0.75 : 0.25), dy: y))
        let to: XCUICoordinate = origin.withOffset(CGVector(dx: width * (toLeft ? 0.25 : 0.75), dy: y))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0.2)
        pause()
    }

    /// 天數那一排的某一格（day-tab-all、day-tab-N）：先上下捲到看得到，不在畫面左右裡面就橫著滑，再點
    func tapDayCell(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let tab: XCUIElement = bring(id, file: file, line: line)
        for round in 0..<8 {
            let box: CGRect = tab.frame
            if placed(box) && box.minX >= 0 && box.maxX <= app.frame.maxX && tab.isHittable { break }
            // 在右邊外面往左滑，在左邊外面往右滑；位置讀不到的先往左滑四次，再往右滑
            let toLeft: Bool = placed(box) ? box.maxX > app.frame.maxX : round < 4
            slideDayTabs(toLeft: toLeft)
        }
        tab.tap()
    }

    /// 這趟分頁：切到看第 day 天，等那天的標題（day-head-N）出來。
    /// 走開一趟表單剛排好的首爾會停在整趟，要點站、加一站、調整這天之前先叫這個。
    /// 點天數時那一排停在原位、整頁不捲（2026-12-25）；之前捲下去過的，要點頁頂的東西先 toTop()
    func showDay(_ day: Int, file: StaticString = #filePath, line: UInt = #line) {
        tapDayCell("day-tab-\(day)", file: file, line: line)
        see("day-head-\(day)", file: file, line: line)
        pause()
    }

    /// 這趟分頁：切到整趟（一天一列 all-day-N；剛排好那張卡 planned-card 只在這一格）
    func showAllDays(file: StaticString = #filePath, line: UInt = #line) {
        tapDayCell("day-tab-all", file: file, line: line)
        see("all-day-1", file: file, line: line)
        pause()
    }

    /// 這趟分頁：開第 day 天的調整這天半頁（day-adjust-N），等半頁出來（副標 day-sheet-when 一定在）。
    /// 現在看的不是那一天就先切過去。裡面的東西用 tapId(…, inSheet: true)：
    /// day-light、day-rain、day-swap-half、day-swap-day、day-replan、trip-shuffle，有哪幾列看那一天能做什麼。
    /// 已經回來、旅途中過去的天沒有 day-adjust-N
    func openDaySheet(_ day: Int, file: StaticString = #filePath, line: UInt = #line) {
        if !isThere("day-head-\(day)") {
            showDay(day, file: file, line: line)
        }
        tapId("day-adjust-\(day)", file: file, line: line)
        see("day-sheet-when", file: file, line: line)
        pause(0.6)
    }

    /// 這趟分頁：捲回頁頂，按標題右邊的這趟的設定（open-settings），等那一頁出來。
    /// 它是推進一頁、不是半頁：裡面的列（set-row-look、set-row-dates、set-row-ends、set-row-stay、set-row-people、set-row-style、
    /// set-share、set-paste、set-trips、set-archive）用 tapId 不帶 inSheet；回這趟用 goBack()
    func openTripSettings(file: StaticString = #filePath, line: UInt = #line) {
        toTop()
        let button: XCUIElement = see("open-settings", file: file, line: line)
        let ready: Bool = waitUntil(timeout: 8) { button.exists && self.placed(button.frame) && button.isHittable }
        XCTAssertTrue(ready, "這趟標題旁邊的這趟的設定點不到", file: file, line: line)
        let rule: NSPredicate = NSPredicate(format: "identifier == %@ AND label == %@", "screen-title", "這趟的設定")
        let titled: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        button.tap()
        // 模擬器很慢的時候，點一下會被當成按住，頁面沒推進去：那一顆還點得到就再點一次（跟 openGuide 同一個做法）
        if !titled.waitForExistence(timeout: 6), let again = visibleElement(in: idQuery("open-settings")) {
            again.tap()
        }
        let isIn: Bool = titled.waitForExistence(timeout: 10)
        XCTAssertTrue(isIn, "按了這趟的設定，沒有進到那一頁", file: file, line: line)
        pause(0.6)
    }

    /// 這趟分頁：按第 day 天清單下面的「在這天加一站」（day-add-N），等半頁的打字框（add-name）出來。
    /// 現在看的不是那一天就先切過去。打字框空著時下面有這趟的順路清單（pool-plan-<i>、pool-remove-<i>，有加過才有）
    func openAddSheet(_ day: Int, file: StaticString = #filePath, line: UInt = #line) {
        if !isThere("day-head-\(day)") {
            showDay(day, file: file, line: line)
        }
        tapId("day-add-\(day)", file: file, line: line)
        see("add-name", file: file, line: line)
        pause(0.6)
    }

    /// 這趟分頁：按第 day 天標題右邊的「地圖」（day-map-N），等這天的路線半頁出來（route-total）。
    /// 原本是點嵌在頁面上的地圖，片 5 收成這一顆。現在看的不是那一天就先切過去
    func openDayMap(_ day: Int, file: StaticString = #filePath, line: UInt = #line) {
        if !isThere("day-head-\(day)") {
            showDay(day, file: file, line: line)
        }
        tapId("day-map-\(day)", file: file, line: line)
        see("route-total", file: file, line: line)
        pause()
    }

    /// 切到問 AI 分頁，等輸入框出來。
    /// 跟 AI 講只在問 AI 分頁（QC-0013 #95）：這趟分頁和一站頁最下面都沒有講的那一列了，切過去之前先查一次
    func openAsk(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(isThere("talk-input"), "這趟分頁最下面不該再有講的那一列", file: file, line: line)
        openTab("ask", file: file, line: line)
        see("chat-input", file: file, line: line)
        pause()
    }

    /// 這趟分頁：點第 2 天，進景福宮那一站（stop-row-p0）的一站頁。不開 app，場景自己先開（seoul-checked）。
    /// 2026-12-24（介面重新規劃片 7）起認「進到一站頁了」用 stop-title（標題下面那幾行，去沒去過都有）：
    /// 原本認的給司機看（stop-show）去過的站不在同一個位置，認標題最穩
    func openPalace(file: StaticString = #filePath, line: UInt = #line) {
        tapId("day-tab-2", file: file, line: line)
        pause()
        tapId("stop-row-p0", file: file, line: line)
        see("stop-title", file: file, line: line)
        pause()
    }

    /* ---------- 一站頁（2026-12-24 片 7：還沒去的站收成一屏，其餘在第二層；鎖住、這站不去在右上角） ---------- */

    /// 一站頁第一屏最下面那一列（stop-detail「記一筆、照片、來源」）：點進第二層，等站名那一行（stop-detail-name）出來。
    /// 還沒去的站才有這一列，在這趟裡的記一筆、照片、來源、你貼的連結、小提醒、其他地圖、全年的開放、訂之前要知道的都在第二層；
    /// 給司機看和找路 2026-12-25 起都在第一屏，第二層沒有。去過的站、不在這趟裡的地方那些還在同一頁，不用叫這個。
    /// 回第一屏用 goBack()
    func openStopDetail(file: StaticString = #filePath, line: UInt = #line) {
        tapId("stop-detail", file: file, line: line)
        // 模擬器很慢的時候，點一下會被當成按住，頁面沒推進去：那一列還點得到就再點一次（跟 openGuide 同一個做法）
        if !byId("stop-detail-name").waitForExistence(timeout: 6), let again = visibleElement(in: idQuery("stop-detail")) {
            again.tap()
        }
        see("stop-detail-name", file: file, line: line)
        pause(0.6)
    }

    /// 一站頁右上角的「改」（stop-menu-open）：開改這一站半頁，等半頁出來（stop-menu-when 那一行一定在）。
    /// 裡面的東西用 tapId(…, inSheet: true)：stop-menu-swap、stop-menu-move、stop-menu-book、stop-menu-lock、stop-menu-drop。
    /// 它在導覽列上、不跟著內容捲，不用 tapId：bring 會當成它被狀態列那一條蓋住，白捲一次。
    /// 去過的站、已經回來的這趟沒有這顆
    func openStopMenu(file: StaticString = #filePath, line: UInt = #line) {
        let button: XCUIElement = see("stop-menu-open", file: file, line: line)
        let ready: Bool = waitUntil(timeout: 8) { button.exists && self.placed(button.frame) && button.isHittable }
        XCTAssertTrue(ready, "一站頁右上角的改這一站點不到", file: file, line: line)
        button.tap()
        see("stop-menu-when", file: file, line: line)
        pause(0.6)
    }

    /// 按半頁右上角的「關閉」，等它收掉：畫面上沒有「關閉」了才算（同一時間只會有一張半頁）
    func closeSheetAndWait(file: StaticString = #filePath, line: UInt = #line) {
        tapButton("關閉", file: file, line: line)
        let closed: Bool = waitUntil(timeout: 10) {
            self.visibleElement(in: self.app.buttons.matching(self.named("關閉"))) == nil
        }
        XCTAssertTrue(closed, "按了關閉，半頁沒有收掉", file: file, line: line)
        pause(0.6)
    }

    /* ---------- 準備分頁（2026-12-24 片 1：四段切換拿掉，一頁五列各推進一頁） ---------- */

    /// 切到準備分頁的最上層。已經在裡面某一頁的話，再點一次分頁會退回最上層（Nav.select）
    func openPrep(file: StaticString = #filePath, line: UInt = #line) {
        openTab("guide", file: file, line: line)
        // 有這趟才有這幾列；沒有這趟用 openTab("guide")
        see("prep-row-notes", file: file, line: line)
        pause(0.6)
    }

    /// 準備的哪一列、點進去那一頁的大標題。part 收短的名字（行李箱、須知、代購、花費）和「回程」，
    /// 也收列上寫的字、那一頁的標題、那一列的識別碼。對不上是 nil
    func prepPage(_ part: String) -> (row: String, title: String)? {
        switch part {
        case "行李箱", "prep-row-bag": return (row: "prep-row-bag", title: "行李箱")
        case "須知", "當地須知", "prep-row-notes": return (row: "prep-row-notes", title: "當地須知")
        case "代購", "prep-row-errands": return (row: "prep-row-errands", title: "代購")
        case "回程", "回程和退稅", "prep-row-back": return (row: "prep-row-back", title: "回程和退稅")
        case "花費", "prep-row-cost": return (row: "prep-row-cost", title: "花費")
        default: return nil
        }
    }

    /// 準備分頁點某一列進去，等那一頁的大標題出來。原本是切旅程須知上面的四段，呼叫的寫法照舊（openGuide("行李箱")）。
    /// 每次都先回準備最上層，連叫兩次不用自己返回。沒有這趟時一列都沒有
    func openGuide(_ part: String, file: StaticString = #filePath, line: UInt = #line) {
        guard let page = prepPage(part) else {
            XCTFail("準備沒有「\(part)」這一列", file: file, line: line)
            return
        }
        openPrep(file: file, line: line)
        let rule: NSPredicate = NSPredicate(format: "identifier == %@ AND label == %@", "screen-title", page.title)
        let titled: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        tapId(page.row, file: file, line: line)
        // 模擬器很慢的時候，點一下會被當成按住，頁面沒推進去：那一列還點得到就再點一次
        if !titled.waitForExistence(timeout: 6), let again = visibleElement(in: idQuery(page.row)) {
            again.tap()
        }
        let isIn: Bool = titled.waitForExistence(timeout: 10)
        XCTAssertTrue(isIn, "點了準備的 \(page.row)，沒有進到「\(page.title)」那一頁", file: file, line: line)
        pause(0.6)
    }

    /// 等一下，看那個識別碼在不在。不在不算錯
    func has(_ id: String, _ seconds: TimeInterval = 4) -> Bool {
        return byId(id).waitForExistence(timeout: seconds)
    }

    /* ---------- 只往下捲的點法（FlowUITests、FormQCUITests 原本各一份，一字沒改） ---------- */

    /// 畫面最下面那一層（分頁列、開一趟釘在下面的那一條）最上緣在哪
    func coverTop() -> CGFloat {
        var top = app.frame.maxY
        if let bar = tabBarTop() {
            top = min(top, bar)
        }
        return top
    }

    /// 只往下捲到看得到，被畫面最下面那一層蓋住就再往下捲，然後點。跟 tapId 差在不會往回捲、留的邊是 16。
    /// isHittable 只看元件中心在不在螢幕裡，不管有沒有被蓋住；直接點會點到上面那層。
    /// 只用在分頁頁面和推進頁上；半頁會蓋住分頁列，用 tapId
    func tapClear(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) {
        let element = scrollToSee(idQuery(identifier), "識別碼 \(identifier)", file: file, line: line)
        var tries = 0
        while element.frame.maxY > coverTop() - 16 && tries < 4 {
            scrollDown()
            tries += 1
        }
        element.tap()
    }

    /* ---------- 開一趟表單 ---------- */

    /// 今天往後第幾天的 'YYYY-MM-DD'（西元、模擬器當地時區，跟 app 的 todayISO 一樣）
    func dayISO(_ offset: Int) -> String {
        var cal: Calendar = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone.current
        let date: Date = cal.date(byAdding: .day, value: offset, to: Date()) ?? Date()
        let formatter: DateFormatter = DateFormatter()
        formatter.calendar = cal
        formatter.timeZone = TimeZone.current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// 月曆上點某一天，不在這個月就往後翻一頁（只往後；要往前翻的在 FormQCUITests 自己寫）。
    /// tap 不給就用 tapId（上下捲）；FlowUITests 傳 tapClear（只往下捲），它的截圖才會停在原本的位置
    func tapDay(
        _ iso: String, inSheet: Bool = false, tap: ((String) -> Void)? = nil,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        let id: String = "cal-\(iso)"
        if !has(id, 5) {
            if let tap {
                tap("cal-next")
            } else {
                tapId("cal-next", inSheet: inSheet, file: file, line: line)
            }
        }
        if let tap {
            tap(id)
        } else {
            tapId(id, inSheet: inSheet, file: file, line: line)
        }
    }

    /// 開一趟第一步選首爾：打開搜尋半頁，點最上面那一列（還沒打字才有）
    func pickSeoul(file: StaticString = #filePath, line: UInt = #line) {
        tapId("city-other", file: file, line: line)
        see("city-search", file: file, line: line)
        tapId("city-seoul", inSheet: true, file: file, line: line)
        let closed: Bool = waitUntil(timeout: 10) { !self.isThere("city-search") }
        XCTAssertTrue(closed, "點了首爾，搜尋的半頁沒有收掉", file: file, line: line)
        let city: String = see("city-other", file: file, line: line).label
        XCTAssertTrue(city.contains("首爾"), "選了首爾，去哪那一列沒有換：\(city)", file: file, line: line)
    }

    /// 開一趟第一步選東京：打開搜尋半頁，打字，點第一列。開 app 要帶 -uitest-places，沒帶搜不到。
    /// 選城市那幾頁自己的檢查在 AnyCityUITests 的 pickTokyo(shots:)，這裡只求選好
    func pickTokyoCity(file: StaticString = #filePath, line: UInt = #line) {
        tapId("city-other", file: file, line: line)
        see("city-search", file: file, line: line)
        fieldById("city-search").tap()
        XCTAssertTrue(
            app.keyboards.firstMatch.waitForExistence(timeout: 8), "點了搜尋框，鍵盤沒有出來", file: file, line: line)
        fieldById("city-search").typeText("東京")
        if !has("city-row-0", 5) {
            // 中文打不進去就改打英文
            fieldById("city-search").typeText("Tokyo")
        }
        see("city-row-0", file: file, line: line).tap()
        let closed: Bool = waitUntil(timeout: 10) { !self.isThere("city-search") }
        XCTAssertTrue(closed, "點了東京，搜尋的半頁沒有收掉", file: file, line: line)
        let city: String = see("city-other", file: file, line: line).label
        XCTAssertTrue(city.contains("東京"), "選了東京，去哪那一列沒有換：\(city)", file: file, line: line)
    }

    /// 城市沒有預選（2026-12-26 起），不選不能下一步。還沒選就選 city（沒給是首爾），選過的不動
    func pickCityIfNone(_ city: StartCity = .seoul, file: StaticString = #filePath, line: UInt = #line) {
        if see("city-other", file: file, line: line).label.contains("還沒選") {
            switch city {
            case .seoul: pickSeoul(file: file, line: line)
            case .tokyo: pickTokyoCity(file: file, line: line)
            }
        }
    }

    /// 開一趟：還沒選城市就先選 city（沒給是首爾），第一步點出發日（今天往後 from 天）、回來那天（往後 to 天），按下一步；第二步照順序點 picks 那幾格。
    /// 2026-12-24（介面重新規劃片 6）起開一趟拆成三步：toLast 是 true（預設）就再走到最後一步。
    /// 2026-12-26 起每個城市都是三步，第三步是跟誰去、特別想要什麼，兩樣都可以跳過；只是要排出一趟就接著叫 startGo()。
    /// toLast 傳 false 就停在第二步（要截第二步的圖、要在第二步查東西的用），之後自己叫 startNext(to: 3)。
    /// 不開 app、不截圖、不按幫我排：這三樣每條測試查的東西不一樣，留在各自的檔。
    /// picks 沒給就照城市：上午到、下午走、兩個人，首爾多選明洞那一帶（東京不問住哪一帶）。
    /// 自己先選好東京的（AnyCityUITests）picks 要自己給，少 base-C
    func fillStart(
        from: Int, to: Int, city: StartCity = .seoul, picks: [String]? = nil,
        toLast: Bool = true, tap: ((String) -> Void)? = nil, file: StaticString = #filePath, line: UInt = #line
    ) {
        pickCityIfNone(city, file: file, line: line)
        let usual: [String] =
            city == .seoul ? ["arrive-am", "leave-pm", "base-C", "people-2"] : ["arrive-am", "leave-pm", "people-2"]
        tapDay(dayISO(from), tap: tap, file: file, line: line)
        tapDay(dayISO(to), tap: tap, file: file, line: line)
        startNext(to: 2, file: file, line: line)
        for id in picks ?? usual {
            if let tap {
                tap(id)
            } else {
                tapId(id, file: file, line: line)
            }
        }
        if toLast {
            startNext(to: 3, file: file, line: line)
        }
    }

    /* ---------- 開一趟的三步（2026-12-24 片 6，外框在 Screens/StartSteps.swift） ---------- */

    /// 等開一趟走到第 step 步：最上面那排圓點的識別碼是 start-step-<第幾步>
    @discardableResult
    func seeStartStep(
        _ step: Int, timeout: TimeInterval = 15, file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIElement {
        return see("start-step-\(step)", timeout: timeout, file: file, line: line)
    }

    /// 點釘在下面那一條（start-bar）裡的東西：start-next、start-go、start-missing。
    /// 它不跟著內容捲，不用 tapId：bring 會當成它被那一條蓋住，白捲一次，內容就不在原本的位置了
    func tapStartBar(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button: XCUIElement = see(id, file: file, line: line)
        let ready: Bool = waitUntil(timeout: 8) { button.exists && self.placed(button.frame) && button.isHittable }
        XCTAssertTrue(ready, "釘在下面那一條的 \(id) 點不到", file: file, line: line)
        button.tap()
    }

    /// 第三步按「幫我排」，等這趟出來。叫不到 AI 時用：首爾是手機排好的，別的城市是空白的。
    /// 叫得到 AI 時會先蓋上等待那一頁，不要用這個
    func startGo(file: StaticString = #filePath, line: UInt = #line) {
        seeStartStep(3, file: file, line: line)
        tapStartBar("start-go", file: file, line: line)
        see("day-tab-1", timeout: 20, file: file, line: line)
    }

    /// 釘在下面那一條的那顆按鈕整顆在分頁列上面
    func barAboveTabs(_ button: String, file: StaticString = #filePath, line: UInt = #line) {
        let main: XCUIElement = see(button, file: file, line: line)
        guard let tabs = systemTabBarTop() else {
            XCTFail("沒有分頁列", file: file, line: line)
            return
        }
        XCTAssertLessThanOrEqual(main.frame.maxY, tabs + 1, "\(button) 疊到分頁列了", file: file, line: line)
    }

    /// 按「下一步」，等走到第 step 步。換步時內容會捲回最上面
    func startNext(to step: Int, file: StaticString = #filePath, line: UInt = #line) {
        tapStartBar("start-next", file: file, line: line)
        seeStartStep(step, file: file, line: line)
        pause(0.6)
    }

    /// 按左上角的返回（start-back，第一步沒有），等回到第 step 步。它跟著內容捲，捲下去過要先捲回來，所以用 tapId
    func startBack(to step: Int, file: StaticString = #filePath, line: UInt = #line) {
        tapId("start-back", file: file, line: line)
        seeStartStep(step, file: file, line: line)
        pause(0.6)
    }
}
