// 2026-12-10 多米改版第二批：旅遊類型各一套平常的我、問 AI 最多的、去過的地方、成就。
import XCTest

@testable import RadishCore

final class TripMoreTests: XCTestCase {
    private func state() -> AppState {
        var d: AppState = AppState()
        d.settings = defaultSettings()
        let draft: TripDraft = TripDraft(city: "seoul", start: "2026-12-01", days: 3, arrive: .pm, leave: .pm, people: 1)
        d.trip = generate(draft, defaultSettings())
        return d
    }

    // MARK: 旅遊類型

    func test換旅遊類型_各存一套_切回來原樣() {
        var d: AppState = state()
        d.settings.walk = .less
        XCTAssertTrue(switchKind(&d, .family))
        XCTAssertEqual(d.kind, .family)
        XCTAssertEqual(d.settings.walk, .less, "第一次切過去先照抄現在這一套")
        d.settings.walk = .lots
        XCTAssertTrue(switchKind(&d, .solo))
        XCTAssertEqual(d.settings.walk, .less, "回個人遊是個人遊那一套")
        XCTAssertEqual(settingsOf(d, .family)?.walk, .lots, "親子遊那一套留著")
        XCTAssertFalse(switchKind(&d, .solo), "本來就是這一種，不動")
    }

    func test換旅遊類型_學到的不排跟著走_這趟標成要重排() {
        var d: AppState = state()
        d.settingsDirty = false
        d.settings.learned = [Learned(id: "x", kind: .place, key: "p1", n: "某一站", source: "第 1 天")]
        switchKind(&d, .couple)
        XCTAssertEqual(d.settings.learned.count, 1)
        XCTAssertTrue(d.settingsDirty, "這趟是個人遊，換成情侶就要能照新的重排")
    }

