import XCTest

/// 今日的「今天試試看」（介面重新規劃片 11，2026-12-24，.uiux/13-介面重新規劃-2026-12-23/畫面規格.md 的 TodayCard、CardFlip）。
/// app 在 Components/TryCardRow.swift（今日那一列）、Sheets/TryCardSheet.swift（半頁）；哪些牌會出、怎麼抽在 RadishCore 的 TryCards.swift。
/// 半頁是那一列自己開的，不走 Sheets 總管，所以認「半頁開了」用場合那一排（try-place-market），認「收掉了」也用它。
/// 帶 -uitest-scene 開的 app 不用亂數，每次出候選裡的第一張（TryCardSheet.swift 的 tryFixed），下面的牌名才對得上。
/// 場景 trip 是東京。兩個人，照 trycards.json 的順序（帶韓文的、公園、住的地方不出）：
///   市場：走到底再決定吃哪攤 → 用鼻子選一攤 → 各買一樣，不准先講（兩個人的）→ 重洗回第一張
///   街上第一張「走進一條沒查過的巷子」、餐廳「點一道沒吃過的」、咖啡廳「點那杯看不懂的」、
///   車上「學一個站名怎麼念」（只在首爾出，用 seoul-trip 看；東京是「三站不看手機」）、排隊中「猜前面那組會點什麼」
/// 翻牌有 0.4 秒的動畫，按完一律等元素出現再讀字。
/// 抽牌的規則（沒看過的先出、做了不再出、隔天從頭來）在 RadishCoreTests/TryCardsTests.swift，這裡看畫面。
/// 場景 try-solo（一個人）在 App/UITestScenes+Try.swift。找、捲、點在 SceneShared.swift。
final class TryCardUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "TryCard-" + method
    }

    private let bigDark: [String] = [
        "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
    ]

    /// 兩個人才有的牌（六個場合裡的）
    private let twoOnly: [String] = [
        "各買一樣，不准先講", "幫對方點菜", "讓一個人帶路十分鐘", "偷拍一張對方的背影", "各講一站", "三分鐘，畫對方",
    ]

    /// 帶韓文句子的牌：韓文和念法還沒核對，第一版不出
    private let withKorean: [String] = [
        "用韓文點一份", "問老闆哪個最好吃", "買一樣你叫不出名字的", "吃完跟店員說這句", "請店員幫你選", "找到這兩個字",
        "用韓文點一杯", "先練待會要講的這句", "猜拳，輸的去點餐",
    ]

    /* ---------- 共用的幾步 ---------- */

    /// 今日捲到「今天試試看」那一列點開，等半頁出來
    private func openTry(file: StaticString = #filePath, line: UInt = #line) {
        tapId("today-try", file: file, line: line)
        // 模擬器很慢的時候，點一下會被當成按住，半頁沒開：那一列還點得到就再點一次
        if !byId("try-place-market").waitForExistence(timeout: 6), let again = visibleElement(in: idQuery("today-try")) {
            again.tap()
        }
        see("try-place-market", file: file, line: line)
        pause(0.6)
    }

    /// 翻開的那張牌寫什麼（標題和怎麼做併成一個元素）。牌蓋著、沒有牌回空字串
    private func cardLabel() -> String {
        let element: XCUIElement = byId("try-card")
        return element.exists ? element.label : ""
    }

    /// 等翻開的牌換成這一張，回它整段的字
    @discardableResult
    private func seeCard(_ title: String, file: StaticString = #filePath, line: UInt = #line) -> String {
        let ok: Bool = waitUntil(timeout: 10) { self.cardLabel().contains(title) }
        let now: String = cardLabel()
        XCTAssertTrue(ok, "翻開的牌應該是「\(title)」，現在是：\(now)", file: file, line: line)
        // 牌還在轉回來，等它停
        pause(0.5)
        return now
    }

    /// 等畫面上是一張蓋著的牌（翻開的那一張不在了）
    private func seeBack(file: StaticString = #filePath, line: UInt = #line) {
        let ok: Bool = waitUntil(timeout: 10) {
            self.byId("try-card-back").exists && !self.isThere("try-card")
        }
        XCTAssertTrue(ok, "應該是一張蓋著的牌", file: file, line: line)
        pause(0.5)
    }

    /// 點牌背翻開，等翻開那一面和「做了」出來
    private func flip(file: StaticString = #filePath, line: UInt = #line) {
        tapId("try-card-back", inSheet: true, file: file, line: line)
        // 沒翻開、牌背還點得到就再點一次。翻開之後牌背不在了，不會翻兩次
        if !byId("try-card").waitForExistence(timeout: 6), let again = visibleElement(in: idQuery("try-card-back")) {
            again.tap()
        }
        let ok: Bool = waitUntil(timeout: 10) { self.byId("try-card").exists && self.byId("try-did").exists }
        XCTAssertTrue(ok, "點了牌背，沒有翻開", file: file, line: line)
        pause(0.5)
    }

    /// 換場合，等那顆膠囊變成選中、發一張蓋著的
    private func pickPlace(_ key: String, file: StaticString = #filePath, line: UInt = #line) {
        let id: String = "try-place-\(key)"
        tapId(id, inSheet: true, file: file, line: line)
        let picked: Bool = waitUntil(timeout: 8) { self.byId(id).isSelected }
        XCTAssertTrue(picked, "點了 \(id)，它沒有變成選中", file: file, line: line)
    }

    /// 牌上沒有韓文字，也不是帶韓文句子的那幾張
    private func noKorean(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let rule: String = "[\\uAC00-\\uD7A3\\u1100-\\u11FF\\u3130-\\u318F]"
        let hit: Bool = text.range(of: rule, options: .regularExpression) != nil
        XCTAssertFalse(hit, "牌上不該有韓文（還沒核對）：\(text)", file: file, line: line)
        for title in withKorean {
            XCTAssertFalse(text.contains(title), "帶韓文的牌不該出：\(text)", file: file, line: line)
        }
    }

    /// 不是兩個人才有的牌
    private func notForTwo(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        for title in twoOnly {
            XCTAssertFalse(text.contains(title), "一個人的這趟不該出兩個人的牌：\(text)", file: file, line: line)
        }
    }

    /// 畫面上沒有張數、累計、連續（產品鐵則：不做成癮機制）。「換一張」「這一張」不是數字，不算
    private func noTally(_ place: String, file: StaticString = #filePath, line: UInt = #line) {
        let rule: NSPredicate = NSPredicate(format: "label MATCHES %@", "[\\s\\S]*[0-9]+ ?張[\\s\\S]*")
        let counted: Int = app.descendants(matching: .any).matching(rule).count
        XCTAssertEqual(counted, 0, "\(place)不該寫幾張", file: file, line: line)
        for word in ["累計", "連續", "稀有"] {
            XCTAssertEqual(anyElements(containing: word).count, 0, "\(place)不該有「\(word)」", file: file, line: line)
        }
    }

    /// 下一站卡現在寫的是哪一站。沒有下一站回空字串
    private func nextLabel() -> String {
        let element: XCUIElement = byId("next-detail")
        return element.exists ? element.label : ""
    }

    /* ---------- 旅途中 ---------- */

    /// 主要動作走一遍：今日那一列 → 半頁牌蓋著 → 翻開 → 換一張 → 做了（下一張蓋著）→ 翻開 → 等一下再做 → 再打開先出留著的那張。
    /// 翻牌不改行程：下一站沒變，提示條沒有復原
    func test01翻一張_換一張_做了_等一下再做() {
        openScene("trip")
        openTab("today")
        let stopBefore: String = see("next-detail").label
        let row: XCUIElement = bring("today-try")
        XCTAssertEqual(row.label, "今天試試看，翻一張小事來做，不想做就換", "今日那一列的字不對")
        // 白天沒有「今晚」，接在記一筆下面；整列在分頁列上面
        let spend: XCUIElement = byId("next-spend")
        if spend.exists && placed(spend.frame) && placed(row.frame) {
            XCTAssertGreaterThanOrEqual(row.frame.minY, spend.frame.maxY, "今天試試看應該排在記一筆下面")
        }
        if let top = tabBarTop(), placed(row.frame) {
            XCTAssertLessThanOrEqual(row.frame.maxY, top, "今天試試看那一列被分頁列蓋到")
        }
        noTally("今日")
        pause()
        shot("今日那一列")

        openTry()
        XCTAssertTrue(byId("try-place-market").isSelected, "第一次打開應該選在市場")
        see("try-card-back")
        // 牌還蓋著，三顆按鈕藏起來
        for id in ["try-did", "try-next", "try-later", "try-card", "try-only", "try-empty"] {
            XCTAssertFalse(isThere(id), "牌還蓋著，不該有 \(id)")
        }
        noTally("半頁")
        shot("半頁-牌蓋著")

        flip()
        noKorean(seeCard("走到底再決定吃哪攤"))
        XCTAssertFalse(isThere("try-card-back"), "翻開了，牌背應該不在")
        for id in ["try-did", "try-next", "try-later"] {
            see(id)
        }
        XCTAssertTrue(byId("try-next").isEnabled, "市場還有別張，換一張應該按得了")
        XCTAssertFalse(isThere("try-only"), "還有別張可以換，不該寫只剩這一張")
        noTally("半頁")
        // 還沒捲：一般字級、0.75 高的半頁，三顆按鈕看這一張
        shot("半頁-翻開")

        tapId("try-next", inSheet: true)
        noKorean(seeCard("用鼻子選一攤"))
        shot("半頁-換一張之後")

        // 做了：收掉這張，再發一張蓋著的；不放煙火、不寫做了幾張
        tapId("try-did", inSheet: true)
        seeBack()
        XCTAssertFalse(isThere("try-did"), "下一張還蓋著，不該有做了")
        noTally("半頁")
        shot("半頁-做了之後")

        flip()
        seeCard("各買一樣，不准先講")
        tapId("try-later", inSheet: true)
        let closed: Bool = waitUntil(timeout: 10) { !self.isThere("try-place-market") }
        XCTAssertTrue(closed, "按了等一下再做，半頁沒有關掉")
        let said: Bool = anyElements(containing: "這張先留著").firstMatch.waitForExistence(timeout: 8)
        XCTAssertTrue(said, "提示條沒有講這張先留著")
        XCTAssertFalse(isThere("notice-undo"), "翻牌不改行程，提示條不該有復原")
        XCTAssertTrue(tabButton("today").isSelected, "關掉半頁應該還在今日")
        XCTAssertEqual(nextLabel(), stopBefore, "翻牌不該動到下一站")
        pause()
        shot("等一下再做-提示條")

        // 再打開：直接是留著的那一張，翻開的
        openTry()
        seeCard("各買一樣，不准先講")
        XCTAssertFalse(isThere("try-card-back"), "留著的那張應該直接翻開")
        XCTAssertTrue(byId("try-place-market").isSelected, "留著的是市場的牌，場合應該選在市場")
        see("try-did")
        shot("再打開-留著的那張")
        closeSheetAndWait()
    }

    /// 做了就不再出：市場三張一張一張做掉。剩最後一張時換一張停用、用字講只剩這一張；都做了出現「這裡今天的都做了」；換場合又有牌
    func test02做了不再出_只剩一張_都做了() {
        openScene("trip")
        openTab("today")
        openTry()

        flip()
        seeCard("走到底再決定吃哪攤")
        tapId("try-did", inSheet: true)
        seeBack()

        flip()
        seeCard("用鼻子選一攤")
        XCTAssertTrue(byId("try-next").isEnabled, "還有一張可以換，換一張應該按得了")
        tapId("try-did", inSheet: true)
        seeBack()
        // 牌蓋著的時候不講只剩一張（那一行跟按鈕一起藏著）
        XCTAssertFalse(isThere("try-only"), "牌還蓋著，不該有只剩這一張")

        flip()
        seeCard("各買一樣，不准先講")
        let only: XCUIElement = see("try-only")
        XCTAssertTrue(only.label.contains("只剩這一張"), "只剩一張那一行的字不對：\(only.label)")
        XCTAssertFalse(byId("try-next").isEnabled, "市場今天只剩手上這張，換一張應該停用")
        bring("try-only", inSheet: true)
        noTally("半頁")
        pause()
        shot("只剩這一張")

        tapId("try-did", inSheet: true)
        let empty: XCUIElement = see("try-empty")
        XCTAssertTrue(empty.label.contains("這裡今天的都做了"), "都做了那一張的字不對：\(empty.label)")
        XCTAssertTrue(empty.label.contains("換個地方再翻"), "都做了那一張沒有講換個地方：\(empty.label)")
        for id in ["try-card-back", "try-card", "try-did", "try-next", "try-later", "try-only"] {
            XCTAssertFalse(isThere(id), "這個場合都做了，不該有 \(id)")
        }
        noTally("半頁")
        pause()
        shot("這裡今天的都做了")

        // 換到排隊中又有牌
        pickPlace("queue")
        seeBack()
        XCTAssertFalse(isThere("try-empty"), "排隊中還有牌，不該寫都做了")
        flip()
        seeCard("猜前面那組會點什麼")
        shot("換到排隊中")

        // 換回市場還是都做了，做過的不會回來
        pickPlace("market")
        see("try-empty")
        XCTAssertFalse(isThere("try-card-back"), "市場今天的都做了，不該再發牌")
        closeSheetAndWait()
    }

    /// 六個場合各點一次：每次都是蓋著的牌，翻開是那個場合的第一張；牌上都沒有韓文。用首爾：帶韓文的牌有幾張、車上第一張都只在首爾出
    func test03六個場合各翻一張() {
        openScene("seoul-trip")
        openTab("today")
        openTry()
        let places: [(key: String, name: String, first: String)] = [
            (key: "market", name: "市場", first: "走到底再決定吃哪攤"),
            (key: "street", name: "街上", first: "走進一條沒查過的巷子"),
            (key: "eat", name: "餐廳", first: "點一道沒吃過的"),
            (key: "cafe", name: "咖啡廳", first: "點那杯看不懂的"),
            (key: "ride", name: "車上", first: "學一個站名怎麼念"),
            (key: "queue", name: "排隊中", first: "猜前面那組會點什麼"),
        ]
        // 先看六顆的字和順序（還沒點、還沒捲，位置才比得起來）：照規格的順序，同一排往右，換排往下
        var lastY: CGFloat = -1
        var lastX: CGFloat = -1
        for place in places {
            let chip: XCUIElement = see("try-place-\(place.key)")
            XCTAssertEqual(chip.label, place.name, "場合膠囊的字不對")
            let box: CGRect = chip.frame
            if placed(box) {
                let sameRow: Bool = abs(box.minY - lastY) <= 1
                let after: Bool = sameRow ? box.minX > lastX : box.minY > lastY
                XCTAssertTrue(after, "場合 \(place.name) 排的位置不對")
                lastY = box.minY
                lastX = box.minX
            }
        }
        for place in places {
            // 市場一打開就選著，不用點
            if place.key != "market" {
                pickPlace(place.key)
            }
            XCTAssertTrue(byId("try-place-\(place.key)").isSelected, "應該選在\(place.name)")
            seeBack()
            flip()
            noKorean(seeCard(place.first))
            shot("場合-\(place.name)")
        }
        // 公園、住的地方第一版不出
        for key in ["park", "room"] {
            XCTAssertFalse(isThere("try-place-\(key)"), "第一版不該有 try-place-\(key)")
        }
        closeSheetAndWait()
    }

    /// 市場一直換：三張輪完重洗回第一張，帶韓文的三張（用韓文點一份那幾張）一次都不出。
    /// 用首爾：「用韓文點一份」東京本來就不出，在東京看不出是擋掉的
    func test04市場換到底_帶韓文的不出() {
        openScene("seoul-trip")
        openTab("today")
        openTry()
        flip()
        noKorean(seeCard("走到底再決定吃哪攤"))
        for title in ["用鼻子選一攤", "各買一樣，不准先講", "走到底再決定吃哪攤"] {
            tapId("try-next", inSheet: true)
            noKorean(seeCard(title))
        }
        shot("市場-輪完回第一張")
        closeSheetAndWait()
    }

    /// 關掉 app 再開：做了的不回來，留著的那張先出。重開不帶場景（帶了會把存檔重寫），所以之後是亂數；
    /// 市場剩兩張，換來換去只會是這兩張，還是對得上
    func test05關掉重開_留著的還在_做了的不回來() {
        openScene("trip")
        openTab("today")
        openTry()
        flip()
        seeCard("走到底再決定吃哪攤")
        tapId("try-did", inSheet: true)
        seeBack()
        flip()
        seeCard("用鼻子選一攤")
        tapId("try-later", inSheet: true)
        let closed: Bool = waitUntil(timeout: 10) { !self.isThere("try-place-market") }
        XCTAssertTrue(closed, "按了等一下再做，半頁沒有關掉")
        // 存檔晚 0.3 秒才寫（AppStore 的 saveDelay），等它寫完再關
        pause(2)

        app.terminate()
        launch(reset: false, ["-uitest-hour", "9"])
        seeTabBar(timeout: 40)
        openTab("today")
        openTry()
        seeCard("用鼻子選一攤")
        XCTAssertFalse(isThere("try-card-back"), "重開之後，留著的那張應該直接翻開")
        XCTAssertTrue(byId("try-place-market").isSelected, "留著的是市場的牌，場合應該選在市場")
        shot("重開之後-留著的那張")

        // 做了的那一張（走到底再決定吃哪攤）今天不再出：剩下兩張換來換去
        tapId("try-next", inSheet: true)
        seeCard("各買一樣，不准先講")
        tapId("try-next", inSheet: true)
        let back: String = seeCard("用鼻子選一攤")
        XCTAssertFalse(back.contains("走到底再決定吃哪攤"), "做了的那張又出來了：\(back)")
        shot("重開之後-做了的不回來")
        closeSheetAndWait()
    }

    /* ---------- 出發前、回來後 ---------- */

    /// 只有旅途中有這一列
    func test06出發前和回來後沒有這一列() {
        openScene("plan")
        openTab("today")
        see("today-focus")
        // 捲到最下面那一列（這趟）再查，整頁都看過
        bring("today-trip")
        XCTAssertFalse(isThere("today-try"), "還沒出發，今日不該有今天試試看")
        pause()
        shot("出發前-沒有這一列")

        openScene("done")
        openTab("today")
        see("today-focus")
        pause()
        XCTAssertFalse(isThere("today-try"), "已經回來了，今日不該有今天試試看")
        shot("回來後-沒有這一列")
    }

    /* ---------- 別的城市、一個人 ---------- */

    /// 東京（沒有整理好資料的城市）旅途中也有這一列。只在首爾出的那一張不出：車上第一張是「三站不看手機」，輪一圈都沒有「學一個站名怎麼念」
    func test07東京_也有這一列_只在首爾出的不出() {
        openScene("tokyo-day")
        openTab("today")
        let row: XCUIElement = bring("today-try")
        XCTAssertTrue(row.label.contains("今天試試看"), "東京的今日那一列字不對：\(row.label)")
        pause()
        shot("東京-今日那一列")

        openTry()
        XCTAssertTrue(byId("try-place-market").isSelected, "第一次打開應該選在市場")
        pickPlace("ride")
        seeBack()
        flip()
        var seen: [String] = [seeCard("三站不看手機")]
        shot("東京-車上")
        // 車上在東京有五張（含兩個人的那一張），輪完重洗回第一張
        for title in ["猜下一站上來幾個人", "寫下今天聽到的一個聲音", "各講一站", "早一站下車走過去", "三站不看手機"] {
            tapId("try-next", inSheet: true)
            seen.append(seeCard(title))
        }
        for text in seen {
            XCTAssertFalse(text.contains("學一個站名怎麼念"), "只在首爾出的牌在東京出來了：\(text)")
            noKorean(text)
        }
        closeSheetAndWait()
    }

    /// 一個人的這趟：兩個人才有的牌不出。市場只有兩張（換兩次就回第一張）；做掉一張就只剩一張。街上輪一圈也沒有
    func test08一個人_不出兩個人的牌() {
        openScene("try-solo")
        openTab("today")
        bring("today-try")
        openTry()
        flip()
        notForTwo(seeCard("走到底再決定吃哪攤"))
        tapId("try-next", inSheet: true)
        notForTwo(seeCard("用鼻子選一攤"))
        // 兩個人的話這裡會是「各買一樣，不准先講」
        tapId("try-next", inSheet: true)
        notForTwo(seeCard("走到底再決定吃哪攤"))
        shot("一個人-市場")

        // 做掉一張，市場就只剩一張
        tapId("try-did", inSheet: true)
        seeBack()
        flip()
        notForTwo(seeCard("用鼻子選一攤"))
        see("try-only")
        XCTAssertFalse(byId("try-next").isEnabled, "一個人的市場只有兩張，做掉一張就該只剩這一張")
        shot("一個人-市場只剩一張")

        // 街上：四張輪完回第一張，沒有讓一個人帶路、偷拍對方的背影
        pickPlace("street")
        seeBack()
        flip()
        notForTwo(seeCard("走進一條沒查過的巷子"))
        for title in ["跟著一個顏色走", "十分鐘不看地圖", "找一間開很久的店", "走進一條沒查過的巷子"] {
            tapId("try-next", inSheet: true)
            notForTwo(seeCard(title))
        }
        closeSheetAndWait()
    }

    /* ---------- 深色大字、晚上 ---------- */

    /// 深色、輔助大字：今日那一列不被切到；半頁一開就是整頁高，翻開之後三顆按鈕都按得到、不疊在一起
    func test09深色大字() {
        openScene("trip", bigDark)
        openTab("today")
        let row: XCUIElement = bring("today-try")
        XCTAssertTrue(row.isHittable, "輔助大字時今天試試看那一列點不到")
        if placed(row.frame) {
            XCTAssertLessThanOrEqual(row.frame.maxX, app.frame.maxX, "今天試試看那一列被擠出畫面")
        }
        pause()
        shot("深色大字-今日那一列")

        openTry()
        see("try-card-back")
        shot("深色大字-牌蓋著")
        flip()
        seeCard("走到底再決定吃哪攤")
        bring("try-card", inSheet: true)
        pause()
        shot("深色大字-翻開")

        let later: XCUIElement = bring("try-later", inSheet: true)
        let did: XCUIElement = see("try-did")
        let next: XCUIElement = see("try-next")
        XCTAssertTrue(later.isHittable, "輔助大字時等一下再做點不到")
        if placed(did.frame) && placed(next.frame) && placed(later.frame) {
            XCTAssertFalse(did.frame.intersects(next.frame), "做了和換一張疊在一起")
            XCTAssertFalse(did.frame.intersects(later.frame), "做了和等一下再做疊在一起")
            XCTAssertFalse(next.frame.intersects(later.frame), "換一張和等一下再做疊在一起")
        }
        pause()
        shot("深色大字-三顆按鈕")
        closeSheetAndWait()
    }

    /// 晚上：接在「今晚」那一張下面，隔一個間距，不貼在一起
    func test10晚上_接在今晚下面() {
        openScene("seoul-night", ["-uitest-hour", "20"])
        openTab("today")
        // 「今晚」要等地鐵班表在背景讀好才有。這個場景一定要有，沒出來就是沒驗到
        see("today-night", timeout: 20)
        let row: XCUIElement = bring("today-try")
        let night: CGRect = byId("today-night").frame
        let box: CGRect = row.frame
        if placed(night) && placed(box) {
            let gap: CGFloat = box.minY - night.maxY
            XCTAssertGreaterThanOrEqual(gap, 6, "今天試試看跟今晚那一張貼在一起：\(gap)")
            XCTAssertLessThanOrEqual(gap, 24, "今天試試看跟今晚那一張隔太開：\(gap)")
        }
        if let top = tabBarTop(), placed(row.frame) {
            XCTAssertLessThanOrEqual(row.frame.maxY, top, "今天試試看那一列被分頁列蓋到")
        }
        noTally("今日")
        pause()
        shot("晚上-今晚下面")
    }
}
