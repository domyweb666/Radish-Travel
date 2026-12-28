// 客群模擬的卡點（2026-12-29）：送給 AI 的字帶著這趟的條件、沒空的時段不排、輕鬆一天一個主要景點、吃素的講法。
import XCTest

@testable import RadishCore

final class PersonaP1Tests: XCTestCase {
    private func osaka(_ days: Int = 5, leave: Part = .pm) throws -> Trip {
        var d: TripDraft = TripDraft(start: "2027-04-13", days: days, arrive: .am, leave: leave, people: 2)
        d.setCity(try XCTUnwrap(newCity("京都", cc: "JP", country: "日本", lat: 35.0116, lng: 135.7681)))
        var t: Trip = blankTrip(d)
        t.id = "k1"
        return t
    }

    private func stop(_ n: String, _ s: StopSize = .S) -> WholeStop {
        return WholeStop(id: nil, n: n, local: "", c: .sight, s: s, lat: 35.01, lng: 135.76, go: "", tip: "", why: "")
    }

    private func plan(_ day: Int, _ parts: [Part: [WholeStop]]) -> WholePlanOut {
        var one: WholeDay = WholeDay(day: day)
        for (p, stops) in parts { one.parts[p] = WholePart(off: false, stops: stops) }
        return WholePlanOut(reply: "", warn: [], days: [one], left: [])
    }

    private func habit(_ input: [String: Any]) throws -> String {
        return try XCTUnwrap(input["habit"] as? String)
    }

    /* ---------- 這趟的條件每一條路都帶 ---------- */

    func test聊天也帶跟誰去_幾歲_想要的那句_開車_沒空() throws {
        var t: Trip = try osaka()
        t.who = [.kids]
        t.kidAge = "3 歲"
        t.wish = "小孩對花生過敏"
        t.drive = true
        t.busy = [TripBusy(day: 2, part: .am)]
        let st: Settings = defaultSettings()
        let sent: String = try habit(serverChatInput("換一家餐廳", t, st, []))
        for text in [sent, aiPrompt("換一家餐廳", t, st, [])] {
            for word in ["帶小孩（小孩 3 歲）", "全程自己開車", "小孩對花生過敏", "過敏：", "第 2 天上午他有事、沒空"] {
                XCTAssertTrue(text.contains(word), word)
            }
        }
        // 都沒填就跟以前一樣
        let plain: String = try habit(serverChatInput("換一家餐廳", try osaka(), st, []))
        XCTAssertEqual(plain, settingsSummary(st, pack: false))
        XCTAssertFalse(wishSaysAllergy("我們都沒有過敏"))
        // 習慣太長先切平常的，這趟的留著
        let long: String = serverHabit(String(repeating: "想", count: 5000), "這趟：帶小孩")
        XCTAssertEqual(long.utf16.count, SERVER_HABIT_MAX)
        XCTAssertTrue(long.hasSuffix("；這趟：帶小孩"))
    }

    func test中途換住的地方_只送大概的位置_名字地址不送() throws {
        var t: Trip = try osaka()
        t.staySpot = StaySpot(name: "甲旅宿", kr: "京都市下京区 1-2-3", lat: 35.00123, lng: 135.75987)
        t.stays = [
            TripStay(
                from: 4, name: "蘿蔔星辰",
                spot: StaySpot(name: "Radish Star", kr: "大阪市中央区 4-5-6", lat: 34.66789, lng: 135.50123))
        ]
        t.wish = "第四天想在蘿蔔星辰附近吃"
        let st: Settings = defaultSettings()
        let chat: Data = try JSONSerialization.data(withJSONObject: serverChatInput("回蘿蔔星辰", t, st, []))
        let whole: [String: Any] = serverPlanInput(t, st)
        let made: Data = try JSONSerialization.data(withJSONObject: whole)
        let texts: [String] = [
            String(decoding: chat, as: UTF8.self), String(decoding: made, as: UTF8.self),
            wholePlanPrompt(t, st), aiPrompt("回蘿蔔星辰", t, st, []),
        ]
        for text in texts {
            XCTAssertTrue(text.contains("第 4 天晚上起住緯度 34.67、經度 135.50 附近"), text)
            for word in ["蘿蔔星辰", "Radish Star", "大阪市", "34.667", "甲旅宿"] {
                XCTAssertFalse(text.contains(word), word)
            }
        }
        let base: String = try XCTUnwrap(whole["base"] as? String)
        XCTAssertTrue(base.contains("第 4 天晚上起換地方住"), base)
        XCTAssertLessThanOrEqual(base.utf16.count, WHOLE_BASE_MAX)
        // 換過去那家排成一站，也當住處藏起來
        let hotel: Stop = Stop(id: "m1", n: "蘿蔔星辰", kr: "", s: .S, c: .shop, mine: true)
        XCTAssertTrue(stopIsStay(t, hotel))
    }

