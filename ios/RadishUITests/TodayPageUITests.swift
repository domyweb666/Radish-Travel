import XCTest

/// 今日的出發前、旅途中（介面重新規劃片 8，2026-12-24，.uiux/13-介面重新規劃-2026-12-23/畫面規格.md 的 TodayBefore、TodayTrip）。
/// app 在 Screens/TodayScreen.swift、Components/TripNextStop.swift；下一件要辦的跟準備的先辦這幾件同一份（Components/PrepNextList.swift 的 prepStepsNow）。
///   出發前：標題下一行今天幾號、還有幾天出發；淡底卡「下一件要辦的」；「之後」最多兩列；「這趟」一列
///   旅途中：下一站卡右上的「改」開改這一站；卡下面「之後」那一列寫訂好了沒；再下面並排「記一筆」「附近還有什麼」
/// 別的檔已經走過的不在這裡重複：
///   給司機看、收起來、第一屏按得到、下午打開、時段不開的修法 → SceneTodayUITests
///   明天出發的入境卡、抵達那天、最後一天、回來後 → JourneyPrepUITests
///   今晚那一張點開 → SceneHintsUITests；小路 → FeelUITests
/// 平常用東京的場景；要先訂、開賣、K-ETA、末班車、韓元只有首爾有，用 seoul- 開頭的。
/// 場景 seoul-today-open、seoul-today-open-on、seoul-today-booked-at 在 App/UITestScenes+Today.swift。找、捲、點在 SceneShared.swift。
/// 「到時候提醒我」（today-remind-on）這裡不按：按了會跳系統的通知權限視窗
final class TodayPageUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "TodayPage-" + method
    }

    private let bigDark: [String] = [
        "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
    ]

    /// 核對到哪裡那一行的三種開頭（RadishCore 的 factLabel）
    private let sourceHeads: [String] = ["看過官方頁", "二手資料", "未核對"]

    /// 今日不數還有幾站、幾件（產品鐵則：不做成癮機制）。「還有 16 天出發」是日期，不算
    private func noCounting(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let hit: Bool = text.range(of: "[0-9]+ ?(站|件)", options: .regularExpression) != nil
        XCTAssertFalse(hit, "今日不該數還有幾站、幾件：\(text)", file: file, line: line)
    }

    /// 識別碼是這個開頭的有幾個
    private func countIds(_ head: String) -> Int {
        let rule: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@", head)
        return app.descendants(matching: .any).matching(rule).count
    }

    /// 下一站卡現在寫的是哪一站（next-detail 的 label）。沒有下一站回空字串
    private func nextLabel() -> String {
        let element: XCUIElement = byId("next-detail")
        return element.exists ? element.label : ""
    }

    /// 等半頁收完，再按主畫面提示條的復原。半頁裡也有一條提示條，收到一半時按會按到那一條
    private func undoOnPage(file: StaticString = #filePath, line: UInt = #line) {
        let closed: Bool = waitUntil(timeout: 10) {
            !self.isThere("stop-menu-when") && !self.isThere("stop-drop-once")
                && !self.isThere("pull-moment")
        }
        XCTAssertTrue(closed, "半頁、收牌那一下沒有收起來", file: file, line: line)
        pause()
        requireVisible(idQuery("notice-undo"), "提示條的復原", timeout: 10, file: file, line: line).tap()
    }

    /* ---------- 出發前 ---------- */

    /// 還有十幾天：下一件要辦的（要先訂的站）、哪天、核對到哪裡；之後最多兩列；這趟一列。兩顆按鈕各去哪
    func test01出發前_下一件要辦的_之後_這趟() {
        openScene("seoul-book")
        openTab("today")
        let focus: String = see("today-focus").label
        XCTAssertTrue(focus.contains("天出發"), "標題下面沒有寫還有幾天出發：\(focus)")
        XCTAssertFalse(isThere("today-date"), "出發前那一行改叫 today-focus，不該還有 today-date")
        let step: String = see("today-next-step").label
        XCTAssertTrue(step.hasPrefix("訂「"), "場景有還沒訂的站，下一件應該是要先訂的站：\(step)")
        let when: String = see("today-next-when").label
        XCTAssertFalse(when.isEmpty, "下一件要辦的沒有寫哪天")
        noCounting(step)
        noCounting(when)
        // 有日期的那一句是照核對資料算的，旁邊要寫核對到哪裡
        let source: String = see("today-next-source").label
        let known: Bool = sourceHeads.contains { (head: String) -> Bool in source.hasPrefix(head) }
        XCTAssertTrue(known, "核對到哪裡那一行的字不對：\(source)")
        // 之後：只是看的，最多兩列，不講還有幾件
        see("today-later")
        let later: Int = countIds("today-later-")
        XCTAssertGreaterThanOrEqual(later, 1, "之後那一塊是空的")
        XCTAssertLessThanOrEqual(later, 2, "之後最多兩列，現在有 \(later) 列")
        for word in ["站要先訂", "還剩"] {
            XCTAssertFalse(hasText(word), "今日不該有「\(word)」")
        }
        // 小標「下一件要辦的」是規格的字，裡面剛好有「件要辦」，只放過整句一樣的這一個
        let head: String = "下一件要辦的"
        XCTAssertTrue(hasText(head), "淡底卡上面沒有小標「\(head)」")
        let countHead: NSPredicate = NSPredicate(format: "label CONTAINS %@ AND label != %@", "件要辦", head)
        let headHit: XCUIElement? = visibleElement(in: app.descendants(matching: .any).matching(countHead))
        XCTAssertNil(headHit, "今日不該有幾件要辦：\(headHit?.label ?? "")")
        // 整頁都不能寫「6 站」「8 件」（例：要辦 8 件），跟 noCounting 同一條規則
        let countAny: NSPredicate = NSPredicate(format: "label MATCHES %@", ".*[0-9]+ ?(站|件).*")
        let anyHit: XCUIElement? = visibleElement(in: app.descendants(matching: .any).matching(countAny))
        XCTAssertNil(anyHit, "今日不該數還有幾站、幾件：\(anyHit?.label ?? "")")
        pause()
        shot("出發前")
        let trip: XCUIElement = bring("today-trip")
        XCTAssertTrue(trip.label.contains("看這趟"), "這趟那一列的字不對：\(trip.label)")
        pause()
        shot("出發前-往下捲")

        // 看要怎麼訂：推進那一站，返回還在今日
        tapId("today-next-how")
        see("stop-title")
        pause()
        shot("出發前-點進那一站")
        goBack()
        see("today-focus")
        XCTAssertTrue(tabButton("today").isSelected, "從今日推進去的，返回應該還在今日")

        // 這趟那一列：切到這趟分頁
        tapId("today-trip")
        let tab: XCUIElement = tabButton("trip")
        XCTAssertTrue(waitUntil(timeout: 10) { tab.isSelected }, "按了這趟那一列，沒有切到這趟分頁")
        see("all-day-1")
    }

    /// 下一件是還沒開賣的站、提醒沒開：不先講「開賣前會提醒你」，放一顆「到時候提醒我」
    func test02出發前_還沒開賣_提醒沒開不先講會提醒() {
        openScene("seoul-today-open")
        openTab("today")
        let step: String = see("today-next-step").label
        XCTAssertTrue(step.contains("昌德宮"), "下一件應該是訂昌德宮與後苑：\(step)")
        let when: String = see("today-next-when").label
        XCTAssertTrue(when.contains("開賣"), "還沒開賣的站要寫哪天開賣：\(when)")
        XCTAssertTrue(when.contains("台灣時間"), "開賣時間要寫明是台灣時間：\(when)")
        let source: String = see("today-next-source").label
        XCTAssertTrue(source.hasPrefix("看過官方頁"), "昌德宮的開賣是看過官方頁的：\(source)")
        XCTAssertFalse(isThere("today-next-remind"), "提醒沒開，不能先講開賣前會提醒你")
        see("today-remind-on")
        let how: String = see("today-next-how").label
        XCTAssertTrue(how.contains("怎麼訂"), "有怎麼訂的資料，那顆要寫看要怎麼訂：\(how)")
        XCTAssertFalse(isThere("today-open-check"), "下一件是要先訂的站，不該是到準備看")
        pause()
        shot("出發前-提醒沒開")
    }

    /// 同一趟、提醒開著：才講「開賣前會提醒你。」，那顆「到時候提醒我」不見
    func test03出發前_提醒開著才講會提醒() {
        openScene("seoul-today-open-on")
        openTab("today")
        see("today-next-step")
        let line: String = see("today-next-remind").label
        XCTAssertTrue(line.contains("前會提醒你"), "提醒開著，要講開賣前會提醒你：\(line)")
        XCTAssertFalse(isThere("today-remind-on"), "提醒已經開了，不該還有到時候提醒我")
        pause()
        shot("出發前-提醒開著")
    }

    /// 要訂的、要辦的、行李都好了：一句今天沒有要做的，沒有「之後」；那顆去行李箱那一頁
    func test04出發前_都辦好了() {
        openScene("seoul-book-ready")
        openTab("today")
        let idle: String = see("today-idle").label
        XCTAssertTrue(idle.contains("今天沒有要做的"), "都辦好了那一句的字不對：\(idle)")
        XCTAssertFalse(isThere("today-next-step"), "一件都沒有了，不該還有下一件要辦的")
        XCTAssertFalse(isThere("today-later"), "一件都沒有了，不該還有之後")
        bring("today-trip")
        pause()
        shot("出發前-都辦好了")
        // 去行李箱那一頁：切到準備再進行李箱那一頁，返回是準備最上層
        tapId("today-open-check")
        see("check-summary")
        XCTAssertTrue(tabButton("guide").isSelected, "去行李箱應該切到準備分頁")
        goBack()
        see("prep-row-bag")
    }

    /// 過了公告期限要再查的（K-ETA）：跟準備同一張，排在下一件要辦的上面
    func test05出發前_過期要再查的排最上面() {
        openScene("seoul-keta-late")
        openTab("today")
        let late: XCUIElement = see("check-late-c2")
        let step: XCUIElement = see("today-next-step")
        XCTAssertTrue(placed(late.frame), "過期要再查那一條沒有畫出來")
        if placed(step.frame) {
            XCTAssertLessThan(late.frame.minY, step.frame.minY, "過期要再查的要排在下一件要辦的上面")
        }
        pause()
        shot("出發前-要再查")
    }

    /// 東京沒有整理好的資料：哪天只寫「出發前」，不寫核對到哪裡、不講提醒；那顆是到準備看
    func test06東京_出發前不講開賣和提醒() {
        openScene("tokyo")
        openTab("today")
        see("today-next-step")
        XCTAssertEqual(see("today-next-when").label, "出發前", "東京算不出日期，哪天只寫出發前")
        for id in ["today-next-source", "today-next-remind", "today-remind-on", "today-next-how", "today-card-due"] {
            XCTAssertFalse(isThere(id), "東京的今日不該有 \(id)")
        }
        pause()
        shot("東京-出發前")
        tapId("today-open-check")
        see("check-next")
        XCTAssertTrue(tabButton("guide").isSelected, "到準備看應該切到準備分頁")
    }

    /// 深色、輔助大字：淡底卡兩顆按鈕（看要怎麼訂、到時候提醒我）折行後不疊在一起
    func test07深色大字_出發前() {
        openScene("seoul-today-open", bigDark)
        openTab("today")
        see("today-next-step")
        pause()
        shot("深色大字-出發前")
        let remind: XCUIElement = bring("today-remind-on")
        let how: XCUIElement = see("today-next-how")
        if placed(remind.frame) && placed(how.frame) {
            XCTAssertFalse(how.frame.intersects(remind.frame), "看要怎麼訂和到時候提醒我疊在一起")
        }
        pause()
        shot("深色大字-出發前-兩顆按鈕")
        bring("today-trip")
        pause()
        shot("深色大字-出發前-這趟")
    }

    /* ---------- 旅途中 ---------- */

    /// 下一站卡右上的「改」開改這一站；這站不去之後下一站卡換掉，按復原回來。原本右上那顆「這站不去」沒有了
    func test11旅途中_改這一站_這站不去_復原() {
        openScene("trip")
        openTab("today")
        let before: String = see("next-detail").label
        XCTAssertTrue(before.contains("築地場外市場"), "場景的下一站應該是築地場外市場：\(before)")
        XCTAssertTrue(hasText("AI 加的・未核對"), "下一站卡只寫 AI 加的，沒寫未核對")
        XCTAssertFalse(isThere("next-skip"), "下一站卡右上的這站不去換成「改」了")
        let more: String = see("next-more").label
        XCTAssertTrue(more.hasPrefix("改這一站：") && more.contains("築地場外市場"), "「改」的念法要跟站列那顆一樣：\(more)")
        tapId("next-more")
        see("stop-menu-when")
        pause()
        shot("改這一站")
        tapId("stop-menu-drop", inSheet: true)
        // 東京的站是 AI 加的，沒有「以後不排」可以選，按了直接拿掉。
        // 首爾資料包的站會先問只這次還是以後不排，在 test20
        let dropped: Bool = waitUntil(timeout: 10) { !self.nextLabel().contains("築地場外市場") }
        XCTAssertFalse(isThere("stop-drop-once"), "AI 加的站不該再問只這次還是以後")
        XCTAssertTrue(dropped, "按了這站不去，下一站卡還是築地場外市場：\(nextLabel())")
        pause()
        shot("這站不去之後")
        undoOnPage()
        let back: Bool = waitUntil(timeout: 10) { self.nextLabel() == before }
        XCTAssertTrue(back, "按了復原，下一站沒有回到築地場外市場：\(nextLabel())")
        pause()
        shot("這站不去-復原之後")
    }

    /// 首爾資料包的站：從今日按這站不去，會先問只這次還是以後不排；選只是這次不想才拿掉，按復原回來
    func test20首爾旅途中_這站不去先問_復原() {
        openScene("seoul-trip", ["-uitest-notice-keep"])
        openTab("today")
        let before: String = see("next-detail").label
        XCTAssertTrue(before.contains("廣藏市場"), "場景的下一站應該是廣藏市場：\(before)")
        XCTAssertFalse(isThere("next-skip"), "下一站卡右上的這站不去換成「改」了")
        let more: String = see("next-more").label
        XCTAssertTrue(more.hasPrefix("改這一站：") && more.contains("廣藏市場"), "「改」的念法要跟站列那顆一樣：\(more)")
        tapId("next-more")
        see("stop-menu-when")
        pause()
        shot("首爾-改這一站")
        tapId("stop-menu-drop", inSheet: true)
        see("stop-drop-once")
        pause()
        shot("首爾-這站不去-先問")
        tapId("stop-drop-once", inSheet: true)
        let dropped: Bool = waitUntil(timeout: 10) { !self.nextLabel().contains("廣藏市場") }
        XCTAssertTrue(dropped, "按了這站不去，下一站卡還是廣藏市場：\(nextLabel())")
        pause()
        shot("首爾-這站不去之後")
        undoOnPage()
        let back: Bool = waitUntil(timeout: 10) { self.nextLabel() == before }
        XCTAssertTrue(back, "按了復原，下一站沒有回到廣藏市場：\(nextLabel())")
        pause()
        shot("首爾-這站不去-復原之後")
    }

    /// 收起來之後下一站卡換成下一站，按復原回來
    func test12旅途中_拔起來_復原() {
        openScene("trip", ["-uitest-notice-keep"])
        openTab("today")
        let before: String = see("next-detail").label
        tapId("next-pull")
        see("pull-moment", timeout: 8)
        let closed: Bool = waitUntil(timeout: 12) { !self.isThere("pull-moment") }
        XCTAssertTrue(closed, "收牌那一下沒有自己關掉")
        let moved: Bool = waitUntil(timeout: 8) { self.nextLabel() != before }
        XCTAssertTrue(moved, "收起來了，下一站卡還是同一站：\(nextLabel())")
        pause()
        shot("收起來之後")
        undoOnPage()
        let back: Bool = waitUntil(timeout: 10) { self.nextLabel() == before }
        XCTAssertTrue(back, "按了復原，下一站沒有回來：\(nextLabel())")
        pause()
        shot("收起來-復原之後")
    }

    /// 記一筆跟附近還有什麼並排；按了開一站頁那一張，記在下一站。東京只能記台幣；韓元在 StopQCUITests 的 test02
    func test13旅途中_記一筆記在下一站() {
        openScene("trip")
        openTab("today")
        let spend: XCUIElement = bring("next-spend")
        let nearby: XCUIElement = see("next-nearby")
        if placed(spend.frame) && placed(nearby.frame) {
            XCTAssertEqual(spend.frame.minY, nearby.frame.minY, accuracy: 2, "記一筆和附近還有什麼沒有並排")
        }
        pause()
        shot("記一筆和附近")
        tapId("next-spend")
        see("stop-spend-amount")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "記一筆打開了，鍵盤沒有自己出來")
        XCTAssertTrue(anyElements(containing: "築地場外市場").firstMatch.exists, "記一筆沒有講記在哪一站")
        bring("stop-spend-amount", inSheet: true)
        let field: XCUIElement = fieldById("stop-spend-amount")
        field.tap()
        field.typeText("12000")
        pause()
        tapId("stop-spend-add", inSheet: true)
        let rule: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@", "stop-spend-del-")
        let row: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8), "記了一筆，列表沒有出現")
        XCTAssertTrue(anyElements(containing: "NT$ 12,000").count > 0, "記的那一筆沒有寫台幣金額")
        XCTAssertTrue(anyElements(containing: "記了").firstMatch.waitForExistence(timeout: 8), "提示條沒有講記了")
        pause()
        shot("記一筆-記了")
        tapButton("關閉")
        let closed: Bool = waitUntil(timeout: 8) { !self.isThere("stop-spend-amount") }
        XCTAssertTrue(closed, "按了關閉，記一筆的半頁還在")
        see("next-spend")
        XCTAssertTrue(tabButton("today").isSelected, "記完應該還在今日")
    }

    /// 今天沒有站可以記（整天在路上）：記一筆直接推進花費頁，返回是今日
    func test14旅途中_今天沒有站_記一筆到花費頁() {
        openScene("seoul-nearby-road")
        openTab("today")
        tapId("next-spend")
        see("spend-krw")
        XCTAssertFalse(isThere("stop-spend-amount"), "今天沒有站，不該開記在某一站的半頁")
        pause()
        shot("今天沒有站-花費頁")
        goBack()
        see("next-spend")
        XCTAssertTrue(tabButton("today").isSelected, "從今日推進去的，返回應該還在今日")
    }

    /// 「之後」那一列寫訂好了沒、自己記的時間；到了那一站，下一站卡也寫同一個時間。時間是使用者自己記的
    func test15旅途中_之後那一列寫訂好了和時間() {
        openScene("seoul-today-booked-at")
        openTab("today")
        let after: XCUIElement = bring("next-after")
        XCTAssertTrue(after.label.hasPrefix("之後，"), "之後那一列的字不對：\(after.label)")
        XCTAssertTrue(after.label.contains("昌德宮"), "之後那一站應該是昌德宮與後苑：\(after.label)")
        XCTAssertTrue(after.label.contains("訂好了 13:30"), "之後那一列沒有寫訂好了和記的時間：\(after.label)")
        pause()
        shot("之後-訂好了")

        openScene("seoul-today-booked-at", ["-uitest-hour", "14"])
        openTab("today")
        let ready: XCUIElement = bring("next-ready")
        XCTAssertTrue(ready.label.contains("13:30"), "下一站卡沒有寫記的時間：\(ready.label)")
        XCTAssertTrue(ready.label.contains("自己記的"), "記的時間要講是自己記的：\(ready.label)")
        XCTAssertTrue(ready.label.contains("時間過了"), "兩點多了，沒有講 13:30 過了：\(ready.label)")
        XCTAssertFalse(isThere("next-book"), "標訂好了，還寫要先訂")
        pause()
        shot("下一站-訂好了和時間")
    }

    /// 東京：附近還有什麼跟首爾一樣在，跟記一筆並排（打開之後在 NearbyAskUITests）；改這一站有換一個
    func test16東京_旅途中也有附近() {
        openScene("tokyo-day")
        openTab("today")
        let spend: XCUIElement = bring("next-spend")
        let nearby: XCUIElement = see("next-nearby")
        if placed(spend.frame) && placed(nearby.frame) {
            XCTAssertEqual(spend.frame.minY, nearby.frame.minY, accuracy: 2, "記一筆和附近還有什麼沒有並排")
        }
        pause()
        shot("東京-旅途中")
        tapId("next-more")
        see("stop-menu-when")
        XCTAssertTrue(isThere("stop-menu-swap"), "換一個每個城市都要有")
        pause()
        shot("東京-改這一站")
        tapButton("關閉")
    }

    /// 深色、輔助大字：「改」還按得到；沒有修法時收起來提到站名下面（排在給司機看前面）
    func test17深色大字_旅途中() {
        openScene("trip", bigDark)
        openTab("today")
        let more: XCUIElement = bring("next-more")
        XCTAssertTrue(more.isHittable, "輔助大字時「改」點不到")
        if placed(more.frame) {
            XCTAssertLessThanOrEqual(more.frame.maxX, app.frame.maxX, "「改」被擠出畫面")
        }
        pause()
        shot("深色大字-旅途中")
        let pull: XCUIElement = bring("next-pull")
        let driver: XCUIElement = see("next-driver")
        if placed(pull.frame) && placed(driver.frame) {
            XCTAssertLessThan(pull.frame.minY, driver.frame.minY, "輔助大字、沒有修法時，收起來要排在站名下面")
        }
        pause()
        shot("深色大字-旅途中-收起來")
        bring("next-spend")
        pause()
        shot("深色大字-旅途中-記一筆")
    }

    /// 晚上：明天第一站那一張下面是「今晚」白卡，兩張隔一個間距，不貼在一起
    func test18旅途中_晚上的今晚那一張() {
        openScene("seoul-night", ["-uitest-hour", "20"])
        openTab("today")
        let night: XCUIElement = bring("today-night")
        XCTAssertTrue(night.label.hasPrefix("今晚，"), "今晚那一張的字不對：\(night.label)")
        if has("today-tomorrow", 2) {
            let tomorrow: CGRect = byId("today-tomorrow").frame
            let box: CGRect = night.frame
            if placed(tomorrow) && placed(box) {
                let gap: CGFloat = box.minY - tomorrow.maxY
                XCTAssertGreaterThanOrEqual(gap, 6, "今晚那一張跟明天第一站貼在一起：\(gap)")
                XCTAssertLessThanOrEqual(gap, 24, "今晚那一張跟明天第一站隔太開：\(gap)")
            }
        }
        pause()
        shot("晚上-今晚")
    }

    /* ---------- 回來之後 ---------- */

    /// 整趟一站都沒標：照實說，放一顆去補標到這趟。有標過的（場景 done）維持原本那一句和看這趟去過的站
    func test19回來後_一站都沒標可以去補標() {
        openScene("seoul-ready-done")
        openTab("today")
        XCTAssertTrue(see("today-unmarked").label.contains("還沒有標去過的站"), byId("today-unmarked").label)
        XCTAssertFalse(isThere("today-visited"), "一站都沒標，不該有看這趟去過的站")
        XCTAssertFalse(hasText("都收在這一趟裡"), "一站都沒標，不該說去過的站都收好了")
        XCTAssertEqual(see("today-mark").label, "去補標")
        pause()
        shot("回來後-一站都沒標")
        tapId("today-mark")
        XCTAssertTrue(waitUntil(timeout: 10) { self.tabButton("trip").isSelected }, "按了去補標，沒有切到這趟")
        see("day-head-1")
        pause()
        shot("回來後-去補標到這趟")

        openScene("done")
        openTab("today")
        see("today-visited")
        XCTAssertFalse(isThere("today-mark"), "標過去過的，不該再叫他去補標")
        XCTAssertFalse(isThere("today-unmarked"), "標過去過的，不該說還沒有標")
        XCTAssertTrue(hasText("去過的站和照片都收在這一趟裡"), "標過去過的，那一句要照舊")
    }

    /// 2026-12-30 客群模擬第三輪：回來後的今日有「開下一趟」，按了這趟收進去過的地方、升回顧，關掉就是開一趟；「我」找得到去過的地方
    func test21回來後_開下一趟_收進去過的地方看回顧() {
        openScene("done")
        openTab("today")
        XCTAssertEqual(see("today-next-trip").label, "開下一趟")
        pause()
        shot("回來後-開下一趟")
        tapId("today-next-trip")
        see("harvest-done", timeout: 10)
        pause(2)
        shot("回來後-開下一趟的回顧")
        tapId("harvest-done")
        XCTAssertTrue(waitUntil(timeout: 10) { !self.isThere("harvest-done") }, "回顧應該收掉了")
        // 半頁蓋著的時候分頁列查不到，關掉才看
        XCTAssertTrue(waitUntil(timeout: 10) { self.tabButton("trip").isSelected }, "按了開下一趟，沒有切到這趟")
        see("start-bar")
        openTab("me")
        see("me-row-world")
        XCTAssertEqual(byId("me-row-new-trip").label, "開一趟")
    }
}
