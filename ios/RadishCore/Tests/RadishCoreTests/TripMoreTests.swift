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

    func test成就_只有里程碑_從存檔算() {
        var d: AppState = state()
        var list: [Milestone] = milestones(d)
        XCTAssertTrue(list.first { $0.id == "plan-1" }!.done)
        XCTAssertFalse(list.first { $0.id == "pull-1" }!.done)
        XCTAssertEqual(milestoneLine(list), "達成了 1 個", "只寫達成幾個，不寫分母")
        XCTAssertEqual(milestoneValue(list), "1 個")
        let found: Found = allItems(d.trip!).first!
        d.trip!.slots[found.si].items[found.ii].status = .pulled
        list = milestones(d)
        XCTAssertTrue(list.first { $0.id == "pull-1" }!.done, "拔起來一站")
        XCTAssertEqual(milestoneLine(list), "達成了 2 個")
        XCTAssertEqual(Set(list.map { $0.id }).count, list.count, "代號不重複")
        for m in list {
            XCTAssertFalse(m.title.contains("連續"), "不做連續天數")
            XCTAssertFalse(m.title.contains("/"), "名字裡不寫分母")
            XCTAssertGreaterThan(m.goal, 0)
        }
    }

    func test成就_城市和國家那兩條都在_問AI那條拿掉() {
        var d: AppState = state()
        d.aiLog = ["a": 15, "b": 5]
        let ids: [String] = milestones(d).map { $0.id }
        XCTAssertFalse(ids.contains("ask-20"), "不催人多問 AI")
        XCTAssertTrue(ids.contains("city-3"), "哪個城市都能開一趟，去過 3 個城市做得到")
        XCTAssertTrue(ids.contains("country-3"), "哪個國家都能去，去過 3 個國家做得到")
        let sorted: [Milestone] = milestonesInOrder(milestones(d))
        XCTAssertEqual(Set(sorted.map { $0.id }), Set(ids), "排順序不能掉")
        XCTAssertEqual(sorted.first?.id, "plan-1", "達成的排前面")
        XCTAssertEqual(sorted.first.map { milestoneProgress($0) }, "達成了")
        XCTAssertEqual(sorted.last.map { milestoneProgress($0) }, "0 / 3")
        var empty: AppState = AppState()
        empty.settings = defaultSettings()
        XCTAssertEqual(milestoneLine(milestones(empty)), "還沒有達成的")
        XCTAssertEqual(milestoneValue(milestones(empty)), "還沒有")
    }
}
