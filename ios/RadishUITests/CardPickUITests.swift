import XCTest

/// 開一趟第三步的選牌（介面重新規劃片 12，2026-12-24）。畫面在 Screens/CardPickStep.swift、Components/SlotGrid.swift，
/// 按鈕和存檔在 Screens/StartTrip.swift，發牌和落點的規則在 RadishCoreTests/CardDealTests.swift，這裡走畫面。
/// 帶 -uitest 時發牌的亂數固定（cardRoll）；但哪幾站哪天休館跟著出發日的星期變，所以不寫死發到哪幾張，
/// 都從畫面上的牌（card-pick-<地點代號>）和格子表（card-grid 念的那串字）讀出來比。
/// 場景 cards、cards-half、cards-long、cards-old 在 App/UITestScenes+Cards.swift；start、start-wanted 要自己走前兩步。
/// 走不走得到第三步、第一趟和第二趟差在哪在 StartStepsUITests；東京沒有選牌在 AnyCityUITests
final class CardPickUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "CardPick-" + method
    }

    private let bigText: [String] = [
        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM",
    ]
    private let cardRule: NSPredicate = NSPredicate(format: "identifier MATCHES %@", "card-pick-p[0-9]+[a-z]?")
    /// 五輪的大標各有的字，照順序
    private let rounds: [String] = ["主要景點", "想吃的", "白天", "晚上", "最後一張"]

    /// 格子表上的一站：第幾天、哪個時段（上午、下午、晚上，近郊的是整個白天）、站名、是不是正在選的
    private struct Spot: Equatable {
        let day: Int
        let when: String
        let name: String
        let now: Bool
    }

    /* ---------- 讀畫面 ---------- */

    /// 這一手牌的識別碼，照發的順序
    private func hand() -> [String] {
        var out: [String] = []
        for card in app.descendants(matching: .any).matching(cardRule).allElementsBoundByIndex {
            let id: String = card.identifier
            if !out.contains(id) { out.append(id) }
        }
        return out
    }

    /// 牌上的地點名字：整張念「牌名，種類」
    private func cardName(_ card: String) -> String {
        return byId(card).label.components(separatedBy: "，").first ?? ""
    }

    private func placeId(_ card: String) -> String {
        return card.replacingOccurrences(of: "card-pick-", with: "")
    }

    /// 格子表念的是「第 2 天上午，景福宮，正在選。第 3 天晚上，…」，還沒有的時候是一句話，拆出來是空的
    private func grid() -> [Spot] {
        var out: [Spot] = []
        for one in see("card-grid").label.components(separatedBy: "。") {
            let bits: [String] = one.components(separatedBy: "，")
            let head: [String] = bits[0].replacingOccurrences(of: "第 ", with: "").components(separatedBy: " 天")
            guard bits.count >= 2, head.count == 2, let day = Int(head[0]) else { continue }
            out.append(Spot(day: day, when: head[1], name: bits[1], now: bits.contains("正在選")))
        }
        return out
    }

    /// 已經留下來的站名，照留的順序（不含正在選的）
    private func keptNames() -> [String] {
        return grid().filter { (x: Spot) -> Bool in !x.now }.map { (x: Spot) -> String in x.name }
    }

    /// 現在在第幾輪（從 1 算）：大標有那一輪的字
    private func seeRound(_ round: Int, file: StaticString = #filePath, line: UInt = #line) {
        let word: String = rounds[round - 1]
        let ok: Bool = waitUntil(timeout: 10) { self.byId("start-title").label.contains(word) }
        XCTAssertTrue(ok, "不在第 \(round) 輪（\(word)）：\(byId("start-title").label)", file: file, line: line)
        see("card-keep", file: file, line: line)
    }

    /* ---------- 走法 ---------- */

    /// 按左上角的返回退一輪，等回到第 round 輪。退到第一輪之後再按才回第二步，那一下用 startBack(to: 2)
    private func roundBack(to round: Int, file: StaticString = #filePath, line: UInt = #line) {
        tapId("start-back", file: file, line: line)
        seeRound(round, file: file, line: line)
        seeStartStep(3, file: file, line: line)
        pause()
    }

    /// 開場景，等停在第三步的第 round 輪
    private func openCards(
        _ scene: String, round: Int, _ extra: [String] = [], file: StaticString = #filePath, line: UInt = #line
    ) {
        openScene(scene, extra)
        seeStartStep(3, timeout: 20, file: file, line: line)
        seeRound(round, file: file, line: line)
        pause()
    }

    /// 捲到整張看得到。大字時下面那一條很高，共用的 bring 從 0.66 開始拖會拖到它，這裡從畫面中間拖
    private func reach(_ id: String) {
        let element: XCUIElement = byId(id)
        for _ in 0..<12 {
            let box: CGRect = element.frame
            if !placed(box) || box.maxY > bottomLimit(false) {
                drag(0.5, 0.25)
            } else if box.minY < 64 {
                drag(0.3, 0.5)
            } else {
                return
            }
        }
    }

    /// 選這一張：只有它是選中的，牌下面那張卡和格子表講的是同一格。回那一格
    @discardableResult
    private func pick(_ card: String, file: StaticString = #filePath, line: UInt = #line) -> Spot {
        let all: [String] = hand()
        if !byId(card).isSelected {
            reach(card)
            byId(card).tap()
        }
        let on: Bool = waitUntil(timeout: 5) { self.byId(card).isSelected }
        XCTAssertTrue(on, "點了 \(card)，沒有變成選中的", file: file, line: line)
        for other in all where other != card {
            XCTAssertFalse(byId(other).isSelected, "同時選中兩張：\(card)、\(other)", file: file, line: line)
        }
        let name: String = cardName(card)
        var spot: Spot? = nil
        let drawn: Bool = waitUntil(timeout: 5) {
            spot = self.grid().first { (x: Spot) -> Bool in x.now }
            return spot?.name == name
        }
        XCTAssertTrue(drawn, "選了「\(name)」，格子表沒有畫出它：\(byId("card-grid").label)", file: file, line: line)
        let hit: Spot = spot ?? Spot(day: 0, when: "", name: name, now: true)
        let info: String = see("card-info", file: file, line: line).label
        XCTAssertTrue(info.contains("第 \(hit.day) 天\(hit.when)"), "卡上寫的跟格子表不一樣：\(info)", file: file, line: line)
        return hit
    }

    /// 等這幾張牌都不見。換手的時候舊的在淡出，不能邊等邊叫 hand()：數到一半牌不見了會記一條失敗
    private func waitGone(_ cards: [String], file: StaticString = #filePath, line: UInt = #line) {
        let gone: Bool = waitUntil(timeout: 10) {
            cards.allSatisfy { (id: String) -> Bool in !self.isThere(id) }
        }
        XCTAssertTrue(gone, "還看得到上一手的牌：\(cards)", file: file, line: line)
        pause()
    }

    /// 選這一手的第 at 張、按「留這張」，等牌換掉。回那張牌的識別碼和站名
    private func keep(_ at: Int = 0, file: StaticString = #filePath, line: UInt = #line) -> (id: String, name: String) {
        let cards: [String] = hand()
        XCTAssertFalse(cards.isEmpty, "這一輪沒有牌", file: file, line: line)
        guard !cards.isEmpty else { return (id: "", name: "") }
        let card: String = cards[min(at, cards.count - 1)]
        pick(card, file: file, line: line)
        let name: String = cardName(card)
        tapStartBar("card-keep", file: file, line: line)
        waitGone(cards, file: file, line: line)
        return (id: placeId(card), name: name)
    }

    /// 排好的這趟出來了，是 days 天，開一趟釘在下面那一條收掉
    private func seePlanned(_ days: Int, file: StaticString = #filePath, line: UInt = #line) {
        see("day-tab-1", timeout: 20, file: file, line: line)
        see("day-tab-\(days)", file: file, line: line)
        XCTAssertFalse(isThere("day-tab-\(days + 1)"), "應該只有 \(days) 天", file: file, line: line)
        let gone: Bool = waitUntil(timeout: 5) { !self.isThere("start-bar") }
        XCTAssertTrue(gone, "排好了，開一趟釘在下面那一條還在", file: file, line: line)
    }

    /// 留下來的每一站都在格子表畫的那一天、那個時段。spots 是按「排」之前最後一次讀的格子表：
    /// 後面留的牌可能讓前面的換位置，不能拿留的當下那一格比
    private func mustBeThere(
        _ kept: [(id: String, name: String)], _ spots: [Spot], file: StaticString = #filePath, line: UInt = #line
    ) {
        for one in kept {
            guard let spot = spots.first(where: { (x: Spot) -> Bool in x.name == one.name }) else {
                XCTFail("留了「\(one.name)」，格子表上沒有", file: file, line: line)
                continue
            }
            if !isThere("day-head-\(spot.day)") {
                showDay(spot.day, file: file, line: line)
            }
            // 站的列念「上午，景福宮，…」。近郊的用掉整個白天，排在上午那一格
            let when: String = spot.when == "整個白天" ? "上午" : spot.when
            let row: String = see("stop-row-\(one.id)", file: file, line: line).label
            XCTAssertTrue(
                row.hasPrefix(when), "「\(one.name)」畫在第 \(spot.day) 天\(spot.when)，排出來是：\(row)", file: file, line: line)
        }
    }

    /* ---------- 五輪走完 ---------- */

    func test01五輪走完_排在格子表畫的那一格() {
        openCards("cards", round: 1)
        XCTAssertEqual(hand().count, 3, "一手要有三張：\(hand())")
        XCTAssertTrue(byId(hand().first ?? "").isSelected, "每一手先選第一張")
        XCTAssertTrue(see("start-aside").label.contains("4 輪"), byId("start-aside").label)
        var kept: [(id: String, name: String)] = []
        for round in 1...5 {
            seeRound(round)
            XCTAssertEqual(keptNames(), kept.map { (x: (id: String, name: String)) -> String in x.name }, "格子表沒有跟著填")
            XCTAssertFalse(isThere("start-go"), "還沒選完，不該有幫我排")
            shot("第\(round)輪")
            if round == 5 {
                XCTAssertTrue(see("start-aside").label.contains("最後一輪"), byId("start-aside").label)
            }
            // 輪流留第一、二、三張，不是都留原本選著的
            kept.append(keep((round - 1) % 3))
        }

        // 選完了：只剩「幫我排」
        let go: XCUIElement = see("start-go")
        XCTAssertTrue(go.label.contains("幫我排"), go.label)
        barAboveTabs("start-go")
        for id in ["card-keep", "card-redeal", "start-skip", "start-aside", "card-info"] {
            XCTAssertFalse(isThere(id), "五輪選完了，不該還有 \(id)")
        }
        let spots: [Spot] = grid()
        XCTAssertEqual(spots.count, 5, byId("card-grid").label)
        XCTAssertFalse(spots.contains { (x: Spot) -> Bool in x.now }, "選完了，不該還有正在選的")
        shot("選完五輪")

        // 選完了按返回：退回第五輪，三張和留的那張都還在，再留一次
        roundBack(to: 5)
        XCTAssertFalse(isThere("start-go"), "退回第五輪了，不該還有幫我排")
        XCTAssertEqual(keptNames().count, 4, byId("card-grid").label)
        XCTAssertTrue(byId("card-pick-\(kept[4].id)").isSelected, "退回第五輪，選中的不是原本留的那張")
        XCTAssertEqual(keep((5 - 1) % 3).id, kept[4].id, "退回第五輪，三張的順序變了")
        see("start-go")

        tapStartBar("start-go")
        seePlanned(5)
        see("planned-card")
        pause()
        shot("排好了")
        mustBeThere(kept, spots)
        shot("留的站在那一天")
    }

    /* ---------- 換三張、選幾張就直接排 ---------- */

    func test02換一次三張_留兩張再按直接排() {
        openCards("cards", round: 1)
        let first: [String] = hand()
        XCTAssertTrue(see("card-redeal").label.contains("換三張"), byId("card-redeal").label)
        tapStartBar("card-redeal")
        waitGone(first)
        seeRound(1)
        let second: [String] = hand()
        XCTAssertFalse(second.isEmpty, "換三張之後沒有牌")
        XCTAssertTrue(Set<String>(first).isDisjoint(with: second), "換掉的又發出來：\(first)、\(second)")
        XCTAssertFalse(isThere("card-redeal"), "一輪只能換一次")
        XCTAssertEqual(keptNames(), [], "換牌不算留")
        shot("換過三張")

        var kept: [(id: String, name: String)] = []
        kept.append(keep())
        seeRound(2)
        see("card-redeal")
        kept.append(keep(1))
        seeRound(3)
        // 最後正在選的那一張沒有按留，不算留
        let spots: [Spot] = grid().filter { (x: Spot) -> Bool in !x.now }
        XCTAssertEqual(spots.count, 2, byId("card-grid").label)
        skipCards()
        seePlanned(5)
        mustBeThere(kept, spots)
        // 換掉的那三張這趟先不排
        for day in 1...5 {
            if !isThere("day-head-\(day)") { showDay(day) }
            for card in first {
                XCTAssertFalse(isThere("stop-row-\(placeId(card))"), "換掉的 \(card) 又排進第 \(day) 天")
            }
        }
    }

    func test03一張沒留直接排() {
        openCards("cards", round: 1)
        // 只是點了別張，沒按留
        pick(hand().last ?? "")
        skipCards()
        seePlanned(5)
        see("planned-card")
        pause()
        shot("一張沒留直接排")
    }

    /* ---------- 選到一半離開 ---------- */

    func test04選到一半_切分頁還在_一輪一輪退回去改日期() {
        openScene("start")
        seeStartStep(1)
        fillStart(from: 3, to: 7)
        seeRound(1)
        pause()
        let firstHand: [String] = hand()
        let one: (id: String, name: String) = keep()
        seeRound(2)
        let secondHand: [String] = hand()
        let two: (id: String, name: String) = keep(1)
        let kept: [(id: String, name: String)] = [one, two]
        let names: [String] = kept.map { (x: (id: String, name: String)) -> String in x.name }
        seeRound(3)
        let cards: [String] = hand()
        XCTAssertEqual(keptNames(), names)

        openTab("me")
        openTab("trip")
        seeStartStep(3)
        seeRound(3)
        XCTAssertEqual(keptNames(), names, "切分頁回來，留的不見了")
        XCTAssertEqual(hand(), cards, "切分頁回來，牌被重發了")

        // 返回先退回上一輪：原本的三張和留的那一張都還在
        roundBack(to: 2)
        XCTAssertEqual(hand(), secondHand, "退回第二輪，不是原本那三張")
        XCTAssertTrue(byId("card-pick-\(two.id)").isSelected, "退回第二輪，選中的不是留過的那張")
        XCTAssertEqual(keptNames(), [one.name], "退回第二輪，第二輪留的還在格子表上")
        shot("退回第二輪")
        roundBack(to: 1)
        XCTAssertEqual(hand(), firstHand, "退回第一輪，不是原本那三張")
        XCTAssertEqual(keptNames(), [], "退回第一輪，還有留下來的")

        // 退到第一輪再按才回第二步；什麼都沒改再前進，同一手牌
        startBack(to: 2)
        startBack(to: 1)
        XCTAssertTrue(see("trip-range").label.contains("共 5 天"), byId("trip-range").label)
        startNext(to: 2)
        startNext(to: 3)
        seeRound(1)
        XCTAssertEqual(hand(), firstHand, "條件沒變，牌不該重發")

        // 改成六天：從第一輪選。手上的牌不一定同一手，不比
        startBack(to: 2)
        startBack(to: 1)
        tapDay(dayISO(3))
        tapDay(dayISO(8))
        let longer: Bool = waitUntil(timeout: 5) { self.byId("trip-range").label.contains("共 6 天") }
        XCTAssertTrue(longer, "日期沒改成六天：\(byId("trip-range").label)")
        startNext(to: 2)
        startNext(to: 3)
        seeRound(1)
        pause()
        let again: [(id: String, name: String)] = [keep()]
        seeRound(2)
        pause()
        shot("改成六天-第二輪")
        let spots: [Spot] = grid().filter { (x: Spot) -> Bool in !x.now }
        skipCards()
        seePlanned(6)
        mustBeThere(again, spots)
    }

    /// 留錯了：退回上一輪改留另一張，接著選。原本留的那張不在格子表、也不會排進去
    func test11留錯了_退回上一輪改留另一張() {
        openCards("cards", round: 1)
        let first: (id: String, name: String) = keep()
        seeRound(2)
        let wrong: (id: String, name: String) = keep()
        seeRound(3)
        roundBack(to: 2)
        XCTAssertEqual(byId("start-back").label, "回上一輪")
        XCTAssertTrue(byId("card-pick-\(wrong.id)").isSelected, "退回來，選中的不是留過的那張")
        let right: (id: String, name: String) = keep(1)
        XCTAssertNotEqual(right.id, wrong.id)
        seeRound(3)
        XCTAssertEqual(keptNames(), [first.name, right.name], "格子表上留的不對")
        XCTAssertFalse(hand().contains("card-pick-\(wrong.id)"), "改掉的那張又發出來")
        pause()
        shot("改留另一張")
        let spots: [Spot] = grid().filter { (x: Spot) -> Bool in !x.now }
        skipCards()
        seePlanned(5)
        mustBeThere([first, right], spots)
        for day in 1...5 {
            if !isThere("day-head-\(day)") { showDay(day) }
            XCTAssertFalse(isThere("stop-row-\(wrong.id)"), "改掉的「\(wrong.name)」排進第 \(day) 天")
        }
    }

    /// 場景寫的存檔停在第三輪，這裡多留一張再關：重開接在第四輪，才是 app 自己存的
    func test05選到一半_關掉重開還在() {
        openCards("cards-half", round: 3)
        XCTAssertEqual(keptNames().count, 2, byId("card-grid").label)
        let third: [String] = hand()
        _ = keep()
        seeRound(4)
        let names: [String] = keptNames()
        XCTAssertEqual(names.count, 3, byId("card-grid").label)
        let cards: [String] = hand()
        // 存檔晚 0.3 秒才寫（AppStore 的 saveDelay），等它寫完再關
        pause(2)

        app.terminate()
        launch(reset: false)
        seeTabBar(timeout: 40)
        seeStartStep(3, timeout: 20)
        seeRound(4)
        pause()
        XCTAssertEqual(keptNames(), names, "重開之後，留的不見了")
        XCTAssertEqual(hand(), cards, "重開之後，牌被重發了")
        shot("重開之後接著選")
        // 前面幾輪也存著，退得回去
        roundBack(to: 3)
        XCTAssertEqual(hand(), third, "重開之後退回第三輪，不是原本那三張")
        XCTAssertEqual(keptNames(), Array(names.prefix(2)))
        roundBack(to: 2)
        roundBack(to: 1)
        // 前兩步填的也帶回來了
        startBack(to: 2)
        for id in ["arrive-am", "leave-pm", "base-C", "people-2"] {
            XCTAssertTrue(see(id).isSelected, "重開之後，第二步的 \(id) 沒有留著")
        }
        startBack(to: 1)
        XCTAssertTrue(see("city-other").label.contains("首爾"), "重開之後，城市變成沒選：\(byId("city-other").label)")
        XCTAssertTrue(see("trip-range").label.contains("共 5 天"), byId("trip-range").label)
    }

    /// 放太久，出發日過了：不接著選，從第一步空白開始，之前留的也不會跑出來
    func test06選到一半_出發日過了就重新開始() {
        openScene("cards-old")
        seeStartStep(1, timeout: 20)
        XCTAssertFalse(isThere("card-keep"), "出發日過了，不該接著選牌")
        fillStart(from: 3, to: 7)
        seeRound(1)
        XCTAssertEqual(keptNames(), [], "上次留的跑出來了")
    }

    /* ---------- 下次再來的站 ---------- */

    /// 國立中央博物館（p44）放在下次再來，本來就會先排：最上面講一聲，五輪都不拿來發，排完在這趟裡。
    /// 用八天，留了五張還有空位放它
    func test07下次再來的站不拿來發() {
        openScene("start-wanted")
        seeStartStep(1)
        fillStart(from: 3, to: 10)
        seeRound(1)
        pause()
        see("start-wanted")
        let wanted: String = "card-pick-p44"
        // 它是主要景點，第一輪最可能發到：換一手多看三張
        let first: [String] = hand()
        XCTAssertFalse(first.contains(wanted), "下次再來的站被拿來發了")
        shot("會先排的那一句在牌上面")
        tapStartBar("card-redeal")
        waitGone(first)
        for round in 1...5 {
            seeRound(round)
            XCTAssertFalse(hand().contains(wanted), "第 \(round) 輪，下次再來的站被拿來發了")
            _ = keep()
        }
        tapStartBar("start-go")
        seePlanned(8)
        seeText("排進去了", timeout: 10)
        shot("下次再來的排進去了")
    }

    /* ---------- 天數多、深色、大字 ---------- */

    /// 十四天：格子表左右捲，正在選的那一格自己捲進來（看截圖）
    func test08十四天的格子表() {
        openCards("cards-long", round: 3)
        reach("card-grid")
        pause()
        shot("十四天-第三輪")
        _ = keep(1)
        seeRound(4)
        reach("card-grid")
        pause()
        shot("十四天-第四輪")
    }

    func test09深色() {
        openCards("cards-half", round: 3, ["-uitest-dark"])
        shot("深色-第三輪")
        pick(hand().last ?? "")
        pause()
        shot("深色-選了另一張")
        reach("card-grid")
        pause()
        shot("深色-格子表")
    }

    /// 輔助使用的大字：牌改成一張一列，格子表改成一行一站；三顆按鈕都在分頁列上面、按得到
    func test10深色大字() {
        openCards("cards-half", round: 3, bigText + ["-uitest-dark"])
        for id in ["card-keep", "card-redeal", "start-skip"] {
            barAboveTabs(id)
        }
        shot("深色大字-第三輪")
        let cards: [String] = hand()
        XCTAssertEqual(cards.count, 3, "一手要有三張：\(cards)")
        guard cards.count == 3 else { return }
        let a: CGRect = byId(cards[0]).frame
        let b: CGRect = byId(cards[1]).frame
        XCTAssertGreaterThanOrEqual(b.minY, a.maxY - 1, "大字時牌沒有一張一列")
        pick(cards[2])
        pause()
        shot("深色大字-選第三張")
        reach("card-info")
        pause()
        shot("深色大字-這張排在哪")
        reach("card-grid")
        pause()
        shot("深色大字-格子表")
        tapStartBar("card-keep")
        waitGone(cards)
        seeRound(4)
        XCTAssertEqual(keptNames().count, 3, byId("card-grid").label)
        shot("深色大字-第四輪")
        skipCards()
        seePlanned(5)
    }
}
