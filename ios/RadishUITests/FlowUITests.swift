import XCTest

/// 主流程：從空白開一趟 → 看排好的行程 → 到今日拔一站、看附近 → 一站、路線、更多 → 逛五個分頁和推進頁 → 關掉重開資料還在。
/// 每一步截一張圖，下載回來看畫面長得對不對。
/// 現在幾點固定在早上 9 點（-uitest-hour，UITestScenes）：下一站照現在幾點挑，不固定的話下午、晚上跑出來沒有下一站可以拔。
final class FlowUITests: SceneUITestCase {
    /// 截圖檔名照舊是 Flow-01-…：SceneUITestCase 會把開頭換成 Scene-<方法名>，這裡蓋回來
    override var shotPrefix: String {
        return "Flow"
    }

    /// 每次開 app 都帶：把現在固定在早上 9 點
    private let clock: [String] = ["-uitest-hour", "9"]

    /// 往下捲到看得到那個識別碼的東西再點。跟共用的 tapId 不一樣：只往下捲、要真的點得到（isHittable），
    /// 半頁裡的東西也用這個（共用的 tapId 在半頁裡要另外帶 inSheet）
    private func tapSeen(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) {
        scrollToSee(idQuery(identifier), "識別碼 \(identifier)", file: file, line: line).tap()
    }

    /// 這趟分頁的地圖和天數分頁的下緣（2026-12-10 起不再黏住，會跟著捲走）。不在這趟分頁就是 0。
    /// 一站要整列在它下面才點
    private func pinBottom() -> CGFloat {
        let tab = idQuery("day-tab-1").firstMatch
        if tab.exists && !tab.frame.isEmpty && tab.frame.maxY.isFinite {
            return tab.frame.maxY
        }
        return 0
    }

    /// 有出現就點，沒出現就算了（看狀態才會有的按鈕）
    @discardableResult
    private func tapIfShown(_ identifier: String, timeout: TimeInterval = 3) -> Bool {
        let query = idQuery(identifier)
        if waitUntil(timeout: timeout, { self.visibleElement(in: query) != nil }) {
            visibleElement(in: query)?.tap()
            return true
        }
        return false
    }

    /// 這趟頁出來了：第 1 天的分頁在（不管有沒有被捲到畫面外）。
    /// 剛排好那張卡現在比較高（換一版、回去改條件、要先訂那一行），天數分頁不一定在第一屏
    private func seeDayTabs(_ what: String, timeout: TimeInterval = 15, file: StaticString = #filePath, line: UInt = #line) {
        let ok: Bool = idQuery("day-tab-1").firstMatch.waitForExistence(timeout: timeout)
        XCTAssertTrue(ok, "沒看到\(what)", file: file, line: line)
    }

    private func startTrip() {
        // 沒有這趟時 app 自己停在「這趟」，就是開一趟的表單
        launch(reset: true, clock)
        // 2026-12-24 起開一趟拆三步，「開一趟」那個大標沒了：認第一步的圓點
        seeStartStep(1, timeout: 40)
        shot("開一趟-空白")
        // 回來那天直接點月曆（QC-0013 #104）：今天出發、第 5 天回來。
        // 點法照舊用 tapClear（只往下捲），下面那張截圖才會停在原本的位置。
        // 先停在第二步（到離、住哪、幾個人）截圖，再走到第三步。這裡不多截一張：檔名有流水號，多一張後面的全部會跟著改名
        fillStart(from: 0, to: 4, toLast: false, tap: { (id: String) -> Void in self.tapClear(id) })
        shot("開一趟-填到幾個人")
        startNext(to: 3)
        // 「幫我排」在第三步，釘在分頁列上方（start-bar），不用捲
        let go: XCUIElement = requireVisible(idQuery("start-go"), "幫我排")
        XCTAssertTrue(go.isEnabled, "必填的都填了，幫我排還是不能按")
        go.tap()
        // 排好後不跳半頁，第一眼就是這趟（最上面是剛排好那張卡）
        seeDayTabs("第 1 天的分頁", timeout: 20)
    }

    func test01從空白開一趟到拔第一站() {
        startTrip()
        shot("這趟-排好了")
        scrollShots("這趟", count: 3)
        scrollUp()
        scrollUp()
        scrollUp()

        // 今天出發，所以是旅途中。下一站卡只放今日（多米 2026-12-15 決定 2），到今日拔
        openTab("today")
        shot("今日")
        tapClear("next-pull")
        requireVisible(idQuery("pull-moment"), "拔蘿蔔動畫", timeout: 8)
        shot("拔蘿蔔")
        // 動畫播完會自己關，等它關掉就好
        RunLoop.current.run(until: Date().addingTimeInterval(5))
        XCTAssertFalse(idQuery("pull-moment").firstMatch.exists, "拔蘿蔔動畫沒有自己關掉")
        shot("拔完之後")

        // 下一站卡上的附近還有什麼（半頁），一樣在今日
        scrollUp()
        scrollUp()
        if visibleElement(in: idQuery("next-nearby")) != nil || waitUntil(timeout: 3, { self.visibleElement(in: self.idQuery("next-nearby")) != nil }) {
            tapClear("next-nearby")
            seeText("附近還有什麼")
            shot("附近還有什麼")
            tapButton("關閉")
        }

        // 回這趟：清單還在，剛拔的那一站標成去過
        openTab("trip")
        seeDayTabs("切回這趟，第 1 天的分頁", timeout: 15)
        shot("這趟-拔完之後")
    }

