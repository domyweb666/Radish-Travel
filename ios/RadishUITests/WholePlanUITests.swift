import XCTest

/// 請 AI 排整趟（.vibe/排整趟規格.md）。app 在 App/AppStore+WholePlan.swift、Components/WholePlanViews.swift、
/// Screens/StartTrip.swift 的 wholeStep；場景和假的 AI 回話在 App/UITestScenes+Whole.swift。
///   場景 start        還沒有這趟：走開一趟，第三步是「跟誰去、特別想要什麼」
///   場景 whole-blank  東京 4 天、還是空的：最上面是「幫我排」那張
///   場景 whole-done   同一趟、AI 排好了：最上面是「這趟要先知道的事」「排不進去的」「手機幫你調過的」，都先收著
/// 叫得到 AI 才有這些：帶 -uitest-dest key（假的金鑰，請求全部攔下來，不會真的打網路）。
/// -uitest-plan ok|bad|empty|slow 決定假的 AI 怎麼回；-uitest-agreed 是那個地方同意過了。
/// 大字用的是這個專案一直在用的「輔助使用・大」（AccessibilityL），不是系統最大的那一級。
/// 找、捲、點在 SceneShared.swift。
final class WholePlanUITests: SceneUITestCase {
    /// 每條測試的檔名不一樣，流水號相同也不會互蓋
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "Whole-" + method
    }

    /// 叫得到 AI、同意過了
    private let ai: [String] = ["-uitest-dest", "key", "-uitest-agreed"]
    /// 叫得到 AI、還沒同意過
    private let aiNew: [String] = ["-uitest-dest", "key"]
    private let big: [String] = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
    private let dark: [String] = ["-uitest-dark"]
    /// 開一趟選東京要搜得到城市（假的地圖）
    private let places: [String] = ["-uitest-places"]

    private func plan(_ how: String) -> [String] {
        return ["-uitest-plan", how]
    }

    /* ---------- 共用的 ---------- */

    /// 點蓋滿整頁那一張上面的按鈕。那一張不在分頁頁面裡，不用 tapId（它會照分頁列的位置捲）；
    /// 字很大、那一張變成可以捲的時候，往下捲到整顆在畫面裡。
    /// 等待頁上整顆看得到的按鈕，XCUITest 有時說 isHittable 是 false（run 51970952564），這時照它的位置真的點下去；
    /// 有沒有點到由後面查畫面換了沒
    private func tapCover(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button: XCUIElement = see(id, file: file, line: line)
        reachCover(button)
        let ready: Bool = waitUntil(timeout: 8) { self.onCover(button) }
        XCTAssertTrue(ready, "蓋滿整頁那一張上的 \(id) 不在畫面裡", file: file, line: line)
        if button.isHittable {
            button.tap()
        } else {
            button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
    }

    /// 整顆在畫面裡：上面不碰到狀態列，下面不碰到底部那一條。那一張蓋住分頁列，所以不看分頁列
    private func onCover(_ element: XCUIElement) -> Bool {
        if !element.exists { return false }
        let box: CGRect = element.frame
        return placed(box) && box.minY >= 64 && box.maxY <= app.frame.maxY - 34
    }

    /// 那一張上的東西不在畫面裡就往下捲，整顆進來就停
    private func reachCover(_ element: XCUIElement) {
        for _ in 0..<6 {
            if onCover(element) { return }
            drag(0.66, 0.3)
            pause(0.4)
        }
    }

    /// 蓋滿整頁那一張收掉了
    private func coverGone(_ when: String, timeout: TimeInterval = 30, file: StaticString = #filePath, line: UInt = #line) {
        let gone: Bool = waitUntil(timeout: timeout) { !self.isThere("whole-cover") }
        XCTAssertTrue(gone, "\(when)，蓋滿整頁那一張還在", file: file, line: line)
    }

    /// 回到空的這趟：最上面是「幫我排」那張，沒有蓋滿整頁那一張，也沒有排好之後的那幾塊
    private func seeBlank(_ when: String, file: StaticString = #filePath, line: UInt = #line) {
        coverGone(when, file: file, line: line)
        see("whole-start-card", file: file, line: line)
        see("whole-go", file: file, line: line)
        XCTAssertFalse(isThere("whole-notes"), "\(when)，不該有排好之後的那幾塊", file: file, line: line)
    }

    /// 開一趟選東京，走到第三步（開 app 要帶 places）：第二步不改，用先幫忙選的（大字、深色那幾條用，跟 StartStepsUITests 的 walk 同一個走法）
    private func toStepThree(file: StaticString = #filePath, line: UInt = #line) {
        pickCityIfNone(.tokyo, file: file, line: line)
        tapDay(dayISO(3), file: file, line: line)
        tapDay(dayISO(7), file: file, line: line)
        startNext(to: 2, file: file, line: line)
        startNext(to: 3, file: file, line: line)
    }

    /// 第三步是請 AI 排的那一版：有跟誰去、有這趟特別想要的，下面那顆是幫我排
    private func seeWholeStep(file: StaticString = #filePath, line: UInt = #line) {
        seeStartStep(3, file: file, line: line)
        see("who-elders", file: file, line: line)
        see("who-kids", file: file, line: line)
        see("start-wish", file: file, line: line)
        see("start-go", file: file, line: line)
        XCTAssertFalse(isThere("start-next"), "第三步是最後一步", file: file, line: line)
    }

    /// 空的這趟按「幫我排」
    private func pressGo(file: StaticString = #filePath, line: UInt = #line) {
        see("whole-start-card", file: file, line: line)
        tapId("whole-go", file: file, line: line)
    }

    /// 排好之後最上面那幾塊的標題都在、都先收著
    private func seeNotes(timeout: TimeInterval = 30, file: StaticString = #filePath, line: UInt = #line) {
        see("whole-notes", timeout: timeout, file: file, line: line)
        coverGone("排好了", file: file, line: line)
        for key in ["whole-warn", "whole-left", "whole-fixed"] {
            let head: XCUIElement = see("\(key)-head", file: file, line: line)
            XCTAssertTrue(head.label.contains("條"), "收起來也要寫有幾條：\(head.label)", file: file, line: line)
            XCTAssertFalse(isThere("\(key)-body"), "\(key) 應該先收著", file: file, line: line)
        }
    }

    /// 按「請 AI 重排」，等「這次想改什麼」那張半頁出來
    private func openRedo(file: StaticString = #filePath, line: UInt = #line) {
        tapId("whole-redo", file: file, line: line)
        see("whole-redo-note", file: file, line: line)
        see("whole-redo-send", file: file, line: line)
        XCTAssertFalse(isThere("whole-cover"), "還沒按送，不該先送出去", file: file, line: line)
        pause(0.6)
    }

    /// 按一塊的標題，等它收起來或展開
    private func fold(_ key: String, open: Bool, file: StaticString = #filePath, line: UInt = #line) {
        tapId("\(key)-head", file: file, line: line)
        let done: Bool = waitUntil(timeout: 8) { self.isThere("\(key)-body") == open }
        XCTAssertTrue(done, "按了 \(key) 的標題，\(open ? "沒有展開" : "沒有收起來")", file: file, line: line)
        pause(0.6)
    }

    /* ---------- 開一趟新那一步 ---------- */

    func test01開一趟第三步_跟誰去和特別想要的() {
        openScene("start", ai + plan("slow") + places)
        fillStart(from: 3, to: 7, city: .tokyo)
        seeWholeStep()
        XCTAssertFalse(isThere("who-kid-age"), "還沒選帶小孩，不該有幾歲那一格")
        barAboveTabs("start-go")
        pause()
        shot("開一趟第三步")
        // 可以選好幾個；選了帶小孩多一格幾歲
        tapId("who-elders")
        tapId("who-kids")
        XCTAssertTrue(see("who-elders").isSelected, "帶長輩沒有選上")
        XCTAssertTrue(see("who-kids").isSelected, "帶小孩沒有選上")
        see("who-kid-age")
        pause()
        shot("開一趟第三步-選了帶長輩和帶小孩")
        bring("start-wish")
        pause()
        shot("開一趟第三步-這趟特別想要的")
        // 再點一次是取消，幾歲那一格跟著收掉。
        // 選上的那一顆，XCUITest 算不出點哪裡（isHittable 是 false，畫面上明明整顆看得到，run 51770627288），
        // 所以照它的位置真的點下去：手指點得掉，幾歲那一格才會收
        let kids: XCUIElement = see("who-kids")
        let box: CGRect = kids.frame
        XCTAssertTrue(placed(box) && box.minY >= 64 && box.maxY <= bottomLimit(false), "帶小孩那一顆不在畫面裡：\(box)")
        kids.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let gone: Bool = waitUntil(timeout: 5) { !self.isThere("who-kid-age") }
        XCTAssertTrue(gone, "取消帶小孩，幾歲那一格還在")
    }

    /* ---------- 等待 ---------- */

    func test02按幫我排_等待_先不排回到空的這趟() {
        openScene("start", ai + plan("slow") + places)
        fillStart(from: 3, to: 7, city: .tokyo)
        seeWholeStep()
        tapStartBar("start-go")
        see("whole-wait-title", timeout: 20)
        let seconds: String = see("whole-wait-seconds").label
        XCTAssertTrue(seconds.contains("已經等了"), "等待畫面沒有寫等了幾秒：\(seconds)")
        see("whole-wait-stop")
        XCTAssertFalse(isThere("whole-wait-on-trip"), "還沒出發，不該寫只排還沒到的")
        pause()
        shot("等待")
        // 秒數是真的在走
        let moved: Bool = waitUntil(timeout: 8) { self.byId("whole-wait-seconds").label != seconds }
        XCTAssertTrue(moved, "等了幾秒沒有在走：\(seconds)")
        tapCover("whole-wait-stop")
        seeBlank("按了先不排")
        // 這趟已經開好了，是 5 天、還沒有站
        see("day-tab-5")
        pause()
        shot("先不排-回到空的這趟")
    }

    /* ---------- 排好 ---------- */

    func test03排好的幾塊_收起展開_復原回到空的() {
        openScene("whole-blank", ai + plan("ok") + ["-uitest-notice-keep"])
        see("whole-start-card")
        pause()
        shot("空的這趟-幫我排")
        pressGo()
        seeNotes()
        see("whole-vet-line")
        XCTAssertTrue(see("whole-warn-head").label.contains("這趟要先知道的事"), see("whole-warn-head").label)
        XCTAssertTrue(see("whole-left-head").label.contains("排不進去的"), see("whole-left-head").label)
        toTop()
        pause()
        shot("排好")
        // 點了才展開，誠實的那幾句都還在；再點一次收起來
        fold("whole-warn", open: true)
        XCTAssertTrue(anyElements(containing: "沒有核對過").firstMatch.exists, "展開之後少了沒有核對過那一句")
        shot("排好-展開要先知道的事")
        fold("whole-left", open: true)
        fold("whole-fixed", open: true)
        shot("排好-三塊都展開")
        for key in ["whole-warn", "whole-left", "whole-fixed"] {
            fold(key, open: false)
        }
        // 第 2 天：站和站之間那一列用 AI 寫的怎麼來，後面掛（AI 估）
        showDay(2)
        scrollToSee(anyElements(containing: "AI 估"), "寫了 AI 估的那一列路上")
        pause()
        shot("排好-第2天路上那一列")
        // AI 加的站：一站頁的小標跟清單那一列同一個
        let rule: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-ai")
        let row: XCUIElement = scrollToSee(app.descendants(matching: .any).matching(rule), "AI 加的站那一列")
        for _ in 0..<4 {
            if row.frame.maxY <= coverTop() - 16 { break }
            scrollDown()
        }
        row.tap()
        see("stop-title")
        XCTAssertTrue(see("stop-ai-tag").label.contains("AI 加的"), byId("stop-ai-tag").label)
        XCTAssertFalse(byId("stop-title").label.contains("AI 加的"), "AI 加的寫了兩次：\(byId("stop-title").label)")
        pause()
        shot("排好-AI加的站的一站頁")
        goBack()
        // 復原：回到排之前，就是空的這趟
        undoFromTitle()
        seeBlank("按了復原")
        pause()
        shot("復原-回到空的這趟")
    }

    /* ---------- 沒排成 ---------- */

    /// 按幫我排 → 沒排成那一頁 → 再試一次還是沒排成 → 先不排回到空的這趟，行程沒動、沒有多一步可以復原
    private func failFlow(_ how: String, _ title: String) {
        openScene("whole-blank", ai + plan(how))
        pressGo()
        see("whole-fail-title", timeout: 30)
        see("whole-fail-retry")
        see("whole-fail-stop")
        pause()
        shot(title)
        tapCover("whole-fail-retry")
        pause(2)
        see("whole-fail-title", timeout: 30)
        tapCover("whole-fail-stop")
        seeBlank("沒排成按了先不排")
        XCTAssertFalse(isThere("trip-undo"), "沒排成，行程沒動，不該多一步可以復原")
        pause()
        shot(title + "-先不排回到空的這趟")
    }

    func test04沒排成_回來的不是排好的那一份() {
        failFlow("bad", "沒排成-讀不懂")
    }

    func test05沒排成_一站都沒有() {
        failFlow("empty", "沒排成-一站都沒有")
    }

    /* ---------- 沒網路 ---------- */

    func test06沒網路_講一句_照樣能加一站() {
        openScene("whole-blank", ai + plan("ok") + ["-uitest-offline"])
        pressGo()
        see("whole-offline")
        XCTAssertFalse(isThere("whole-cover"), "沒網路沒有送，不該蓋上等待那一張")
        XCTAssertFalse(isThere("whole-notes"), "沒網路不該排出東西")
        pause()
        shot("沒網路-按鈕下面那一句")
        openAddSheet(1)
        pause()
        shot("沒網路-加一站照樣能開")
    }

    /* ---------- 重排 ---------- */

    func test07排好之後請AI重排_復原回到上一版() {
        openScene("whole-done", ai + plan("ok") + ["-uitest-notice-keep"])
        see("whole-notes")
        XCTAssertFalse(isThere("trip-undo"), "剛打開，還沒有可以復原的")
        pause()
        shot("重排前")
        openRedo()
        pause()
        shot("重排-這次想改什麼")
        let field: XCUIElement = fieldById("whole-redo-note")
        field.tap()
        field.typeText("這次不要那麼趕")
        waitTyped("whole-redo-note", "這次不要那麼趕")
        shot("重排-打了字")
        tapButton("收鍵盤")
        pause()
        tapId("whole-redo-send", inSheet: true)
        // 排好會留一步可以復原；那幾塊還在，沒有退回空的這趟
        see("trip-undo", timeout: 30)
        coverGone("重排好了")
        see("whole-notes")
        see("whole-redo")
        XCTAssertFalse(isThere("whole-start-card"), "重排之後不該變回空的這趟")
        toTop()
        pause()
        shot("重排後")
        undoFromTitle()
        see("whole-notes")
        XCTAssertFalse(isThere("whole-start-card"), "復原是回到重排之前那一版，不是空的")
        pause()
        shot("重排後-復原")
    }

    /// 不填也能送；關掉半頁不會送
    func test20重排不填直接送_關掉不送() {
        openScene("whole-done", ai + plan("slow"))
        openRedo()
        closeSheetAndWait()
        XCTAssertFalse(isThere("whole-cover"), "只是關掉半頁，不該送出去")
        openRedo()
        tapId("whole-redo-send", inSheet: true)
        see("whole-wait-title", timeout: 20)
        XCTAssertFalse(isThere("whole-redo-note"), "送出去了，半頁應該收掉")
        pause()
        shot("重排-沒填直接送")
        tapCover("whole-wait-stop")
        coverGone("按了先不排")
        see("whole-redo")
    }

    /// 沒網路按送：半頁留著、按鈕下面講一句，沒有送
    func test21重排沒網路() {
        openScene("whole-done", ai + plan("ok") + ["-uitest-offline"])
        openRedo()
        tapId("whole-redo-send", inSheet: true)
        see("whole-redo-offline")
        see("whole-redo-note")
        XCTAssertFalse(isThere("whole-cover"), "沒網路沒有送，不該蓋上等待那一張")
        pause()
        shot("重排-沒網路")
    }

    /// 一般字級：AI 排好的這趟一打開、不捲，就看得到第 1 天的第一站，註記都收著
    func test22排好_第一屏看得到第一站() {
        openScene("whole-done", ai)
        seeNotes()
        see("day-head-1")
        let rule: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-")
        let first: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 10), "第 1 天沒有站")
        pause()
        shot("排好-第一屏")
        let box: CGRect = first.frame
        XCTAssertTrue(
            placed(box) && box.maxY <= bottomLimit(false), "不捲看不到整列第一站：\(box)，看得到的到 \(bottomLimit(false))")
    }

    /* ---------- 同意頁 ---------- */

    func test08第一次先問同意_先不要和同意並送出() {
        openScene("whole-blank", aiNew + plan("slow"))
        pressGo()
        see("whole-consent-title")
        see("whole-consent-yes")
        see("whole-consent-no")
        XCTAssertFalse(isThere("whole-wait-title"), "還沒同意，不該先送出去")
        pause()
        shot("同意頁")
        tapCover("whole-consent-no")
        seeBlank("按了先不要")
        // 再按一次還是先問
        pressGo()
        see("whole-consent-title")
        tapCover("whole-consent-yes")
        see("whole-wait-title", timeout: 20)
        pause()
        shot("同意之後-等待")
        tapCover("whole-wait-stop")
        seeBlank("按了先不排")
    }

    /* ---------- 叫不到 AI ---------- */

    /// 首爾用手機裡的資料排，第三步和排好那張卡都寫明。東京開空白的在 AnyCityUITests 的 test10
    func test09叫不到AI_首爾用手機排_寫明沒有問AI() {
        openScene("start")
        fillStart(from: 3, to: 7)
        seeWholeStep()
        let note: String = see("start-note").label
        XCTAssertTrue(note.contains("現在沒接 AI") && note.contains("手機"), "沒有先講會用手機排：\(note)")
        pause()
        shot("叫不到AI-第三步")
        startGo()
        let title: String = see("planned-title").label
        XCTAssertTrue(title.contains("排好了，5 天"), title)
        let by: String = see("planned-by").label
        XCTAssertTrue(by.contains("手機排的") && by.contains("沒有問 AI"), "卡上沒有寫明是手機排的：\(by)")
        // 手機排的這趟：沒有幫我排那張，也沒有 AI 排好之後的那幾塊
        for id in ["whole-start-card", "whole-notes", "whole-cover"] {
            XCTAssertFalse(isThere(id), "叫不到 AI，不該有 \(id)")
        }
        pause()
        shot("叫不到AI-手機排出來的")
    }

    /* ---------- 大字、深色 ---------- */

    private func lookStep(_ title: String, _ extra: [String]) {
        openScene("start", ai + plan("slow") + places + extra)
        toStepThree()
        seeWholeStep()
        barAboveTabs("start-go")
        pause()
        shot("\(title)-開一趟第三步")
        tapId("who-kids")
        see("who-kid-age")
        bring("start-wish")
        pause()
        shot("\(title)-開一趟第三步-選了帶小孩往下")
    }

    private func lookWait(_ title: String, _ extra: [String]) {
        openScene("whole-blank", ai + plan("slow") + extra)
        pause()
        shot("\(title)-空的這趟-幫我排")
        pressGo()
        see("whole-wait-title", timeout: 20)
        see("whole-wait-seconds")
        let stop: XCUIElement = see("whole-wait-stop")
        reachCover(stop)
        XCTAssertTrue(onCover(stop), "\(title)：等待畫面的先不排不在畫面裡：\(stop.frame)")
        pause()
        shot("\(title)-等待")
        // 按不按得到：真的按一次，回得到空的這趟
        tapCover("whole-wait-stop")
        seeBlank("\(title)：按了先不排")
    }

    private func lookDone(_ title: String, _ extra: [String]) {
        openScene("whole-done", ai + extra)
        see("whole-notes")
        see("whole-warn-head")
        pause()
        shot("\(title)-排好")
        fold("whole-warn", open: true)
        shot("\(title)-排好-展開要先知道的事")
        fold("whole-warn", open: false)
        openRedo()
        shot("\(title)-排好-這次想改什麼")
        bring("whole-redo-send", inSheet: true)
        shot("\(title)-排好-這次想改什麼-按鈕")
        closeSheetAndWait()
        showDay(2)
        scrollToSee(anyElements(containing: "AI 估"), "寫了 AI 估的那一列路上")
        pause()
        shot("\(title)-排好-第2天路上那一列")
    }

    private func lookFail(_ title: String, _ extra: [String]) {
        openScene("whole-blank", ai + plan("bad") + extra)
        pressGo()
        see("whole-fail-title", timeout: 30)
        let retry: XCUIElement = see("whole-fail-retry")
        reachCover(retry)
        let ready: Bool = waitUntil(timeout: 8) { self.placed(retry.frame) && retry.isHittable }
        XCTAssertTrue(ready, "\(title)：沒排成那一頁的再試一次按不到")
        pause()
        shot("\(title)-沒排成")
    }

    func test10大字_開一趟第三步() {
        lookStep("大字", big)
    }

    func test11深色_開一趟第三步() {
        lookStep("深色", dark)
    }

    func test12大字_等待() {
        lookWait("大字", big)
    }

    func test13深色_等待() {
        lookWait("深色", dark)
    }

    func test14大字_排好() {
        lookDone("大字", big)
    }

    func test15深色_排好() {
        lookDone("深色", dark)
    }

    func test16大字_沒排成() {
        lookFail("大字", big)
    }

    func test17深色_沒排成() {
        lookFail("深色", dark)
    }

    /// 同意頁的字最多：大字時一頁放不下，要捲得到「同意並送出」
    func test18深色大字_同意頁捲得到按鈕() {
        openScene("whole-blank", aiNew + plan("slow") + big + dark)
        pressGo()
        see("whole-consent-title")
        pause()
        shot("深色大字-同意頁")
        // 捲到最下面那顆「先不要」整顆在畫面裡，上面的「同意並送出」也要整顆看得到、按得到
        let no: XCUIElement = see("whole-consent-no")
        let floor: CGFloat = app.frame.maxY - 34
        for _ in 0..<8 {
            if placed(no.frame) && no.frame.maxY <= floor && no.isHittable { break }
            drag(0.66, 0.3)
            pause(0.4)
        }
        XCTAssertTrue(placed(no.frame) && no.frame.maxY <= floor && no.isHittable, "大字時先不要捲不到：\(no.frame)")
        let yes: XCUIElement = see("whole-consent-yes")
        XCTAssertTrue(
            placed(yes.frame) && yes.frame.minY >= 64 && yes.frame.maxY <= floor && yes.isHittable,
            "大字時同意並送出沒有整顆在畫面裡：\(yes.frame)")
        pause()
        shot("深色大字-同意頁-按鈕")
    }

    /* ---------- 聊天裡說「幫我排」 ---------- */

    /// 問 AI 分頁打「幫我排」等同按那顆：對話裡記一行、排好換上去、留一步可以復原
    func test19聊天說幫我排_等同按那顆() {
        openScene("whole-blank", ai + plan("ok") + ["-uitest-notice-keep"])
        openAsk()
        let field: XCUIElement = bringField("chat-input")
        field.tap()
        // 換行就是送出，鍵盤跟著收（分頁列才點得到）
        field.typeText("幫我排\n")
        coverGone("聊天說了幫我排，排好了")
        let said: Bool = waitUntil(timeout: 15) { self.anyElements(containing: "整趟交給 AI 排").count > 0 }
        XCTAssertTrue(said, "對話裡沒有記「整趟交給 AI 排」那一行")
        pause()
        shot("聊天說幫我排-對話裡那一行")
        openTab("trip")
        see("whole-notes", timeout: 30)
        see("trip-undo")
        XCTAssertFalse(isThere("whole-start-card"), "排好了，不該還是空的這趟")
        toTop()
        pause()
        shot("聊天說幫我排-回這趟看排好的")
    }
}
