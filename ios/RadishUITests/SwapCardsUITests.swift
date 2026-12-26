import XCTest

/// 換一個的三張牌（2026-12-24 介面重新規劃片 10，Screens/StopScreenParts.swift 的 StopSwapPane、Components/PlaceCard.swift）。
/// 2026-12-26 起叫得到 AI 是請 AI 找三個（StopMenuUITests），這裡都不接 AI，或沒網路、句數用完，才會發牌。
/// 從這趟的站列右邊的「改」進去。點牌只是換選中的，按「換成這張」（stop-swap-confirm）才換；
/// 「都不要，再發三張」（stop-swap-more）照同一個順序往下發，發完照實講（stop-swap-end），不繞回前面。
/// 都用首爾的場景：手機只發得出首爾的牌。
/// 場景 seoul-lock：第 2 天下午明洞逛街（p10），小站、隔壁帶多，候選有二十幾張。
/// 這一帶沒有可以換的，按「看別帶的」（stop-swap-else）發別的區的牌（2026-12-25）。
/// 場景 seoul-swap-few、seoul-swap-none、seoul-swap-nowhere、seoul-swap-quota 在 App/UITestScenes+Menu.swift
final class SwapCardsUITests: SceneUITestCase {
    /// 一張牌的識別碼。stop-swap- 開頭的還有按鈕和說明，數牌只認地點代號
    private let cardRule: NSPredicate = NSPredicate(format: "identifier MATCHES %@", "stop-swap-p[0-9]+[a-z]?")
    private let bigText: [String] = [
        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM",
    ]

    /* ---------- 走法 ---------- */