    /* ---------- 排整趟 ---------- */

    func test沒空的時段_送off_排了也不收_原本的站留著() throws {
        var t: Trip = try osaka()
        t.busy = [TripBusy(day: 2, part: .am)]
        let si: Int = try XCTUnwrap(slotAt(t, 2, .am))
        t.slots[si].items = [Stop(id: "m1", n: "客戶公司", kr: "", s: .S, c: .sight, mine: true)]
        let slots: [[String: Any]] = try XCTUnwrap(serverPlanInput(t, defaultSettings())["slots"] as? [[String: Any]])
        let am: [String: Any] = try XCTUnwrap(
            slots.first { (s: [String: Any]) -> Bool in (s["day"] as? Int) == 2 && (s["part"] as? String) == "am" })
        XCTAssertEqual(am["off"] as? Bool, true)
        XCTAssertTrue(wholePlanPrompt(t, defaultSettings()).contains("am 使用者沒空（標 off）"))
        let out: WholePlanOut = plan(2, [.am: [stop("金閣寺", .L)], .pm: [stop("錦市場")]])
        guard case .ok(let next, let notes) = buildWholeTrip(out, t, defaultSettings()) else { return XCTFail("沒排成") }
        let back: Int = try XCTUnwrap(slotAt(next, 2, .am), "沒空不是在路上")
        XCTAssertEqual(next.slots[back].items.map { (it: Stop) -> String in it.n }, ["客戶公司"])
        XCTAssertEqual(notes.cut, ["「金閣寺」：第 2 天上午你沒空，沒有排。"])
        // 重排一天也不放進去
        XCTAssertNil(dayAskOf(t, 2, [:], nil, defaultSettings()).room[.am])
    }

    func test輕鬆一天只收一個主要景點_送出去也講() throws {
        var st: Settings = defaultSettings()
        st.pace = .slow
        let t: Trip = try osaka()
        XCTAssertTrue(try habit(serverPlanInput(t, st)).contains("一天最多 1 個主要景點"))
        XCTAssertFalse(try habit(serverPlanInput(t, defaultSettings())).contains("個主要景點"))
        XCTAssertTrue(wholePlanPrompt(t, st).contains("一天最多 1 個主要景點"))
        let out: WholePlanOut = plan(2, [.am: [stop("金閣寺", .L)], .pm: [stop("清水寺", .L)]])
        guard case .ok(let next, let notes) = buildWholeTrip(out, t, st) else { return XCTFail("沒排成") }
        XCTAssertEqual(bigCount(next, 2), 1)
        XCTAssertEqual(allItems(next).count, 2, "站還在，改成小站")
        XCTAssertEqual(notes.fixed.count, 1)
    }

    func test走的那天整天有空_可以排主要景點() throws {
        let late: Trip = try osaka(3, leave: .eve)
        XCTAssertTrue(wholeEdgeFull(late, 3))
        XCTAssertFalse(wholeEdgeFull(late, 1), "中午前到，上午在路上")
        XCTAssertFalse(wholeEdgeFull(try osaka(3), 3), "下午就要走")
        var early: Trip = late
        early.early = true
        XCTAssertTrue(wholeEdgeFull(early, 1))
        early.busy = [TripBusy(day: 3, part: .pm)]
        XCTAssertFalse(wholeEdgeFull(early, 3))
        XCTAssertTrue(try habit(serverPlanInput(late, defaultSettings())).contains("最後一天晚上才走"))
    }

    /* ---------- 吃素 ---------- */

    func test吃素不寫成絕對不吃吃素() {
        var st: Settings = defaultSettings()
        st.avoid = ["吃素"]
        XCTAssertTrue(settingsSummary(st).contains("吃素，蛋奶可不可以沒說"))
        XCTAssertFalse(settingsSummary(st).contains("絕對不吃"))
        XCTAssertEqual(avoidLine(["辣", "吃素"]), "絕對不吃辣；吃素，蛋奶可不可以沒說")
        let meal: Stop = Stop(id: "ai1", n: "某家店", kr: "", s: .S, c: .eat, ai: true)
        let slot: Slot = Slot(day: 1, part: .pm, items: [meal])
        let fresh: [Found] = [Found(it: meal, s: slot, si: 0, ii: 0)]
        XCTAssertEqual(dayAskEatNote(st, fresh), "你吃素。新換上的吃的沒有核對過菜單，點之前先問店家。")
    }
}