    func test旅遊類型_舊檔讀得出來_存了再讀還在() throws {
        let old: AppState = try JSONDecoder().decode(AppState.self, from: Data("{}".utf8))
        XCTAssertEqual(old.kind, .solo)
        XCTAssertTrue(old.kindSettings.isEmpty)
        var d: AppState = state()
        switchKind(&d, .friends)
        d.trip?.kind = .friends
        let back: AppState = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.kind, .friends)
        XCTAssertNotNil(back.kindSettings[.solo])
        XCTAssertEqual(back.trip?.kind, .friends)
        XCTAssertEqual(kindLine(back.trip!), "這趟是朋友多人。")
    }

    func test開一趟選了類型_排出來的這趟記著() {
        var draft: TripDraft = TripDraft(city: "seoul", start: "2026-12-01", days: 2, arrive: .pm, leave: .pm, people: 3)
        draft.kind = .family
        let t: Trip = generate(draft, defaultSettings())
        XCTAssertEqual(t.kind, .family)
        XCTAssertEqual(draftOf(t).kind, .family, "重排要帶著")
    }

    // MARK: 問 AI 最多的

    func test問AI最多的_照字分類_多的在前面() {
        let chat: [ChatMsg] = [
            ChatMsg(r: .me, t: "附近有什麼好吃的"),
            ChatMsg(r: .ai, t: "吃吃吃"),
            ChatMsg(r: .me, t: "晚餐想吃烤肉"),
            ChatMsg(r: .me, t: "從明洞怎麼去弘大"),
            ChatMsg(r: .me, t: "明天去哪好玩"),
            ChatMsg(r: .me, t: "宵夜吃什麼"),
        ]
        let list: [AskTopicCount] = askTopics(chat)
        XCTAssertEqual(list.first, AskTopicCount(topic: .food, count: 3))
        XCTAssertEqual(list.count, 3)
        XCTAssertEqual(askTopicOf("明天去哪好玩"), .place)
        XCTAssertEqual(askTopicOf("第二天輕鬆一點，下雨的話改室內"), .plan)
        XCTAssertEqual(askTopicOf("嗨"), .other)
        XCTAssertEqual(askSummaryLine(chat), "這趟問最多的是吃的（3 句），再來是交通（1 句）、去哪玩（1 句）。")
    }

    func test問AI最多的_開一趟那句不算_太少不整理() {
        var wish: ChatMsg = ChatMsg(r: .me, t: "想吃很多烤肉")
        wish.wish = true
        let chat: [ChatMsg] = [wish, ChatMsg(r: .me, t: "吃什麼"), ChatMsg(r: .me, t: "   ")]
        XCTAssertEqual(askTopics(chat), [AskTopicCount(topic: .food, count: 1)])
        XCTAssertNil(askSummaryLine(chat))
    }

    // MARK: 去過的地方

    func test去過的地方_沒拔起來的不算() {
        let d: AppState = state()
        XCTAssertTrue(worldOf(d).isEmpty)
    }

    func test去過的地方_照國家城市分_收起來的和這趟都算() throws {
        var d: AppState = state()
        let item: BasketItem = BasketItem(n: "景福宮", s: .L, c: .sight)
        d.baskets = [
            Basket(id: "b1", title: "首爾 5 天", items: [item, item], start: "2025-05-01", days: 5),
            Basket(id: "b2", title: "空的", items: []),
        ]
        let found: Found = try XCTUnwrap(allItems(d.trip!).first)
        d.trip!.slots[found.si].items[found.ii].status = .pulled
        let w: [WorldCountry] = worldOf(d)
        XCTAssertEqual(w.count, 1)
        XCTAssertEqual(w[0].name, "韓國")
        XCTAssertEqual(w[0].cities.map { $0.info.name }, ["首爾"])
        let trips: [WorldTrip] = w[0].cities[0].trips
        XCTAssertEqual(trips.count, 2, "空的那趟不算")
        XCTAssertNil(trips[0].basketId, "新的在前面：這趟 2026 年")
        XCTAssertEqual(trips[1].basketId, "b1")
        XCTAssertEqual(worldLine(w), "去過 1 個國家、1 個城市，共 2 趟")
        XCTAssertEqual(basketsOutsideWorld(d).map { $0.id }, ["b2"], "去過的地方找不到的，留在我的旅行")
    }

    func test去過的地方_那一列只寫趟名_不帶出發日() {
        var d: AppState = state()
        let item: BasketItem = BasketItem(n: "景福宮", s: .L, c: .sight)
        var kept: Trip = d.trip!
        kept.name = "跟媽媽的首爾"
        d.trip = nil
        d.baskets = [
            // 有留整趟：用趟名
            Basket(id: "b1", title: "跟媽媽的首爾・5/1（四）出發", items: [item], start: "2025-05-01", days: 3, trip: kept),
            // 舊檔沒留整趟：把當時存的標題後面那段拿掉
            Basket(id: "b2", title: "首爾 5 天・3/1（六）出發", items: [item], start: "2025-03-01", days: 5),
            // 標題本來就沒有那一段：照原樣
            Basket(id: "b3", title: "首爾・冬天", items: [item], start: "2025-01-01", days: 4),
        ]
        XCTAssertEqual(d.baskets.map { basketName($0) }, ["跟媽媽的首爾", "首爾 5 天", "首爾・冬天"])
        let trips: [WorldTrip] = worldOf(d)[0].cities[0].trips
        XCTAssertEqual(trips.map { $0.title }, ["跟媽媽的首爾", "首爾 5 天", "首爾・冬天"], "新的在前面，都只寫趟名")
        XCTAssertTrue(basketsOutsideWorld(d).isEmpty, "有去過的站的趟都在去過的地方")
    }

    // MARK: 成就

    /// 一趟收起來的：去過 stops 站，都在第 1 天
    private func kept(_ id: String, _ stops: Int, days: Int, _ c: Cat = .eat) -> Basket {
        let items: [BasketItem] = (0..<stops).map { (i: Int) -> BasketItem in
            BasketItem(n: "站\(i)", s: .S, c: c, day: 1)
        }
        return Basket(id: id, title: id, items: items, start: "2025-05-01", days: days)
    }

    private func one(_ d: AppState, _ id: String) throws -> Milestone {
        return try XCTUnwrap(milestones(d).first { (m: Milestone) -> Bool in m.id == id })
    }

    func test成就_22個_空存檔都沒拿到_不做催人的() {
        var d: AppState = AppState()
        d.settings = defaultSettings()
        let list: [Milestone] = milestones(d)
        XCTAssertEqual(list.count, 22)
        XCTAssertEqual(Set(list.map { $0.id }).count, list.count, "代號不重複")
        XCTAssertEqual(StickerGroup.allCases.map { (g: StickerGroup) -> Int in list.filter { $0.group == g }.count }, [7, 6, 5, 2, 2])
        XCTAssertTrue(list.allSatisfy { !$0.done && $0.goal > 0 })
        XCTAssertFalse(list.contains { $0.title.contains("連續") || $0.title.contains("/") })
        XCTAssertEqual(milestoneLine(list), "行李箱上還沒有貼紙")
        XCTAssertEqual(milestoneValue(list, nil), "還沒有")
    }

    func test成就_現在這趟和收起來的加在一起_不重複算() throws {
        var d: AppState = state()
        XCTAssertTrue(try one(d, "plan-1").done)
        let found: Found = try XCTUnwrap(allItems(d.trip!).first)
        d.trip!.slots[found.si].items[found.ii].status = .pulled
        d.trip!.slots[found.si].items[found.ii].photos = ["a.jpg"]
        XCTAssertEqual(try one(d, "pull-30").have, 1)
        // 收起來之後數字一樣：去過的站在 items，留著的那份行程不再算一次
        archiveTrip(&d)
        XCTAssertNil(d.trip)
        XCTAssertEqual(try one(d, "pull-30").have, 1)
        XCTAssertEqual(try one(d, "photo-1").have, 1)
        d.baskets.append(kept("b1", 5, days: 7))
        XCTAssertEqual(try one(d, "pull-30").have, 6)
        XCTAssertTrue(try one(d, "day-5").done, "同一趟同一天 5 站")
        XCTAssertTrue(try one(d, "long-7").done)
        XCTAssertTrue(try one(d, "again-2").done, "兩趟都在首爾")
        XCTAssertGreaterThanOrEqual(try one(d, "eat-10").have, 5)
        // 一站都沒去過的那一趟，不算玩滿、也不算又去一次
        d.baskets = [kept("b1", 0, days: 9), kept("b2", 1, days: 3)]
        XCTAssertEqual(try one(d, "long-7").have, 3)
        XCTAssertEqual(try one(d, "again-2").have, 1)
    }

    func test成就_還沒拿到的寫走到哪_秘密的先不說() throws {
        var d: AppState = state()
        XCTAssertEqual(stickerNote(try one(d, "pull-30")), "0 / 30")
        XCTAssertEqual(stickerNote(try one(d, "pull-1")), "去過 1 站", "只要一個的寫怎樣拿到")
        XCTAssertEqual(stickerNote(try one(d, "plan-1")), "排出 1 趟行程", "拿到的寫怎樣拿到")
        let secret: Milestone = try one(d, "later-5")
        XCTAssertEqual(stickerTitle(secret), "？？？")
        XCTAssertEqual(stickerNote(secret), "先不說")
        XCTAssertFalse(stickerSpoken(secret, nil).contains("下次再來"), "念的也不能講出來")
        d.seeds = (0..<5).map { (i: Int) -> Seed in Seed(id: "s\(i)", n: "站\(i)", a: "", why: "") }
        XCTAssertEqual(stickerTitle(try one(d, "later-5")), "留一點下次")
    }

    func test貼紙_新達成的寫日期_更新上來的安靜補記() throws {
        var d: AppState = state()
        var lost: [String: StickerMark] = [:]
        XCTAssertEqual(syncStickers(&d, today: "2026-12-28", quiet: false, lost: &lost), [], "第一次記，不跳出來講")
        XCTAssertEqual(d.stickers?["plan-1"], StickerMark(on: nil, n: 1, seen: true), "不知道哪天拿到的不寫日期")
        XCTAssertEqual(milestoneValue(milestones(d), d.stickers), "1 張")
        d.baskets = [kept("b1", 1, days: 3)]
        XCTAssertEqual(syncStickers(&d, today: "2026-12-29", quiet: false, lost: &lost), ["pull-1"])
        XCTAssertEqual(d.stickers?["pull-1"], StickerMark(on: "2026-12-29", n: 2, seen: false))
        XCTAssertEqual(stickerDay(d.stickers?["pull-1"]), "2026/12/29 拿到")
        XCTAssertEqual(milestoneValue(milestones(d), d.stickers), "2 張・有新的")
        XCTAssertEqual(stickersOnCase(milestones(d), d.stickers).map { $0.id }, ["plan-1", "pull-1"], "先拿到的先貼")
        XCTAssertEqual(syncStickers(&d, today: "2026-12-30", quiet: false, lost: &lost), [], "講過的不再講")
        // 存了再讀還在；舊檔沒有這一欄也讀得進來
        let back: AppState = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.stickers, d.stickers)
        XCTAssertNil(try JSONDecoder().decode(AppState.self, from: Data("{}".utf8)).stickers)
    }

    func test貼紙_沒達成就拿掉_按復原放回原本那一筆() {
        var d: AppState = state()
        var lost: [String: StickerMark] = [:]
        d.stickers = [:]
        d.baskets = [kept("b1", 1, days: 3)]
        syncStickers(&d, today: "2026-12-01", quiet: false, lost: &lost)
        let was: StickerMark? = d.stickers?["pull-1"]
        d.baskets = []
        syncStickers(&d, today: "2026-12-05", quiet: false, lost: &lost)
        XCTAssertNil(d.stickers?["pull-1"], "刪掉那一趟，日期和新都拿掉")
        d.baskets = [kept("b1", 1, days: 3)]
        XCTAssertEqual(syncStickers(&d, today: "2026-12-05", quiet: true, lost: &lost), [], "復原不算新拿到")
        XCTAssertEqual(d.stickers?["pull-1"], was, "日期還是原本那天")
        XCTAssertNotNil(was)
    }
}