    /// 這趟分頁：按那一列的「改」→ 換一個。半頁裡是牌還是一句話，由呼叫的測試自己等
    private func openSwap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        tapId("stop-more-\(id)", file: file, line: line)
        see("stop-menu-when", file: file, line: line)
        pause(0.6)
        tapId("stop-menu-swap", inSheet: true, file: file, line: line)
        waitGone("stop-menu-when", "按了換一個，改這一站的半頁還在", file: file, line: line)
        pause()
    }

    /// 開場景、切到第 2 天、開明洞逛街的換一個，等牌發好
    private func openCards(_ extra: [String] = [], file: StaticString = #filePath, line: UInt = #line) {
        openScene("seoul-lock", extra)
        showDay(2, file: file, line: line)
        openSwap("p10", file: file, line: line)
        see("stop-swap-confirm", file: file, line: line)
    }

    private func waitGone(_ id: String, _ message: String, file: StaticString = #filePath, line: UInt = #line) {
        let gone: Bool = waitUntil(timeout: 10) { !self.isThere(id) }
        XCTAssertTrue(gone, message, file: file, line: line)
    }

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
    private func cardName(_ id: String) -> String {
        return byId(id).label.components(separatedBy: "，").first ?? ""
    }

    /// 選中的只有 id 那一張，牌下面那張卡講的也是它
    private func mustPick(_ id: String, _ all: [String], file: StaticString = #filePath, line: UInt = #line) {
        let on: Bool = waitUntil(timeout: 5) { self.byId(id).isSelected }
        XCTAssertTrue(on, "\(id) 沒有變成選中的", file: file, line: line)
        for other in all where other != id {
            XCTAssertFalse(byId(other).isSelected, "同時選中兩張：\(id)、\(other)", file: file, line: line)
        }
        let name: String = cardName(id)
        XCTAssertFalse(name.isEmpty, "\(id) 沒有念牌名", file: file, line: line)
        let info: XCUIElement = see("stop-swap-info", file: file, line: line)
        let told: Bool = waitUntil(timeout: 5) { info.label.contains(name) }
        XCTAssertTrue(told, "牌下面那張卡講的不是「\(name)」：\(info.label)", file: file, line: line)
    }

    /// 按「再發」，等牌換成下一手，回新的那一手
    private func dealMore(_ before: [String], file: StaticString = #filePath, line: UInt = #line) -> [String] {
        tapId("stop-swap-more", inSheet: true, file: file, line: line)
        // 舊的牌淡出的時候兩手會同時在，等舊的都不見才數。不能邊等邊叫 hand()：數到一半牌不見了會記一條失敗
        let changed: Bool = waitUntil(timeout: 8) {
            before.allSatisfy { (id: String) -> Bool in !self.isThere(id) }
        }
        XCTAssertTrue(changed, "按了再發，還看得到上一手的牌：\(before)", file: file, line: line)
        pause()
        let now: [String] = hand()
        XCTAssertFalse(now.isEmpty, "按了再發，沒有牌", file: file, line: line)
        return now
    }

    /* ---------- 選、換、復原 ---------- */

    /// 三張牌先選中第一張；選第二張不會直接換；按「換成這張」才換；標題旁的復原退回來
    func test01三張牌_選另一張_換成這張_復原() {
        openCards()
        let first: [String] = hand()
        XCTAssertEqual(first.count, 3, "一手要有三張：\(first)")
        guard first.count == 3 else { return }
        let whenLine: XCUIElement = see("stop-swap-when")
        let when: String = whenLine.label
        XCTAssertTrue(when.contains("第 2 天下午"), "沒有寫是哪一天哪個時段：\(when)")
        XCTAssertEqual(see("stop-swap-phone").label, "手機自己排的，沒有問 AI")
        XCTAssertFalse(isThere("stop-swap-pass"), "不是句數用完，不該放通行證")
        // 那一行是捲動區第一塊，超出捲動區上緣的部分會被切掉（2026-12-24 截圖看到上半截不見）
        let area: XCUIElement = app.scrollViews.containing(.any, identifier: "stop-swap-when").firstMatch
        XCTAssertTrue(area.exists, "找不到換一個半頁的捲動區")
        XCTAssertGreaterThanOrEqual(whenLine.frame.minY, area.frame.minY - 1, "標題下面那一行上半截被切掉了")
        // 並排：三張一樣高，左到右
        let left: CGRect = byId(first[0]).frame
        let right: CGRect = byId(first[2]).frame
        XCTAssertLessThan(left.maxX, right.minX, "三張牌沒有並排")
        mustPick(first[0], first)
        shot("換一個-三張牌-選第一張")

        tapId(first[1], inSheet: true)
        mustPick(first[1], first)
        pause()
        shot("換一個-選第二張")
        XCTAssertTrue(byId("stop-swap-confirm").exists, "點牌只是選，半頁不該收掉")
        XCTAssertEqual(hand(), first, "點牌之後，這一手不該變")

        let name: String = cardName(first[1])
        let place: String = first[1].replacingOccurrences(of: "stop-swap-", with: "")
        tapId("stop-swap-confirm", inSheet: true)
        waitGone("stop-swap-confirm", "按了換成這張，半頁沒有收掉")
        waitGone("stop-row-p10", "換掉之後，清單還有原本那一站")
        let row: XCUIElement = see("stop-row-\(place)")
        XCTAssertTrue(row.label.contains(name), "換上去的不是選中的那一張：\(row.label)")
        seeText("換成「\(name)」了")
        shot("換一個-換好了")

        undoFromTitle()
        see("stop-row-p10")
        waitGone("stop-row-\(place)", "復原之後，換上去的那一站還在")
        shot("換一個-復原之後")
    }

    /// 看了牌、選了別張，按關閉就是沒換
    func test02看了牌不換_行程沒動() {
        openCards()
        let first: [String] = hand()
        XCTAssertGreaterThan(first.count, 1, "這一手不到兩張：\(first)")
        guard first.count > 1 else { return }
        tapId(first[1], inSheet: true)
        mustPick(first[1], first)
        closeSheetAndWait()
        XCTAssertTrue(byId("stop-row-p10").exists, "沒按換成這張，那一站不該不見")
        XCTAssertFalse(isThere("trip-undo"), "沒有改行程，不該有復原")
    }

    /* ---------- 再發、發完 ---------- */

    /// 一直再發到沒有：每一手都沒出現過，最後照實講總共幾張，不繞回第一手；「從第一張再看一次」才回去
    func test03再發到發完_照實講_從第一張再看() {
        openCards()
        let first: [String] = hand()
        XCTAssertEqual(first.count, 3, "一手要有三張：\(first)")
        shot("換一個-第1手")
        var seen: [String] = first
        var now: [String] = first
        var round: Int = 1
        var sawLong: Bool = false
        while isThere("stop-swap-more") && round < 40 {
            XCTAssertFalse(isThere("stop-swap-end"), "還能再發，不該寫沒有別的了")
            now = dealMore(now)
            round += 1
            let again: [String] = now.filter { (id: String) -> Bool in seen.contains(id) }
            XCTAssertTrue(again.isEmpty, "第 \(round) 手有前面發過的牌：\(again)")
            XCTAssertLessThanOrEqual(now.count, 3, "第 \(round) 手超過三張：\(now)")
            seen += now
            if let top = now.first {
                mustPick(top, now)
            }
            // 每一手都截：有畫場景圖的、只有種類圖示的牌都要看得到
            shot("換一個-第\(round)手")
            // 名字最長的那一張：牌面收成三行，選中之後下面那張卡要看得到全名。那天剛好沒發到就不看
            if now.contains("stop-swap-p13c") {
                sawLong = true
                tapId("stop-swap-p13c", inSheet: true)
                mustPick("stop-swap-p13c", now)
                pause()
                // 說明卡整張都在按鈕上面，沒有被切掉；花費寫在離上一站多久的前面
                let info: XCUIElement = byId("stop-swap-info")
                XCTAssertLessThanOrEqual(
                    info.frame.maxY, byId("stop-swap-confirm").frame.minY, "牌名很長時說明卡下緣被切掉了")
                let told: String = info.label
                if let cost = told.range(of: "花費約"), let way = told.range(of: "離上一站") {
                    XCTAssertLessThan(cost.lowerBound, way.lowerBound, "花費要寫在站名下面：\(told)")
                } else {
                    XCTFail("說明卡少了花費或離上一站多久：\(told)")
                }
                shot("換一個-牌名很長")
            }
        }
        if !sawLong {
            NSLog("%@", "[SwapCards] 這次沒有發到牌名最長的 p13c")
        }
        XCTAssertGreaterThan(round, 1, "明洞逛街的候選應該不只一手")
        XCTAssertFalse(isThere("stop-swap-more"), "發了四十手還有，可能繞回前面了")
        let end: String = bring("stop-swap-end", inSheet: true).label
        XCTAssertEqual(end, "\(seen.count) 張都發完了，沒有別的了。")
        bring("stop-swap-again", inSheet: true)
        shot("換一個-發完了")

        tapId("stop-swap-again", inSheet: true)
        waitGone("stop-swap-again", "按了從第一張再看一次，還停在最後一手")
        pause()
        XCTAssertEqual(hand(), first, "從第一張再看一次，不是一開始那一手")
        mustPick(first[0], first)
        XCTAssertTrue(byId("stop-swap-more").exists, "回到第一手，要能再發")
        shot("換一個-從第一張再看一次")
    }

    /// 再發之後按換成這張，換上去的是現在這一手選中的，不是第一手的
    func test04再發三張之後換() {
        openCards()
        let first: [String] = hand()
        let second: [String] = dealMore(first)
        guard let top = second.first else {
            XCTFail("再發之後沒有牌")
            return
        }
        mustPick(top, second)
        let place: String = top.replacingOccurrences(of: "stop-swap-", with: "")
        tapId("stop-swap-confirm", inSheet: true)
        waitGone("stop-swap-confirm", "按了換成這張，半頁沒有收掉")
        see("stop-row-\(place)")
        waitGone("stop-row-p10", "換掉之後，清單還有原本那一站")
        undoFromTitle()
        see("stop-row-p10")
    }

    /* ---------- 牌不夠、沒有牌、換過三輪 ---------- */

    /// 只有兩張：照實寫就這兩張，沒有再發，也沒有從頭再看（本來就都在眼前）
    func test05不到三張() {
        openScene("seoul-swap-few")
        showDay(2)
        openSwap("p49")
        see("stop-swap-confirm")
        let cards: [String] = hand()
        XCTAssertEqual(Set(cards), Set(["stop-swap-p50", "stop-swap-p51"]), "近郊剩下的兩個都要發出來")
        let end: String = see("stop-swap-end").label
        XCTAssertEqual(end, "可以換的就這 2 張，沒有別的了。")
        XCTAssertFalse(isThere("stop-swap-more"), "沒有別的了，不該能再發")
        XCTAssertFalse(isThere("stop-swap-again"), "只有一手，不用從第一張再看")
        // 不到三張靠左，牌不會變大：一張不超過半頁寬的四成
        if let top = cards.first {
            XCTAssertLessThan(byId(top).frame.width, app.frame.width * 0.4, "只有兩張時牌變大了")
        }
        shot("換一個-兩張")
        closeSheetAndWait()
    }

    /// 這一帶一張都沒有：講沒有，按「看別帶的」發別的區的牌，寫離上一站多久；換過去、復原
    func test06這一帶沒有_看別帶的_換了再復原() {
        openScene("seoul-swap-none")
        showDay(2)
        openSwap("p49")
        seeText("這一帶沒有可以換的")
        XCTAssertTrue(hand().isEmpty, "沒有可以換的，不該有牌：\(hand())")
        XCTAssertFalse(isThere("stop-swap-confirm"), "沒有牌，不該有換成這張")
        shot("換一個-這一帶沒有")

        tapId("stop-swap-else", inSheet: true)
        see("stop-swap-confirm")
        waitGone("stop-swap-none", "發了別帶的牌，那句沒有可以換的還在")
        pause()
        let cards: [String] = hand()
        guard let top = cards.first else {
            XCTFail("按了看別帶的，沒有牌")
            return
        }
        for near in ["stop-swap-p49", "stop-swap-p50", "stop-swap-p51"] {
            XCTAssertFalse(cards.contains(near), "\(near) 是近郊的，已經在這趟裡")
        }
        mustPick(top, cards)
        XCTAssertTrue(see("stop-swap-when").label.contains("不在這一帶"), byId("stop-swap-when").label)
        let info: String = byId("stop-swap-info").label
        XCTAssertTrue(info.contains("住的地方") && info.contains("分鐘（估）"), "沒有寫離多遠：\(info)")
        shot("換一個-別帶的牌")

        let place: String = top.replacingOccurrences(of: "stop-swap-", with: "")
        tapId("stop-swap-confirm", inSheet: true)
        waitGone("stop-swap-confirm", "按了換成這張，半頁沒有收掉")
        see("stop-row-\(place)")
        waitGone("stop-row-p49", "換掉之後，清單還有原本那一站")
        undoFromTitle()
        see("stop-row-p49")
        waitGone("stop-row-\(place)", "復原之後，換上去的那一站還在")
    }

    /// 別帶也沒有：照實講，不放按鈕
    func test11別帶也沒有_只講不放按鈕() {
        openScene("seoul-swap-nowhere")
        showDay(2)
        openSwap("p49")
        seeText("別帶也沒有可以換的")
        XCTAssertFalse(isThere("stop-swap-else"), "別帶也沒有，不該有看別帶的")
        XCTAssertTrue(hand().isEmpty, "沒有可以換的，不該有牌：\(hand())")
        shot("換一個-別帶也沒有")
        closeSheetAndWait()
    }

    /// 換過三輪的不再發；剩最後一輪的先講，換完那一站就不能再換
    func test07換過三輪_最後一輪先講() {
        openScene("seoul-swap-none")
        showDay(2)
        openSwap("p10")
        seeText("已經換過三輪了")
        XCTAssertTrue(hand().isEmpty, "換過三輪，不該再發牌：\(hand())")
        XCTAssertTrue(hasText("不能再換"), "換過三輪，要照實寫不能再換")
        XCTAssertFalse(hasText("挑一個就好"), "沒有牌，不該叫人挑一個")
        see("stop-swap-own")
        shot("換一個-換過三輪")
        // 不是死路：按了開自己加一站
        tapId("stop-swap-own", inSheet: true)
        waitGone("stop-swap-limit", "按了自己加一站，換一個的半頁還在")
        see("add-name")
        closeSheetAndWait()

        openSwap("p29")
        see("stop-swap-confirm")
        let last: XCUIElement = anyElements(containing: "這是最後一輪").firstMatch
        XCTAssertTrue(last.waitForExistence(timeout: 5), "剩最後一輪，按之前要先講")
        guard let top = hand().first else {
            XCTFail("石村湖散步的換一個沒有牌")
            return
        }
        bring("stop-swap-confirm", inSheet: true)
        shot("換一個-最後一輪")
        let place: String = top.replacingOccurrences(of: "stop-swap-", with: "")
        tapId("stop-swap-confirm", inSheet: true)
        waitGone("stop-swap-confirm", "按了換成這張，半頁沒有收掉")
        see("stop-row-\(place)")
        openSwap(place)
        seeText("已經換過三輪了")
        closeSheetAndWait()
        // 復原之後次數也跟著退：又是最後一輪，能換
        undoFromTitle()
        openSwap("p29")
        see("stop-swap-confirm")
        closeSheetAndWait()
    }

    /// 自己加的站沒有記在哪一帶：照實寫是從全首爾挑的，不寫成這一帶
    func test08自己加的站_從全首爾挑() {
        openScene("seoul-stop-own")
        showDay(2)
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-m", "測試用的小店")
        let row: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "第 2 天沒看到自己加的那一站")
        openSwap(row.identifier.replacingOccurrences(of: "stop-row-", with: ""))
        let when: String = see("stop-swap-when").label
        XCTAssertTrue(when.contains("從全首爾挑"), "沒有寫是從全首爾挑的：\(when)")
        XCTAssertFalse(hand().isEmpty, "全首爾的小站，不該一張都沒有")
        shot("換一個-自己加的站")
        closeSheetAndWait()
    }

    /* ---------- 深色、大字 ---------- */

    func test09深色_三張牌() {
        openCards(["-uitest-dark"])
        mustPick(hand().first ?? "", hand())
        shot("深色-換一個-三張牌")
        closeSheetAndWait()
    }

    /// 輔助使用的大字：牌改成一張一列，「換成這張」捲得到、按得到
    func test10深色大字_改成直排() {
        openCards(bigText + ["-uitest-dark"])
        shot("深色大字-換一個")
        let cards: [String] = hand()
        XCTAssertEqual(cards.count, 3, "一手要有三張：\(cards)")
        guard cards.count == 3 else { return }
        let a: CGRect = byId(cards[0]).frame
        let b: CGRect = byId(cards[1]).frame
        XCTAssertGreaterThanOrEqual(b.minY, a.maxY - 1, "大字時牌沒有一張一列")
        XCTAssertEqual(a.minX, b.minX, accuracy: 1, "直排的牌左邊沒有對齊")
        tapId(cards[2], inSheet: true)
        mustPick(cards[2], cards)
        shot("深色大字-換一個-選第三張")
        let confirm: XCUIElement = bring("stop-swap-confirm", inSheet: true)
        XCTAssertTrue(confirm.isHittable, "大字時捲不到換成這張")
        shot("深色大字-換一個-換成這張")
        let place: String = cards[2].replacingOccurrences(of: "stop-swap-", with: "")
        confirm.tap()
        waitGone("stop-swap-confirm", "按了換成這張，半頁沒有收掉")
        see("stop-row-\(place)")
        bring("stop-row-\(place)")
        shot("深色大字-換一個-換好了")
    }

    /* ---------- 接了 AI、但現在叫不到 ---------- */

    /// 沒網路：直接發牌，寫沒有問 AI
    func test12沒網路_退回三張牌() {
        openCards(["-uitest-dest", "endpoint", "-uitest-ai", "swap", "-uitest-agreed", "-uitest-offline"])
        XCTAssertEqual(hand().count, 3, "沒網路也要發得出三張：\(hand())")
        XCTAssertTrue(see("stop-swap-phone").label.contains("沒有問 AI"), byId("stop-swap-phone").label)
        XCTAssertFalse(isThere("swap-ask-go"), "沒網路，不該還停在請 AI 找")
        shot("換一個-沒網路")
        closeSheetAndWait()
    }

    /// 句數用完：一樣發牌，旁邊放通行證，按了開付費頁
    func test13句數用完_三張牌旁邊有通行證() {
        openScene("seoul-swap-quota", ["-uitest-dest", "endpoint", "-uitest-ai", "swap", "-uitest-agreed", "-uitest-pass", "ok"])
        showDay(2)
        openSwap("p10")
        see("stop-swap-confirm")
        XCTAssertEqual(hand().count, 3, "句數用完也要發得出三張：\(hand())")
        let line: String = see("stop-swap-phone").label
        XCTAssertTrue(line.contains("沒有問 AI") && line.contains("句數用完"), line)
        shot("換一個-句數用完")
        tapId("stop-swap-pass", inSheet: true)
        see("pass-main")
        shot("換一個-句數用完-付費頁")
    }
}