    /// 行程裡整個露出來的一站：在地圖和天數分頁下面、分頁列上面。沒有就往下捲
    private func clearStopRow() -> XCUIElement {
        let rows = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 15), "清單裡沒有站")
        for _ in 0..<8 {
            let top = pinBottom()
            let bottom = coverTop() - 16
            let hit = rows.allElementsBoundByIndex.first { (row: XCUIElement) -> Bool in
                let f = row.frame
                return row.exists && !f.isEmpty && f.minY >= top && f.maxY <= bottom
            }
            if let hit { return hit }
            scrollDown()
        }
        XCTFail("捲了八次，還是沒有整個露出來的一站")
        return rows.firstMatch
    }

    func test02一站與跟AI講() {
        startTrip()
        clearStopRow().tap()
        // 片 7：認一站頁用標題下面那幾行（stop-title）
        XCTAssertTrue(idQuery("stop-title").firstMatch.waitForExistence(timeout: 10), "沒有進到一站推進頁")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        shot("一站")
        // 「移到別天」（stop-move）現在在第一屏。今天的站上面多一塊「今天這站」，放不下時最多捲兩次就要整顆看得到、不被分頁列蓋住
        let move: XCUIElement = idQuery("stop-move").firstMatch
        XCTAssertTrue(move.waitForExistence(timeout: 5), "一站頁沒有移到別天")
        for _ in 0..<2 where move.frame.maxY > coverTop() - 16 {
            scrollDown()
        }
        XCTAssertLessThanOrEqual(move.frame.maxY, coverTop(), "捲了兩次，移到別天還沒整顆露出來")
        shot("一站-移到別的時段")
        move.tap()
        seeText("關閉")
        shot("移到別的時段")
        tapButton("關閉")
        scrollShots("一站", count: 2)

        // 一站頁最下面也沒有講的那一列了（QC-0013 #95），跟 AI 講只在問 AI 分頁（test03 走）
        XCTAssertFalse(idQuery("talk-input").firstMatch.exists, "一站頁最下面不該再有講的那一列")
        goBack()
        XCTAssertFalse(idQuery("talk-input").firstMatch.exists, "這趟分頁最下面不該再有講的那一列")

        // 這一天的地圖在天數分頁上面（2026-12-10 起不再黏住），捲回去點，開這天的路線
        for _ in 0..<8 where visibleElement(in: idQuery("open-map")) == nil {
            scrollUp()
        }
        tapClear("open-map")
        seeText("路線")
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        shot("這天的路線")
        scrollShots("這天的路線", count: 1)
        tapButton("關閉")

        // 更多在右上角，捲回最上面才看得到
        openMore()
        seeText("關閉")
        shot("更多")
        tapButton("關閉")
    }

    func test03五個分頁推進頁與重開留存() {
        startTrip()
        scrollUp()

        // 2026-12-24 起「旅程須知」改叫「準備」：檢查這趟（行李箱那一列）、代購、當地須知、回程和退稅、花費是五列，各推進一頁
        openGuide("檢查這趟")
        // 推進的動畫跑完再截
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        shot("檢查這趟")
        scrollShots("檢查這趟", count: 2)
        scrollUp()

        openGuide("須知")
        for part in ["在當地", "按天"] {
            tapButton(part)
            // 分段鈕的白底是淡入的，馬上截會拍到一半
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            shot("須知-\(part)")
            scrollShots("須知-\(part)", count: 1)
            scrollUp()
        }
        // 回程從當地須知搬出去自己一頁（準備的「回程和退稅」那一列）。張數跟原本一樣，後面截圖的流水號不變
        openGuide("回程")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        shot("回程和退稅")
        scrollShots("回程和退稅", count: 1)
        openTab("trip")

        // 右上角：更多（半頁）裡的花費推進一頁。更多在頁頂，先捲回去
        openMore()
        seeText("關閉")
        tapSeen("more-cost")
        seeText("花費", timeout: 10)
        shot("花費")
        scrollShots("花費", count: 1)
        goBack()

        // 「我」最上層是短清單（2026-12-15）；平常的我是裡面的一列，推進一頁
        openTab("me")
        seeText("平常的我")
        shot("我")
        tapSeen("me-row-usual")
        XCTAssertTrue(idQuery("me-row-stay").firstMatch.waitForExistence(timeout: 10), "沒有進到平常的我那一頁")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        shot("平常的我")
        scrollShots("平常的我", count: 3)
        // 一定要退回短清單：後面 openTrips 找的 me-row-trips 在那裡
        goBack()

        openTab("ask")
        requireVisible(idQuery("chat-input"), "問 AI 分頁的輸入框")
        shot("問 AI")
        // 沒接 AI，放的是手機做得成的說法；第一張是哪一句看行程（旅途中多半是「接下來去哪」）
        tapSeen("chat-hint-0")
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        shot("問 AI-講完一句")
        // 第一張剛好是「附近還有什麼」的話開的是附近半頁，關掉再往下走
        let close = app.buttons.matching(named("關閉"))
        if visibleElement(in: close) != nil {
            visibleElement(in: close)?.tap()
            RunLoop.current.run(until: Date().addingTimeInterval(1))
        }
        if tapIfShown("chat-ask-apply") {
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            shot("問 AI-按了套用")
        }

        openTrips()
        seeText("我的旅行")
        shot("我的旅行")
        if tapIfShown("trips-album-current") {
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            shot("去過的那一趟")
            goBack()
        }
        openTab("trip")
        seeDayTabs("切回這趟，第 1 天的分頁", timeout: 15)

        // 關掉重開：行程還在
        app.terminate()
        launch(reset: false, clock)
        seeDayTabs("重開之後第 1 天的分頁", timeout: 40)
        shot("重開之後行程還在")
    }
}
