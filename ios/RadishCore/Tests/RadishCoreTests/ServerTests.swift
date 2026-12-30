// 走蘿蔔旅行後端那條路的純邏輯（Server.swift）：送的欄位、回的怎麼讀、錯誤代碼、句數和通行證的狀態、買了綁哪一趟。
// SwiftUI 版才有，mobile/tests 沒有對應的。
import XCTest

@testable import RadishCore

final class ServerTests: XCTestCase {
    private var oldKey: String = ""
    private var oldEnd: String = ""
    private var oldBridge: String = ""
    private var oldOK: Bool = true
    private var oldOne: Bool = false

    override func setUp() {
        super.setUp()
        oldKey = CLAUDE_KEY
        oldEnd = AI_ENDPOINT
        oldBridge = BRIDGE_URL
        oldOK = AI_SERVER_OK
        oldOne = SERVER_ONE_PROMPT
        SERVER_ONE_PROMPT = false
        CLAUDE_KEY = ""
        AI_ENDPOINT = ""
        BRIDGE_URL = ""
        AI_SERVER_OK = true
        AI_SERVER_SEND = nil
    }

    override func tearDown() {
        CLAUDE_KEY = oldKey
        AI_ENDPOINT = oldEnd
        BRIDGE_URL = oldBridge
        AI_SERVER_OK = oldOK
        SERVER_ONE_PROMPT = oldOne
        AI_SERVER_SEND = nil
        super.tearDown()
    }

    /// 首爾五天，代號補好了
    private func state() -> AppState {
        var d: AppState = AppState()
        let draft: TripDraft = TripDraft(city: "seoul", start: "2026-12-04", days: 5, arrive: .pm, leave: .pm, people: 2)
        d.trip = generate(draft, defaultSettings())
        syncAIUsed(&d)
        return d
    }

    private func json(_ text: String) -> Data {
        return Data(text.utf8)
    }

    private func dict(_ data: Data) throws -> [String: Any] {
        let parsed: Any = try JSONSerialization.jsonObject(with: data, options: [])
        return try XCTUnwrap(parsed as? [String: Any])
    }

    /* ---------- 走哪條路 ---------- */

    func test一般使用者走後端_自己填金鑰的照舊_手機不支援就當沒接() {
        AI_ENDPOINT = "https://radish-ai.domyweb.org"
        XCTAssertEqual(aiRoute()?.kind, AIKind.server)
        XCTAssertTrue(aiMetered())
        CLAUDE_KEY = "sk-ant-test"
        XCTAssertEqual(aiRoute()?.kind, AIKind.key, "自己填金鑰的不經過後端")
        XCTAssertFalse(aiMetered())
        CLAUDE_KEY = ""
        AI_SERVER_OK = false
        XCTAssertNil(aiRoute(), "沒有 App Attest 的手機後端認不得，當成沒接 AI")
    }

    func test後端每條路的網址_只看主機() {
        XCTAssertEqual(
            serverURL("/v1/ask", "https://radish-ai.domyweb.org")?.absoluteString, "https://radish-ai.domyweb.org/v1/ask")
        XCTAssertEqual(
            serverURL("/v1/pass/bind", "https://ai.example.invalid/ask")?.absoluteString,
            "https://ai.example.invalid/v1/pass/bind")
    }

    /* ---------- 送什麼 ---------- */

    func test問一句的欄位_照後端的契約() throws {
        let d: AppState = state()
        let trip: Trip = try XCTUnwrap(d.trip)
        let chat: [ChatMsg] = [
            ChatMsg(r: .me, t: "第 2 天太滿"), ChatMsg(r: .sys, t: "小字不送"), ChatMsg(r: .ai, t: "好，拿掉一站。"),
        ]
        let clock: ChatClock = ChatClock(phase: .plan(daysToGo: 7), hour: 9, minute: 30)
        let input: [String: Any] = serverChatInput("多排一間咖啡廳", trip, d.settings, chat, clock, .day(2))
        XCTAssertEqual(input["message"] as? String, "多排一間咖啡廳")
        let history: [[String: Any]] = try XCTUnwrap(input["history"] as? [[String: Any]])
        XCTAssertEqual(history.count, 2, "小字不算對話")
        XCTAssertEqual(history[0]["r"] as? String, "me")
        XCTAssertEqual(history[1]["r"] as? String, "ai")
        let now: [String: Any] = try XCTUnwrap(input["now"] as? [String: Any])
        XCTAssertEqual(now["phase"] as? String, "plan")
        XCTAssertEqual(now["days_to_go"] as? Int, 7)
        let looking: [String: Any] = try XCTUnwrap(input["looking"] as? [String: Any])
        XCTAssertEqual(looking["day"] as? Int, 2)
        let t: [String: Any] = try XCTUnwrap(input["trip"] as? [String: Any])
        XCTAssertEqual(t["start"] as? String, "2026-12-04")
        XCTAssertEqual(t["days"] as? Int, 5)
        XCTAssertEqual(t["people"] as? Int, 2)
        XCTAssertNil(t["city"], "首爾不用另外講城市")
        let slots: [[String: Any]] = try XCTUnwrap(t["slots"] as? [[String: Any]])
        XCTAssertEqual(slots.count, trip.slots.count)
        var keys: Set<String> = []
        for s in slots {
            let day: Int = try XCTUnwrap(s["day"] as? Int)
            let part: String = try XCTUnwrap(s["part"] as? String)
            XCTAssertTrue(day >= 1 && day <= 5)
            XCTAssertNotNil(Part(rawValue: part))
            XCTAssertTrue(keys.insert("\(day)\(part)").inserted, "同一個時段只送一次")
            for it in try XCTUnwrap(s["items"] as? [[String: Any]]) {
                XCTAssertTrue(serverIdOK(try XCTUnwrap(it["id"] as? String)))
                XCTAssertNotNil(StopSize(rawValue: try XCTUnwrap(it["s"] as? String)))
                XCTAssertNotNil(Cat(rawValue: try XCTUnwrap(it["c"] as? String)))
                XCTAssertNil(it["lat"], "問 AI 旅程不送座標")
            }
        }
        let cands: [[String: Any]] = try XCTUnwrap(input["candidates"] as? [[String: Any]])
        XCTAssertFalse(cands.isEmpty)
        XCTAssertTrue(cands.count <= SERVER_CAND_MAX)
        let used: Set<String> = usedIds(trip)
        for c in cands {
            let id: String = try XCTUnwrap(c["id"] as? String)
            XCTAssertFalse(used.contains(id), "排進去的不當候選")
            let star: Int = try XCTUnwrap(c["star"] as? Int)
            XCTAssertTrue(star >= 1 && star <= 3)
            XCTAssertFalse((try XCTUnwrap(c["area"] as? String)).isEmpty)
            if let closed = c["closed"] as? String { XCTAssertFalse(closed.hasPrefix(","), "休館那段不帶最前面的逗號") }
        }
        // 整包轉得成 JSON
        XCTAssertNoThrow(try JSONSerialization.data(withJSONObject: input, options: []))
    }

    func test在看的地方_不在這趟裡就不送() throws {
        let d: AppState = state()
        let trip: Trip = try XCTUnwrap(d.trip)
        XCTAssertNil(serverChatInput("嗨", trip, d.settings, [], nil, .day(9))["looking"], "超過天數")
        XCTAssertNil(serverChatInput("嗨", trip, d.settings, [], nil, .stop("nope"))["looking"], "沒有這一站")
        let first: Stop = try XCTUnwrap(allItems(trip).first?.it)
        let at: [String: Any] = try XCTUnwrap(
            serverChatInput("嗨", trip, d.settings, [], nil, .stop(first.id))["looking"] as? [String: Any])
        XCTAssertEqual(at["stop"] as? String, first.id)
        let whole: [String: Any] = try XCTUnwrap(
            serverChatInput("嗨", trip, d.settings, [], nil, .whole)["looking"] as? [String: Any])
        XCTAssertEqual(whole["whole"] as? Bool, true)
        XCTAssertNil(serverChatInput("嗨", trip, d.settings, [], nil, nil)["now"], "沒給現在就不講")
    }

    func test住哪一家不送_那一站只標是住處() throws {
        var d: AppState = state()
        var trip: Trip = try XCTUnwrap(d.trip)
        trip.stayName = "蘿蔔星辰飯店"
        let si: Int = try XCTUnwrap(trip.slots.firstIndex { (s: Slot) -> Bool in s.off != true })
        let hotel: Stop = Stop(id: "m1hotel", n: "蘿蔔星辰飯店", kr: "", s: .S, c: .shop, mine: true)
        trip.slots[si].items.append(hotel)
        d.trip = trip
        let chat: [ChatMsg] = [ChatMsg(r: .me, t: "從蘿蔔星辰飯店出發")]
        let input: [String: Any] = serverChatInput("蘿蔔星辰飯店附近吃什麼", trip, d.settings, chat)
        let text: String = String(
            decoding: try JSONSerialization.data(withJSONObject: input, options: []), as: UTF8.self)
        XCTAssertFalse(text.contains("蘿蔔星辰"), "住宿的名字不能出去")
        let t: [String: Any] = try XCTUnwrap(input["trip"] as? [String: Any])
        var found: [String: Any]? = nil
        for s in try XCTUnwrap(t["slots"] as? [[String: Any]]) {
            for it in try XCTUnwrap(s["items"] as? [[String: Any]]) where (it["id"] as? String) == "m1hotel" {
                found = it
            }
        }
        let it: [String: Any] = try XCTUnwrap(found)
        XCTAssertEqual(it["n"] as? String, STAY_WORD)
        XCTAssertEqual(it["stay"] as? Bool, true)
        XCTAssertEqual(it["mine"] as? Bool, true)
    }

    func test太長的字先切短_不切在字的中間() {
        XCTAssertEqual(serverCut("abc", 5), "abc")
        XCTAssertEqual(serverCut("abcdef", 3), "abc")
        // 表情符號佔兩個單位，切到一半就整個不要
        XCTAssertEqual(serverCut("ab😀", 3), "ab")
        XCTAssertEqual(serverCut(String(repeating: "站", count: 300), SERVER_NAME_MAX).utf16.count, SERVER_NAME_MAX)
    }

    func test看路線的欄位_只有這一天_每一段是站數加一() throws {
        let d: AppState = state()
        let trip: Trip = try XCTUnwrap(d.trip)
        let input: [String: Any] = serverRouteInput(trip, d.settings, 2, nil)
        XCTAssertEqual(input["day"] as? Int, 2)
        XCTAssertNil(input["city"], "首爾不用另外講城市")
        XCTAssertFalse((try XCTUnwrap(input["base"] as? String)).isEmpty)
        let slots: [[String: Any]] = try XCTUnwrap(input["slots"] as? [[String: Any]])
        XCTAssertTrue(slots.count <= 3)
        var stops: Int = 0
        for s in slots {
            XCTAssertEqual(s["day"] as? Int, 2)
            if (s["off"] as? Bool) == true { continue }
            stops += (try XCTUnwrap(s["items"] as? [[String: Any]])).count
        }
        let legs: [Any] = try XCTUnwrap(input["legs"] as? [Any])
        XCTAssertEqual(legs.count, stops == 0 ? 0 : stops + 1)
        XCTAssertNoThrow(try JSONSerialization.data(withJSONObject: input, options: []))
    }

    /* ---------- SERVER_ONE_PROMPT ---------- */

    private func bytes(_ o: [String: Any]) throws -> String {
        return String(decoding: try JSONSerialization.data(withJSONObject: o, options: [.sortedKeys]), as: UTF8.self)
    }

    private func oneDay(_ city: CityInfo?) throws -> Trip {
        var draft: TripDraft = TripDraft(city: "seoul", start: "2026-12-16", days: 1, arrive: .am, leave: .pm, people: 2)
        if let c = city { draft.setCity(c) }
        var t: Trip = blankTrip(draft)
        t.id = "k1"
        t.tweaks = [.elder]
        let shop: Stop = Stop(id: "ai1", n: "某家店", kr: "", s: .S, c: .eat, ai: true, lock: true)
        t.slots = [
            Slot(day: 1, part: .am, items: [shop]), Slot(day: 1, part: .pm), Slot(day: 1, part: .eve, off: true),
        ]
        return t
    }

    /// 後端還沒部署 v: 2。開關沒開時送的跟 1c05bf5 一字不差：整包照那一版寫死在這裡
    func test開關沒開_送的跟以前一字不差() throws {
        let clock: ChatClock = ChatClock(phase: .trip(day: 1), hour: 9, minute: 5)
        let fukuoka: CityInfo = try XCTUnwrap(newCity("福岡", cc: "JP", country: "日本", lat: 33.5, lng: 130.25))
        for city in [nil, fukuoka] as [CityInfo?] {
            let t: Trip = try oneDay(city)
            let st: Settings = defaultSettings()
            let item: [String: Any] = ["id": "ai1", "n": "某家店", "s": "S", "c": "eat", "locked": true]
            let slots: [[String: Any]] = PARTS.map { (p: Part) -> [String: Any] in
                var o: [String: Any] = ["day": 1, "part": p.rawValue, "items": p == .am ? [item] : [[String: Any]]()]
                if p == .eve { o["off"] = true }
                return o
            }
            let cityObj: [String: Any] = ["name": "福岡", "country": "日本", "lat": 33.5, "lng": 130.25]
            var trip: [String: Any] = ["start": "2026-12-16", "days": 1, "people": 2, "tweaks": ["elder"], "slots": slots]
            if city != nil { trip["city"] = cityObj }
            let got: [String: Any] = serverChatInput("嗨", t, st, [ChatMsg(r: .ai, t: "好")], clock, .day(1))
            let now: [String: Any] = ["phase": "trip", "day": 1, "hour": 9, "minute": 5]
            var chat: [String: Any] = [
                "message": "嗨", "history": [["r": "ai", "t": "好"]], "trip": trip, "now": now, "looking": ["day": 1],
                "habit": settingsSummary(tripSettings(st, t.tweaks), pack: city == nil),
            ]
            // 首爾的候選照資料包，另外看
            let cands: [[String: Any]] = try XCTUnwrap(got["candidates"] as? [[String: Any]])
            XCTAssertEqual(cands.isEmpty, city != nil)
            chat["candidates"] = cands
            if city == nil, let card = cardPauseText(t.start) { chat["entry_card"] = card }
            XCTAssertEqual(try bytes(got), try bytes(chat))

            var route: [String: Any] = [
                "day": 1, "start": "2026-12-16", "base": city == nil ? "明洞" : "住的地方", "slots": slots, "now": now,
                "legs": [NSNull(), NSNull()],
            ]
            if city != nil { route["city"] = cityObj }
            XCTAssertEqual(try bytes(serverRouteInput(t, st, 1, clock)), try bytes(route))
        }
    }

    /// 打開之後只多 v 和城市，其他一個欄位都不變；首爾帶著候選
    func test開關開了_只多v和城市() throws {
        let fukuoka: CityInfo = try XCTUnwrap(newCity("福岡", cc: "JP", country: "日本", lat: 33.5, lng: 130.25))
        for city in [nil, fukuoka] as [CityInfo?] {
            let t: Trip = try oneDay(city)
            let st: Settings = defaultSettings()
            let oldChat: [String: Any] = serverChatInput("嗨", t, st, [])
            let oldRoute: [String: Any] = serverRouteInput(t, st, 1)
            SERVER_ONE_PROMPT = true
            defer { SERVER_ONE_PROMPT = false }
            var chat: [String: Any] = serverChatInput("嗨", t, st, [])
            var route: [String: Any] = serverRouteInput(t, st, 1)
            XCTAssertEqual(chat["v"] as? Int, 2)
            XCTAssertEqual(route["v"] as? Int, 2)
            var trip: [String: Any] = try XCTUnwrap(chat["trip"] as? [String: Any])
            let name: String = city == nil ? "首爾" : "福岡"
            XCTAssertEqual((trip["city"] as? [String: Any])?["name"] as? String, name, "後端靠這個名字決定講不講告知卡")
            XCTAssertEqual((route["city"] as? [String: Any])?["name"] as? String, name)
            XCTAssertEqual((chat["candidates"] as? [Any])?.isEmpty, city != nil)
            // 2026-12-30：聊天另外講這版 app 會做 book。這趟沒有須知、沒有要先訂的站，其他欄位不多
            XCTAssertEqual(chat["can"] as? [String], ["book"])
            XCTAssertNil(route["can"])
            XCTAssertNil(chat["plan_notes"])
            chat["can"] = nil
            chat["v"] = nil
            route["v"] = nil
            if city == nil {
                trip["city"] = nil
                route["city"] = nil
            }
            chat["trip"] = trip
            XCTAssertEqual(try bytes(chat), try bytes(oldChat))
            XCTAssertEqual(try bytes(route), try bytes(oldRoute))
        }
    }

    /// 聊天送的每一站：AI 寫的須知、是不是要先訂；排整趟那一版的「AI 說」和提醒接在後面（客群第三輪 4-高松直島 卡點 1）
    func test開關開了_帶每一站的須知和要先訂_還有整趟的提醒() throws {
        let takamatsu: CityInfo = try XCTUnwrap(newCity("高松", cc: "JP", country: "日本", lat: 34.34, lng: 134.05))
        var t: Trip = try oneDay(takamatsu)
        var museum: Stop = Stop(id: "ai2", n: "地中美術館", kr: "地中美術館", s: .L, c: .art, ai: true)
        museum.tip = "  通常週一休（估），要先訂時段票  "
        museum.mustBook = true
        var pier: Stop = Stop(id: "ai3", n: "宮浦港", kr: "", s: .S, c: .sight, ai: true)
        pier.tip = String(repeating: "船", count: 200)
        var mine: Stop = Stop(id: "m1", n: "朋友的店", kr: "", s: .S, c: .eat)
        mine.mine = true
        mine.tip = "自己加的站上的字不是 AI 寫的"
        mine.aiTip = "AI 排的時候寫的"
        t.slots[1].items = [museum, pier, mine]
        t.planNotes = WholeNotes(
            reply: "直島排星期二，兩天不能對調。", warn: ["先訂票", "  ", String(repeating: "提", count: 200)])
        let st: Settings = defaultSettings()

        // 開關沒開：一個新欄位都不送
        let old: [String: Any] = serverChatInput("嗨", t, st, [])
        XCTAssertNil(old["can"])
        XCTAssertNil(old["plan_notes"])
        let oldText: String = try bytes(old)
        XCTAssertFalse(oldText.contains("\"note\""))
        XCTAssertFalse(oldText.contains("\"book\""))

        SERVER_ONE_PROMPT = true
        defer { SERVER_ONE_PROMPT = false }
        let got: [String: Any] = serverChatInput("嗨", t, st, [])
        let trip: [String: Any] = try XCTUnwrap(got["trip"] as? [String: Any])
        let slots: [[String: Any]] = try XCTUnwrap(trip["slots"] as? [[String: Any]])
        var items: [String: [String: Any]] = [:]
        for s in slots {
            for it in try XCTUnwrap(s["items"] as? [[String: Any]]) { items[try XCTUnwrap(it["id"] as? String)] = it }
        }
        XCTAssertNil(items["ai1"]?["note"], "沒有須知的不送")
        XCTAssertNil(items["ai1"]?["book"])
        XCTAssertEqual(items["ai2"]?["note"] as? String, "通常週一休（估），要先訂時段票")
        XCTAssertEqual(items["ai2"]?["book"] as? Bool, true, "AI 標要先訂的也算")
        XCTAssertEqual((items["ai3"]?["note"] as? String)?.utf16.count, SERVER_NOTE_MAX, "太長的切短")
        XCTAssertEqual(items["m1"]?["note"] as? String, "AI 排的時候寫的", "不是 AI 加的站只送 AI 寫的那句")
        let notes: [String: Any] = try XCTUnwrap(got["plan_notes"] as? [String: Any])
        XCTAssertEqual(notes["say"] as? String, "直島排星期二，兩天不能對調。")
        let warn: [String] = try XCTUnwrap(notes["warn"] as? [String])
        XCTAssertEqual(warn.count, 2, "空的那一條不送")
        XCTAssertEqual(warn[0], "先訂票")
        XCTAssertEqual(warn[1].utf16.count, SERVER_WARN_MAX)
        XCTAssertNoThrow(try JSONSerialization.data(withJSONObject: got, options: []))

        // 站很多：每一站平分，加起來不超過後端用得到的量
        var many: Trip = t
        many.planNotes = nil
        many.slots[1].items = (0..<60).map { (i: Int) -> Stop in
            var it: Stop = Stop(id: "ai\(i + 10)", n: "站\(i)", kr: "", s: .S, c: .sight, ai: true)
            it.tip = String(repeating: "休", count: 150)
            return it
        }
        let caps: [String: String] = serverStopNotes(many)
        XCTAssertEqual(caps.count, 60)
        XCTAssertEqual(caps["ai10"]?.utf16.count, SERVER_NOTES_ROOM / 60)
        XCTAssertNil(serverChatInput("嗨", many, st, [])["plan_notes"], "手機重排過、沒有那一版的註記就不送")
    }

    func test後端答不了的趟_不組那一包() throws {
        let d: AppState = state()
        let trip: Trip = try XCTUnwrap(d.trip)
        XCTAssertTrue(serverServes(trip))
        XCTAssertNotNil(serverChatAsk("嗨", trip, d.settings, [], requestId: newRequestId()))
        XCTAssertEqual(serverRouteAsk(trip, d.settings, 2, requestId: "r1")?.task, "route")
        XCTAssertNil(serverRouteAsk(trip, d.settings, 9, requestId: "r1"), "沒有這一天")
        var noId: Trip = trip
        noId.id = nil
        XCTAssertNil(serverChatAsk("嗨", noId, d.settings, [], requestId: "r1"), "沒有代號後端記不了句數")
        var long: Trip = trip
        long.days = TRIP_DAYS_MAX + 1
        XCTAssertFalse(serverServes(long))
        XCTAssertTrue(serverIdOK("k1a2b3"))
        XCTAssertFalse(serverIdOK("有中文"))
        XCTAssertFalse(serverIdOK(""))
    }

    func test同一句再送一次_代號和內容都一樣() throws {
        let d: AppState = state()
        let trip: Trip = try XCTUnwrap(d.trip)
        let rid: String = newRequestId()
        XCTAssertEqual(rid, rid.lowercased())
        XCTAssertNotNil(UUID(uuidString: rid))
        let a: ServerAsk = try XCTUnwrap(serverChatAsk("多排一間咖啡廳", trip, d.settings, [], requestId: rid))
        let b: ServerAsk = try XCTUnwrap(serverChatAsk("多排一間咖啡廳", trip, d.settings, [], requestId: rid))
        XCTAssertEqual(a, b, "行程沒動，組出來要一模一樣，後端才認得是同一句")
        XCTAssertEqual(a.tripId, trip.id)
        let fields: [String: Any] = try dict(try serverAskFields(a, ["/9j/AAAA"]))
        XCTAssertEqual(fields["request_id"] as? String, rid)
        XCTAssertEqual(fields["trip_id"] as? String, trip.id)
        XCTAssertEqual(fields["task"] as? String, "chat")
        XCTAssertEqual((fields["images"] as? [String])?.count, 1)
        XCTAssertNotNil(fields["input"] as? [String: Any])
        XCTAssertNil(fields["prompt"], "後端不收提示詞")
        let route: ServerAsk = try XCTUnwrap(serverRouteAsk(trip, d.settings, 2, requestId: rid))
        XCTAssertNil(try dict(try serverAskFields(route, ["/9j/AAAA"]))["images"], "看路線不送圖")
        let many: [String] = Array(repeating: "/9j/AAAA", count: 9)
        XCTAssertEqual((try dict(try serverAskFields(a, many))["images"] as? [String])?.count, SERVER_IMAGES_MAX)
    }

    func test送出去的那一包_補上時間和手機代號() throws {
        let fields: Data = try serverPassFields("k1", jws: "aaa.bbb.ccc")
        let body: [String: Any] = try dict(try serverBody(fields, ts: 1_800_000_000, account: "acct-1"))
        XCTAssertEqual(body["ts"] as? Int, 1_800_000_000)
        XCTAssertEqual(body["account"] as? String, "acct-1")
        XCTAssertEqual(body["trip_id"] as? String, "k1")
        XCTAssertEqual(body["pass_jws"] as? String, "aaa.bbb.ccc")
        XCTAssertNil(try dict(try serverPassFields("k1"))["pass_jws"], "查狀態不帶交易")
        XCTAssertThrowsError(try serverBody(json("不是 JSON"), ts: 1, account: "a"))
    }

    /* ---------- 回的怎麼讀 ---------- */

    func test成功的那一包_讀出回的話和剩幾句() throws {
        let body: Data = json("{\"ok\":true,\"reply\":\"好\",\"ops\":[],\"left\":103,\"trial_left\":3}")
        XCTAssertEqual(serverLeft(body), ServerLeft(left: 103, trialLeft: 3, passes: nil))
        XCTAssertEqual(try brainFromServer(body).reply, "好")
        let bound: Data = json("{\"ok\":true,\"passes\":1,\"left\":120,\"trial_left\":20}")
        XCTAssertEqual(serverLeft(bound), ServerLeft(left: 120, trialLeft: 20, passes: 1))
        XCTAssertNil(serverLeft(json("{\"reply\":\"好\",\"ops\":[]}")), "假的後端不講句數")
        XCTAssertNil(serverLeft(json("壞掉")))
    }

    func test錯誤代碼_歸到app認得的錯() {
        func err(_ status: Int, _ code: String) -> AskError {
            return serverError(status, json("{\"ok\":false,\"error\":\"\(code)\",\"message\":\"…\"}"))
        }
        XCTAssertEqual(err(402, "quota"), AskError.quota)
        XCTAssertEqual(err(409, "already_done"), AskError.stale)
        XCTAssertEqual(err(409, "request_mismatch"), AskError.stale)
        XCTAssertEqual(err(422, "refused"), AskError.refused)
        XCTAssertEqual(err(502, "cut_off"), AskError.cutOff)
        XCTAssertEqual(err(502, "bad_output"), AskError.badReply)
        XCTAssertEqual(err(401, "attest_failed"), AskError.attest)
        XCTAssertEqual(err(401, "not_registered"), AskError.attest)
        XCTAssertEqual(err(400, "clock"), AskError.clock)
        for code in ["busy", "too_many", "ai_down", "budget", "not_ready"] {
            XCTAssertEqual(talkFailCode(err(503, code)), TalkFail.busy, code)
        }
        XCTAssertEqual(err(400, "bad_request"), AskError.http(400))
        XCTAssertEqual(err(413, "too_long"), AskError.http(413))
        XCTAssertEqual(serverError(500, json("")), AskError.http(500), "讀不懂的照狀態碼")
        let clock: (error: String, reason: String, now: Int?) = serverCode(
            json("{\"ok\":false,\"error\":\"clock\",\"now\":1800000000}"))
        XCTAssertEqual(clock.now, 1_800_000_000)
    }

    func test錯誤的白話_用現成的句子() {
        XCTAssertEqual(talkFailCode(AskError.quota), TalkFail.quota)
        XCTAssertEqual(talkFailWhy(TalkFail.quota), "這趟的 AI 句數用完了。")
        XCTAssertTrue(talkFailCanRetry(TalkFail.quota), "買了通行證之後要按得出去")
        XCTAssertEqual(talkFailOf("quota"), TalkFail.quota)
        XCTAssertEqual(talkFailCode(AskError.attest), TalkFail.busy)
        XCTAssertEqual(talkFailCode(AskError.stale), TalkFail.other)
        XCTAssertEqual(talkFailCode(AskError.clock), TalkFail.other)
        XCTAssertEqual(talkFailCode(AskError.notServed), TalkFail.other)
    }

    func test真的後端不收提示詞_沒有那一包就不送() async {
        AI_ENDPOINT = "https://radish-ai.domyweb.org"
        var sent: Int = 0
        AI_SERVER_SEND = { (_: String, _: Data) async throws -> (body: Data, status: Int) in
            sent += 1
            return (body: Data("{\"ok\":false,\"error\":\"quota\",\"left\":0}".utf8), status: 402)
        }
        let dest: AIDest? = aiDestNow()
        do {
            _ = try await askAI("提示詞", try XCTUnwrap(dest))
            XCTFail("不應該送出去")
        } catch let e as AskError {
            XCTAssertEqual(e, AskError.notServed)
        } catch {
            XCTFail("不應該是別的錯：\(error)")
        }
        do {
            _ = try await askAIText("提示詞", try XCTUnwrap(dest))
            XCTFail("不應該送出去")
        } catch let e as AskError {
            XCTAssertEqual(e, AskError.notServed)
        } catch {
            XCTFail("不應該是別的錯：\(error)")
        }
        XCTAssertEqual(sent, 0)
        let ask: ServerAsk = ServerAsk(tripId: "k1", requestId: newRequestId(), task: "chat", input: json("{}"))
        do {
            _ = try await askAI("提示詞", try XCTUnwrap(dest), server: ask)
            XCTFail("後端回 402")
        } catch let e as AskError {
            XCTAssertEqual(e, AskError.quota)
        } catch {
            XCTFail("不應該是別的錯：\(error)")
        }
        XCTAssertEqual(sent, 1)
    }

    func test後端回好了_帶著剩幾句() async throws {
        AI_ENDPOINT = "https://radish-ai.domyweb.org"
        var path: String = ""
        AI_SERVER_SEND = { (p: String, _: Data) async throws -> (body: Data, status: Int) in
            path = p
            let text: String = "{\"ok\":true,\"reply\":\"好\",\"ops\":[],\"left\":19,\"trial_left\":19}"
            return (body: Data(text.utf8), status: 200)
        }
        let ask: ServerAsk = ServerAsk(tripId: "k1", requestId: newRequestId(), task: "chat", input: json("{}"))
        let out: BrainOut = try await askAI("提示詞", try XCTUnwrap(aiDestNow()), server: ask)
        XCTAssertEqual(path, "/v1/ask")
        XCTAssertEqual(out.reply, "好")
        XCTAssertEqual(out.left, ServerLeft(left: 19, trialLeft: 19, passes: nil))
    }

    /* ---------- 句數和通行證的狀態 ---------- */

    func test還沒問過後端_就是全部的試用() {
        let book: PassBook = PassBook()
        XCTAssertEqual(passTrial(book), AI_TRIAL_SAYS)
        XCTAssertEqual(passLeft(book, "k1"), AI_TRIAL_SAYS)
        XCTAssertEqual(passLeft(book, nil), AI_TRIAL_SAYS)
        XCTAssertEqual(passCount(book, "k1"), 0)
    }

    func test問了幾句_試用是整支手機共用的() {
        var book: PassBook = PassBook()
        passNote(&book, "k1", ServerLeft(left: 17, trialLeft: 17, passes: nil), at: 1)
        XCTAssertEqual(passLeft(book, "k1"), 17)
        XCTAssertEqual(passLeft(book, "k2"), 17, "新的一趟沒有另外的試用")
        XCTAssertEqual(passCount(book, "k1"), 0)
    }

    func test買了通行證_這趟多一百句_別趟不變() {
        var book: PassBook = PassBook()
        passNote(&book, "k1", ServerLeft(left: 5, trialLeft: 5, passes: nil), at: 1)
        passNote(&book, "k2", ServerLeft(left: 5, trialLeft: 5, passes: 0), at: 2)
        // 綁定回的
        passNote(&book, "k1", ServerLeft(left: 105, trialLeft: 5, passes: 1), at: 3)
        XCTAssertEqual(passCount(book, "k1"), 1)
        XCTAssertEqual(passLeft(book, "k1"), 105)
        XCTAssertEqual(passLeft(book, "k2"), 5)
        // 在 k2 把試用問完：k1 剩的是自己那 100 句
        passNote(&book, "k2", ServerLeft(left: 0, trialLeft: 0, passes: nil), at: 4)
        XCTAssertEqual(passTrial(book), 0)
        XCTAssertEqual(passLeft(book, "k2"), 0)
        XCTAssertEqual(passLeft(book, "k1"), 100)
        XCTAssertEqual(passCount(book, "k1"), 1, "問一句那條路不講張數，照舊記著")
        XCTAssertEqual(passLeft(book, "k3"), 0, "還沒問過的趟也沒有試用了")
    }

    func test後端說沒有句數了_記成零_張數留著() {
        var book: PassBook = PassBook()
        passNote(&book, "k1", ServerLeft(left: 101, trialLeft: 1, passes: 1), at: 1)
        passEmpty(&book, "k1", at: 2)
        XCTAssertEqual(passLeft(book, "k1"), 0)
        XCTAssertEqual(passTrial(book), 0)
        XCTAssertEqual(passCount(book, "k1"), 1)
        // 再買一張
        passNote(&book, "k1", ServerLeft(left: 100, trialLeft: 0, passes: 2), at: 3)
        XCTAssertEqual(passLeft(book, "k1"), 100)
        XCTAssertEqual(passCount(book, "k1"), 2)
    }

    func test問一句回來剩的比試用多_就是有通行證() {
        var book: PassBook = PassBook()
        passNote(&book, "k1", ServerLeft(left: 80, trialLeft: 0, passes: nil), at: 1)
        XCTAssertEqual(passCount(book, "k1"), 1)
    }

    func test存起來讀回來_代號對不上就當沒問過() throws {
        var book: PassBook = PassBook()
        book.account = "acct-1"
        passNote(&book, "k1", ServerLeft(left: 105, trialLeft: 5, passes: 1), at: 9)
        let data: Data = try JSONEncoder().encode(book)
        XCTAssertEqual(passBookRead(data, account: "acct-1"), book)
        let other: PassBook = passBookRead(data, account: "acct-2")
        XCTAssertEqual(other.account, "acct-2")
        XCTAssertTrue(other.trips.isEmpty, "這一份跟著備份到別支手機，不算數")
        XCTAssertNil(other.trial)
        XCTAssertTrue(passBookRead(data, account: "").trips.isEmpty, "這支手機還沒有代號")
        XCTAssertTrue(passBookRead(json("壞掉"), account: "acct-1").trips.isEmpty)
        XCTAssertTrue(passBookRead(nil, account: "acct-1").trips.isEmpty)
    }

    /* ---------- 買了綁哪一趟 ---------- */

    func test買之前記住替哪一趟買_交易回來對得上() {
        var x: PassIntents = PassIntents()
        passIntentAdd(&x, token: "ABCD-1", tripId: "k1")
        XCTAssertEqual(passIntentTrip(x, token: "abcd-1", tx: "100"), "k1", "Apple 帶回來的大小寫不一定一樣")
        XCTAssertNil(passIntentTrip(x, token: nil, tx: "100"), "不知道替哪一趟買的不能亂綁")
        XCTAssertNil(passIntentTrip(x, token: "zzzz", tx: "100"))
        passIntentClaim(&x, tx: "200", tripId: "k2")
        XCTAssertEqual(passIntentTrip(x, token: nil, tx: "200"), "k2")
        XCTAssertEqual(passIntentTrip(x, token: "abcd-1", tx: "200"), "k2", "使用者指定的優先")
        passIntentDone(&x, token: "ABCD-1", tx: "200")
        XCTAssertEqual(x, PassIntents())
    }

    func test綁不成的原因_哪些要結掉交易() {
        func fail(_ status: Int, _ code: String, _ reason: String) -> PassFail {
            let text: String = "{\"ok\":false,\"error\":\"\(code)\",\"reason\":\"\(reason)\"}"
            return passFailOf(status, json(text))
        }
        XCTAssertEqual(fail(402, "needs_purchase", "revoked"), PassFail.refunded)
        XCTAssertEqual(fail(402, "needs_purchase", "invalid"), PassFail.rejected)
        XCTAssertEqual(fail(409, "pass_used", "other_trip"), PassFail.otherTrip)
        XCTAssertEqual(fail(409, "pass_used", "other_phone"), PassFail.otherPhone)
        XCTAssertEqual(fail(401, "attest_failed", ""), PassFail.verify)
        XCTAssertEqual(fail(503, "not_ready", ""), PassFail.down)
        XCTAssertEqual(passFailOf(500, json("")), PassFail.down, "後端壞掉不能講成太多人在用")
        XCTAssertEqual(fail(503, "ai_down", ""), PassFail.down)
        XCTAssertEqual(fail(429, "busy", ""), PassFail.busy)
        XCTAssertEqual(fail(429, "too_many", ""), PassFail.busy)
        XCTAssertEqual(passFailOf(429, json("")), PassFail.busy)
        // 東西給了、退款了才結；其他留著下次再綁，付了錢不能拿不到
        XCTAssertTrue(passFailFinishes(.otherTrip))
        XCTAssertTrue(passFailFinishes(.refunded))
        for f in [PassFail.offline, .busy, .down, .verify, .unsupported, .rejected, .otherPhone, .noTrip] {
            XCTAssertFalse(passFailFinishes(f), f.rawValue)
        }
        XCTAssertTrue(passFailCanRetry(.offline))
        XCTAssertTrue(passFailCanRetry(.busy))
        XCTAssertTrue(passFailCanRetry(.down))
        XCTAssertFalse(passFailCanRetry(.otherPhone))
        XCTAssertFalse(passFailCanRetry(.refunded))
    }

    /* ---------- 排整趟、重排（/v1/plan） ---------- */

    private func slotsOf(_ input: [String: Any]) throws -> [[String: Any]] {
        return try XCTUnwrap(input["slots"] as? [[String: Any]])
    }

    private func stopIn(_ input: [String: Any], _ id: String) throws -> [String: Any]? {
        for s in try slotsOf(input) {
            for it in try XCTUnwrap(s["items"] as? [[String: Any]]) where (it["id"] as? String) == id {
                return it
            }
        }
        return nil
    }

    func test排整趟的欄位_照後端的契約() throws {
        var d: AppState = state()
        var trip: Trip = try XCTUnwrap(d.trip)
        trip.who = [TripWho.kids, TripWho.partner]
        trip.kidAge = "5 歲"
        trip.wish = "媽媽不吃牛"
        trip.tweaks = [Tweak.easy]
        // 三站：一站鎖住、一站去過、一站只是要留著（訂好的）
        let all: [Found] = allItems(trip)
        XCTAssertTrue(all.count >= 3)
        let lockId: String = all[0].it.id
        let pulledId: String = all[1].it.id
        let keepId: String = all[2].it.id
        for si in trip.slots.indices {
            for ii in trip.slots[si].items.indices {
                if trip.slots[si].items[ii].id == lockId { trip.slots[si].items[ii].lock = true }
                if trip.slots[si].items[ii].id == pulledId { trip.slots[si].items[ii].status = .pulled }
            }
        }
        d.trip = trip
        d.trip?.base = .C
        trip.base = .C
        let held: Set<String> = [lockId, pulledId, keepId]
        let clock: ChatClock = ChatClock(phase: .trip(day: 2), hour: 14, minute: 5)
        let input: [String: Any] = serverPlanInput(
            trip, d.settings, basket: ["望遠市場", " ", "望遠市場"], held: held, note: "這次不要那麼趕", redo: true,
            clock: clock)

        let city: [String: Any] = try XCTUnwrap(input["city"] as? [String: Any])
        XCTAssertEqual(city["name"] as? String, "首爾")
        XCTAssertEqual(city["country"] as? String, "韓國")
        XCTAssertNotNil(city["lat"] as? Double)
        XCTAssertNotNil(city["lng"] as? Double)
        XCTAssertEqual(input["start"] as? String, "2026-12-04")
        XCTAssertEqual(input["days"] as? Int, 5)
        XCTAssertEqual(input["people"] as? Int, 2)
        XCTAssertFalse((try XCTUnwrap(input["base"] as? String)).isEmpty, "首爾送住哪一帶")
        XCTAssertEqual(input["who"] as? [String], ["partner", "kids"], "照畫面的順序")
        XCTAssertEqual(input["kid_age"] as? String, "5 歲")
        XCTAssertEqual(input["tweaks"] as? [String], ["easy"])
        XCTAssertEqual(input["slow"] as? Bool, true, "這趟選了輕鬆，一段最多 2 站")
        XCTAssertFalse((try XCTUnwrap(input["habit"] as? String)).isEmpty)
        XCTAssertEqual(input["wish"] as? String, "媽媽不吃牛")
        XCTAssertEqual(input["basket"] as? [String], ["望遠市場"], "空的、重複的不送")
        XCTAssertEqual(input["note"] as? String, "這次不要那麼趕")
        XCTAssertEqual(input["redo"] as? Bool, true)
        let now: [String: Any] = try XCTUnwrap(input["now"] as? [String: Any])
        XCTAssertEqual(now["phase"] as? String, "trip")
        XCTAssertEqual(now["day"] as? Int, 2)
        XCTAssertEqual(now["hour"] as? Int, 14)
        XCTAssertNil(input["prompt"], "後端不收提示詞")

        // 每天每段一格，同一格只送一次
        let slots: [[String: Any]] = try slotsOf(input)
        XCTAssertEqual(slots.count, 5 * PARTS.count)
        var keys: Set<String> = []
        for s in slots {
            let day: Int = try XCTUnwrap(s["day"] as? Int)
            let part: String = try XCTUnwrap(s["part"] as? String)
            XCTAssertTrue(day >= 1 && day <= 5)
            XCTAssertNotNil(Part(rawValue: part))
            XCTAssertTrue(keys.insert("\(day)\(part)").inserted)
            for it in try XCTUnwrap(s["items"] as? [[String: Any]]) {
                XCTAssertTrue(serverIdOK(try XCTUnwrap(it["id"] as? String)))
                XCTAssertNotNil(StopSize(rawValue: try XCTUnwrap(it["s"] as? String)))
                XCTAssertNotNil(Cat(rawValue: try XCTUnwrap(it["c"] as? String)))
            }
        }
        // 到的那天下午才到：第 1 天上午在路上
        let first: [String: Any] = try XCTUnwrap(
            slots.first { (s: [String: Any]) -> Bool in (s["day"] as? Int) == 1 && (s["part"] as? String) == "am" })
        XCTAssertEqual(first["off"] as? Bool, true)

        // 不能動的三種各自標
        let locked: [String: Any] = try XCTUnwrap(try stopIn(input, lockId))
        XCTAssertEqual(locked["locked"] as? Bool, true)
        XCTAssertNil(locked["keep"])
        let pulled: [String: Any] = try XCTUnwrap(try stopIn(input, pulledId))
        XCTAssertEqual(pulled["pulled"] as? Bool, true)
        XCTAssertNil(pulled["keep"])
        let kept: [String: Any] = try XCTUnwrap(try stopIn(input, keepId))
        XCTAssertEqual(kept["keep"] as? Bool, true)
        XCTAssertNil(kept["locked"])
        XCTAssertNil(kept["pulled"])
        if all.count > 3 {
            let free: [String: Any] = try XCTUnwrap(try stopIn(input, all[3].it.id))
            XCTAssertNil(free["keep"])
            XCTAssertNil(free["locked"])
            XCTAssertNil(free["pulled"])
        }

        // 候選：要留著的不給，其他格式照契約
        let cands: [[String: Any]] = try XCTUnwrap(input["candidates"] as? [[String: Any]])
        XCTAssertFalse(cands.isEmpty)
        XCTAssertTrue(cands.count <= SERVER_PLAN_CAND_MAX)
        for c in cands {
            let id: String = try XCTUnwrap(c["id"] as? String)
            XCTAssertFalse(held.contains(id), "要留著的不當候選")
            XCTAssertFalse((try XCTUnwrap(c["n"] as? String)).isEmpty)
            XCTAssertFalse((try XCTUnwrap(c["area"] as? String)).isEmpty)
            XCTAssertNil(c["star"], "排整趟的候選沒有這一欄")
            if let closed = c["closed"] as? String { XCTAssertFalse(closed.hasPrefix(",")) }
            if let official = c["official"] { XCTAssertEqual(official as? Bool, true, "沒讀過官方頁的不送這一欄") }
        }
        XCTAssertNoThrow(try JSONSerialization.data(withJSONObject: input, options: []))
    }

    func test排整趟_沒講的欄位不送() throws {
        let d: AppState = state()
        let trip: Trip = try XCTUnwrap(d.trip)
        let input: [String: Any] = serverPlanInput(trip, d.settings)
        for key in ["who", "kid_age", "tweaks", "slow", "wish", "basket", "note", "redo", "now"] {
            XCTAssertNil(input[key], key)
        }
        // 還沒出發不送 now：後端只看旅途中的
        let plan: ChatClock = ChatClock(phase: .plan(daysToGo: 3), hour: 9, minute: 0)
        XCTAssertNil(serverPlanInput(trip, d.settings, clock: plan)["now"])
        var none: Trip = trip
        none.people = 0
        XCTAssertEqual(serverPlanInput(none, d.settings)["people"] as? Int, 1, "0 個人送 1")
    }

    func test排整趟_住哪一家不送() throws {
        let d: AppState = state()
        var trip: Trip = try XCTUnwrap(d.trip)
        trip.stayName = "蘿蔔星辰飯店"
        trip.wish = "離蘿蔔星辰飯店近一點"
        let si: Int = try XCTUnwrap(trip.slots.firstIndex { (s: Slot) -> Bool in s.off != true })
        trip.slots[si].items.append(Stop(id: "m1hotel", n: "蘿蔔星辰飯店", kr: "", s: .S, c: .shop, mine: true))
        let input: [String: Any] = serverPlanInput(
            trip, d.settings, basket: ["蘿蔔星辰飯店旁邊的麵店"], note: "從蘿蔔星辰飯店出發")
        let text: String = String(
            decoding: try JSONSerialization.data(withJSONObject: input, options: []), as: UTF8.self)
        XCTAssertFalse(text.contains("蘿蔔星辰"), "住宿的名字不能出去")
        let it: [String: Any] = try XCTUnwrap(try stopIn(input, "m1hotel"))
        XCTAssertEqual(it["n"] as? String, STAY_WORD)
        XCTAssertEqual(it["stay"] as? Bool, true)
    }

    func test排整趟_別的城市照送_不看只會首爾的那個開關() throws {
        var draft: TripDraft = TripDraft(start: "2027-01-02", days: 3, arrive: .am, leave: .pm, people: 2)
        draft.setCity(try XCTUnwrap(newCity("福岡", cc: "JP", country: "日本", lat: 33.5902, lng: 130.4017)))
        var trip: Trip = blankTrip(draft)
        trip.id = "k1fukuoka"
        XCTAssertFalse(trip.hasPack)
        XCTAssertTrue(serverServes(trip), "聊天和路線也收別的城市")
        // 別的城市帶著候選，後端整包退回
        let chat: ServerAsk = try XCTUnwrap(serverChatAsk("嗨", trip, defaultSettings(), [], requestId: "r2"))
        let said: [String: Any] = try dict(chat.input)
        XCTAssertEqual((said["candidates"] as? [Any])?.count, 0)
        let chatTrip: [String: Any] = try XCTUnwrap(said["trip"] as? [String: Any])
        XCTAssertEqual((chatTrip["city"] as? [String: Any])?["name"] as? String, "福岡")
        let routeAsk: ServerAsk = try XCTUnwrap(serverRouteAsk(trip, defaultSettings(), 1, requestId: "r3"))
        XCTAssertEqual(try dict(routeAsk.input)["base"] as? String, "住的地方", "不能寫成從市中心出發")
        XCTAssertTrue(serverPlans(trip), "排整趟哪個城市都收")
        let ask: ServerPlanAsk = try XCTUnwrap(serverPlanAsk(trip, defaultSettings(), requestId: "r1"))
        let input: [String: Any] = try dict(ask.input)
        let city: [String: Any] = try XCTUnwrap(input["city"] as? [String: Any])
        XCTAssertEqual(city["name"] as? String, "福岡")
        XCTAssertEqual(city["country"] as? String, "日本")
        XCTAssertEqual(try XCTUnwrap(city["lat"] as? Double), 33.5902, accuracy: 0.0001)
        let route: [String: Any] = serverRouteInput(trip, defaultSettings(), 1, nil)
        XCTAssertEqual((route["city"] as? [String: Any])?["name"] as? String, "福岡", "路線沒送城市會被當成首爾")
        XCTAssertNil(input["candidates"], "沒有資料包的城市不送候選")
        XCTAssertNil(input["base"], "沒查到住的位置就不送")
        var located: Trip = trip
        located.stayName = "蘿蔔星辰飯店"
        located.staySpot = StaySpot(name: "蘿蔔星辰飯店", kr: "福岡市博多区 1-2-3", lat: 33.58721, lng: 130.42123)
        let near: ServerPlanAsk = try XCTUnwrap(serverPlanAsk(located, defaultSettings(), requestId: "r2"))
        XCTAssertEqual(try dict(near.input)["base"] as? String, "緯度 33.59、經度 130.42 附近")
        let raw: String = String(decoding: near.input, as: UTF8.self)
        XCTAssertFalse(raw.contains("蘿蔔星辰") || raw.contains("博多区") || raw.contains("33.587"), raw)
        XCTAssertEqual(try slotsOf(input).count, 3 * PARTS.count)
        var noId: Trip = trip
        noId.id = nil
        XCTAssertNil(serverPlanAsk(noId, defaultSettings(), requestId: "r1"), "沒有代號後端記不了次數")
        var long: Trip = trip
        long.days = TRIP_DAYS_MAX + 1
        XCTAssertFalse(serverPlans(long))
    }

    func test排整趟送出去的那一包_沒有提示詞和task() throws {
        let d: AppState = state()
        let trip: Trip = try XCTUnwrap(d.trip)
        let rid: String = newRequestId()
        let a: ServerPlanAsk = try XCTUnwrap(serverPlanAsk(trip, d.settings, requestId: rid))
        let b: ServerPlanAsk = try XCTUnwrap(serverPlanAsk(trip, d.settings, requestId: rid))
        XCTAssertEqual(a, b, "行程沒動，組出來要一模一樣，後端才認得是同一次")
        let fields: [String: Any] = try dict(try serverPlanFields(a))
        XCTAssertEqual(Set(fields.keys), ["request_id", "trip_id", "input"])
        XCTAssertEqual(fields["request_id"] as? String, rid)
        XCTAssertEqual(fields["trip_id"] as? String, trip.id)
        XCTAssertNotNil(fields["input"] as? [String: Any])
        XCTAssertEqual(serverTimeout("/v1/plan"), SERVER_PLAN_TIMEOUT)
        XCTAssertEqual(serverTimeout("/v1/ask"), SERVER_TIMEOUT)
        XCTAssertTrue(SERVER_PLAN_TIMEOUT > 120, "後端自己等 AI 最多 120 秒，手機要等得比它久")
    }

    func test同一次排整趟的代號_沒收到結果再按一次用同一個() throws {
        let d: AppState = state()
        let trip: Trip = try XCTUnwrap(d.trip)
        let first: ServerPlanAsk = try XCTUnwrap(serverPlanAsk(trip, d.settings, requestId: "r-first"))
        let kept: ServerPlanKept = serverPlanKeep(nil, first, at: 1000)
        XCTAssertEqual(kept.requestId, "r-first")
        XCTAssertTrue(serverPlanKeptLive(kept, tripId: first.tripId, at: 2000))
        XCTAssertFalse(serverPlanKeptLive(kept, tripId: "other", at: 2000))
        XCTAssertFalse(serverPlanKeptLive(nil, tripId: first.tripId, at: 2000))

        // 再按一次：行程沒動，只有「現在」不一樣，還是同一個
        let clock: ChatClock = ChatClock(phase: .trip(day: 1), hour: 20, minute: 0)
        let again: ServerPlanAsk = try XCTUnwrap(
            serverPlanAsk(trip, d.settings, clock: clock, requestId: "r-second"))
        XCTAssertNotEqual(again.input, first.input)
        XCTAssertEqual(serverPlanMark(again.input), serverPlanMark(first.input), "now 不算")
        XCTAssertEqual(serverPlanKeep(kept, again, at: 2000), kept)

        // 附的那一句不一樣、過了後端記得的時間、換了一趟：都用新的
        let other: ServerPlanAsk = try XCTUnwrap(
            serverPlanAsk(trip, d.settings, note: "多排咖啡廳", requestId: "r-third"))
        XCTAssertEqual(serverPlanKeep(kept, other, at: 2000).requestId, "r-third")
        XCTAssertEqual(serverPlanKeep(kept, again, at: 1000 + SERVER_PLAN_KEEP_SECS + 1).requestId, "r-second")
        var moved: ServerPlanAsk = again
        moved.tripId = "k2"
        XCTAssertEqual(serverPlanKeep(kept, moved, at: 2000).requestId, "r-second")

        let data: Data = try JSONEncoder().encode(kept)
        XCTAssertEqual(try JSONDecoder().decode(ServerPlanKept.self, from: data), kept)
    }

    func test排好回來的那一包_plan是物件_直接讀() throws {
        let text: String = """
            {"ok":true,"plan":{"reply":"排好了","warn":["帶外套"],
             "days":[{"day":1,"am":{"off":true},
               "pm":{"stops":[{"id":"p0","n":"景福宮","local":"경복궁","c":"sight","s":"L","lat":37.58,"lng":126.98,"go":"地鐵 20 分鐘（估）","tip":"上午人少","why":"第一次來"}]},
               "eve":[{"n":"明洞餃子","c":"eat","s":"S"}]}],
             "left":["N 首爾塔：排不下"]},
             "plan_left":0,"redo_left":10,"passes":1,"left":118,"trial_left":18}
            """
        let body: Data = json(text)
        let out: WholePlanOut = try XCTUnwrap(serverPlanOut(body))
        XCTAssertEqual(out.reply, "排好了")
        XCTAssertEqual(out.warn, ["帶外套"])
        XCTAssertEqual(out.left, ["N 首爾塔：排不下"])
        XCTAssertEqual(out.stopCount, 2)
        XCTAssertEqual(out.days.first?.parts[Part.am]?.off, true)
        XCTAssertEqual(out.days.first?.parts[Part.pm]?.stops.first?.id, "p0")
        XCTAssertEqual(out.noSpot, ["明洞餃子"], "沒給位置的站留著，名字記下來")
        // 跟從字裡讀的是同一套規則
        let planText: String = String(
            decoding: try JSONSerialization.data(withJSONObject: try XCTUnwrap(try dict(body)["plan"]), options: []),
            as: UTF8.self)
        XCTAssertEqual(readWholePlan(planText), out)

        XCTAssertEqual(serverPlanLeft(body), ServerPlanLeft(planLeft: 0, redoLeft: 10))
        XCTAssertEqual(
            serverLeft(body),
            ServerLeft(left: 118, trialLeft: 18, passes: 1, plan: ServerPlanLeft(planLeft: 0, redoLeft: 10)))
        XCTAssertNil(serverPlanOut(json("{\"ok\":true,\"reply\":\"好\",\"ops\":[]}")), "沒有 plan")
        XCTAssertNil(serverPlanOut(json("{\"ok\":true,\"plan\":\"不是物件\"}")))
        XCTAssertNil(serverPlanOut(json("壞掉")))
        XCTAssertNil(serverPlanLeft(json("{\"ok\":true,\"left\":3,\"trial_left\":3}")), "問一句那條路不講次數")
        XCTAssertNil(serverLeft(json("{\"ok\":true,\"left\":3,\"trial_left\":3}"))?.plan)
    }

    func test沒有次數了_三種原因_跟句數用完分開() {
        func quota(_ reason: String) -> ServerPlanQuota? {
            let text: String =
                "{\"ok\":false,\"error\":\"plan_quota\",\"reason\":\"\(reason)\",\"plan_left\":0,\"redo_left\":0,\"message\":\"…\"}"
            return serverPlanQuota(json(text))
        }
        let none: ServerPlanLeft = ServerPlanLeft(planLeft: 0, redoLeft: 0)
        XCTAssertEqual(quota("free_used"), ServerPlanQuota(why: .freeUsed, left: none))
        XCTAssertEqual(quota("redo_needs_pass"), ServerPlanQuota(why: .redoNeedsPass, left: none))
        XCTAssertEqual(quota("redo_used"), ServerPlanQuota(why: .redoUsed, left: none))
        XCTAssertEqual(quota("新的原因")?.why, PlanQuotaWhy.unknown)
        XCTAssertEqual(
            serverPlanQuota(json("{\"ok\":false,\"error\":\"plan_quota\"}")),
            ServerPlanQuota(why: .unknown, left: none), "沒帶次數就當成都沒有")
        XCTAssertNil(serverPlanQuota(json("{\"ok\":false,\"error\":\"quota\",\"left\":0}")), "句數用完是另一回事")
        XCTAssertNil(serverPlanQuota(json("{\"ok\":false,\"error\":\"busy\"}")))
        XCTAssertNil(serverPlanQuota(json("")))
        // 手機不認得 plan_quota 的地方（問一句那條路）照狀態碼，不會變成句數用完
        let body: Data = json("{\"ok\":false,\"error\":\"plan_quota\",\"reason\":\"free_used\"}")
        XCTAssertEqual(serverError(402, body), AskError.http(402))
    }

    func test請後端排整趟_走v1plan_各種回法() async throws {
        AI_ENDPOINT = "https://radish-ai.domyweb.org"
        let dest: AIDest = try XCTUnwrap(aiDestNow())
        let ask: ServerPlanAsk = ServerPlanAsk(tripId: "k1", requestId: newRequestId(), input: json("{\"days\":3}"))
        var path: String = ""
        var sent: [String: Any] = [:]
        var reply: (body: Data, status: Int) = (body: Data(), status: 200)
        AI_SERVER_SEND = { (p: String, fields: Data) async throws -> (body: Data, status: Int) in
            path = p
            sent = ((try? JSONSerialization.jsonObject(with: fields, options: [])) as? [String: Any]) ?? [:]
            return reply
        }

        let good: String =
            "{\"ok\":true,\"plan\":{\"reply\":\"好\",\"warn\":[],\"days\":[{\"day\":1,\"pm\":{\"stops\":[{\"n\":\"景福宮\"}]}}],\"left\":[]},\"plan_left\":0,\"redo_left\":0,\"passes\":0,\"left\":20,\"trial_left\":20}"
        reply = (body: json(good), status: 200)
        let got: ServerPlanGot = try await askServerPlan(ask, dest)
        XCTAssertEqual(path, "/v1/plan")
        XCTAssertEqual(sent["request_id"] as? String, ask.requestId)
        XCTAssertEqual(sent["trip_id"] as? String, "k1")
        XCTAssertNil(sent["prompt"])
        XCTAssertEqual(got.plan.stopCount, 1)
        XCTAssertEqual(got.left?.plan, ServerPlanLeft(planLeft: 0, redoLeft: 0))
        XCTAssertEqual(got.left?.left, 20)

        func fail(_ status: Int, _ text: String) async -> Error? {
            reply = (body: json(text), status: status)
            do {
                _ = try await askServerPlan(ask, dest)
                return nil
            } catch {
                return error
            }
        }
        let blocked: Error? = await fail(
            402, "{\"ok\":false,\"error\":\"plan_quota\",\"reason\":\"redo_needs_pass\",\"plan_left\":0,\"redo_left\":0}")
        XCTAssertEqual((blocked as? ServerPlanQuota)?.why, PlanQuotaWhy.redoNeedsPass)
        let done: Error? = await fail(409, "{\"ok\":false,\"error\":\"already_done\"}")
        XCTAssertEqual(done as? AskError, AskError.stale)
        let changed: Error? = await fail(409, "{\"ok\":false,\"error\":\"request_mismatch\"}")
        XCTAssertEqual(changed as? AskError, AskError.stale)
        let bad: Error? = await fail(502, "{\"ok\":false,\"error\":\"bad_output\"}")
        XCTAssertEqual(bad as? AskError, AskError.badReply)
        let long: Error? = await fail(413, "{\"ok\":false,\"error\":\"too_long\"}")
        XCTAssertEqual(long as? AskError, AskError.http(413))
        let budget: Error? = await fail(503, "{\"ok\":false,\"error\":\"budget\"}")
        XCTAssertEqual(budget as? AskError, AskError.busy(503))
        let empty: Error? = await fail(200, "{\"ok\":true}")
        XCTAssertEqual(empty as? AskError, AskError.badReply, "回 200 但沒有 plan")

        // 自己填了金鑰：不走後端，這條路不送
        CLAUDE_KEY = "sk-ant-test"
        path = ""
        let moved: Error? = await fail(200, good)
        XCTAssertEqual(moved as? AskError, AskError.destChanged)
        XCTAssertEqual(path, "", "沒有送出去")
    }

    func test排整趟的次數_記在這一趟_沒網路也看得到() throws {
        var book: PassBook = PassBook()
        XCTAssertNil(passPlanLeft(book, "k1"), "還沒問過後端")
        XCTAssertNil(passRedoLeft(book, "k1"))
        XCTAssertFalse(passPlanBlocked(book, "k1"), "不知道就照送，由後端決定")
        XCTAssertFalse(passPlanBlocked(book, nil))

        // 免費排了一次：這趟不能再排、也不能重排
        let none: ServerPlanLeft = ServerPlanLeft(planLeft: 0, redoLeft: 0)
        passNote(&book, "k1", ServerLeft(left: 20, trialLeft: 20, passes: 0, plan: none), at: 1)
        XCTAssertEqual(passPlanLeft(book, "k1"), 0)
        XCTAssertEqual(passRedoLeft(book, "k1"), 0)
        XCTAssertTrue(passPlanBlocked(book, "k1"))
        XCTAssertFalse(passPlanBlocked(book, "k2"), "別趟還沒問過")

        // 問了一句（那條路不講次數）：次數留著
        passNote(&book, "k1", ServerLeft(left: 19, trialLeft: 19, passes: nil), at: 2)
        XCTAssertEqual(passPlanLeft(book, "k1"), 0)
        XCTAssertTrue(passPlanBlocked(book, "k1"))
        XCTAssertEqual(passPlanLeft(book, "k2"), nil)

        // 買了通行證，綁定回的帶新的次數
        let ten: ServerPlanLeft = ServerPlanLeft(planLeft: 0, redoLeft: 10)
        passNote(&book, "k1", ServerLeft(left: 119, trialLeft: 19, passes: 1, plan: ten), at: 3)
        XCTAssertEqual(passRedoLeft(book, "k1"), 10)
        XCTAssertFalse(passPlanBlocked(book, "k1"))

        // 存起來讀回來還在；舊存檔沒有這兩欄也讀得回來
        book.account = "acct-1"
        let data: Data = try JSONEncoder().encode(book)
        XCTAssertEqual(passBookRead(data, account: "acct-1"), book)
        let oldText: String =
            "{\"account\":\"acct-1\",\"trial\":5,\"trips\":{\"k1\":{\"passes\":1,\"left\":105,\"trialLeft\":5,\"at\":9}}}"
        let old: PassBook = passBookRead(json(oldText), account: "acct-1")
        XCTAssertEqual(passLeft(old, "k1"), 105)
        XCTAssertNil(passPlanLeft(old, "k1"))
        XCTAssertFalse(passPlanBlocked(old, "k1"))
    }

    func test後端只講了次數_句數和張數照手機記的() {
        var book: PassBook = PassBook()
        passNote(&book, "k1", ServerLeft(left: 107, trialLeft: 7, passes: 1), at: 1)
        let none: ServerPlanLeft = ServerPlanLeft(planLeft: 0, redoLeft: 0)
        passNote(&book, "k1", passPlanAsLeft(book, "k1", none), at: 2)
        XCTAssertEqual(passLeft(book, "k1"), 107)
        XCTAssertEqual(passTrial(book), 7)
        XCTAssertEqual(passCount(book, "k1"), 1)
        XCTAssertTrue(passPlanBlocked(book, "k1"))
        // 這一趟還沒問過後端就被擋（免費那次在別趟用掉了）
        passNote(&book, "k2", passPlanAsLeft(book, "k2", none), at: 3)
        XCTAssertEqual(passLeft(book, "k2"), 7, "剩的試用照舊")
        XCTAssertEqual(passCount(book, "k2"), 0)
        XCTAssertTrue(passPlanBlocked(book, "k2"))
        XCTAssertEqual(passLeft(book, "k1"), 107, "別趟不動")
    }

    func test張數變多而沒講次數_上次記的不算() {
        var book: PassBook = PassBook()
        let none: ServerPlanLeft = ServerPlanLeft(planLeft: 0, redoLeft: 0)
        passNote(&book, "k1", ServerLeft(left: 20, trialLeft: 20, passes: 0, plan: none), at: 1)
        XCTAssertTrue(passPlanBlocked(book, "k1"))
        passNote(&book, "k1", ServerLeft(left: 120, trialLeft: 20, passes: 1), at: 2)
        XCTAssertNil(passPlanLeft(book, "k1"), "多了一張通行證，重排幾次要重新問")
        XCTAssertFalse(passPlanBlocked(book, "k1"))
    }

    func test免費那一次用過了_整支手機記著_新開的一趟也知道() throws {
        var book: PassBook = PassBook()
        XCTAssertFalse(passFreeGone(book, nil), "後端還沒講過，照送")
        XCTAssertFalse(passFreeGone(book, "k1"))

        // 問一句那條路不講次數：不知道
        passNote(&book, "k1", ServerLeft(left: 19, trialLeft: 19, passes: nil), at: 1)
        XCTAssertNil(book.freeUsed)

        // 沒有通行證的這一趟還有不算次數的那一次：免費的還在
        let one: ServerPlanLeft = ServerPlanLeft(planLeft: 1, redoLeft: 0)
        passNote(&book, "k1", ServerLeft(left: 19, trialLeft: 19, passes: 0, plan: one), at: 2)
        XCTAssertEqual(book.freeUsed, false)
        XCTAssertFalse(passFreeGone(book, nil))

        // 免費排了一次：這一趟、新開的一趟、還沒問過的別趟都知道要通行證
        let none: ServerPlanLeft = ServerPlanLeft(planLeft: 0, redoLeft: 0)
        passNote(&book, "k1", ServerLeft(left: 19, trialLeft: 19, passes: 0, plan: none), at: 3)
        XCTAssertEqual(book.freeUsed, true)
        XCTAssertTrue(passFreeGone(book, nil), "新開的一趟")
        XCTAssertTrue(passFreeGone(book, "k1"))
        XCTAssertTrue(passFreeGone(book, "k2"))

        // 之後問一句（不講次數）：記號留著
        passNote(&book, "k1", ServerLeft(left: 18, trialLeft: 18, passes: nil), at: 4)
        XCTAssertEqual(book.freeUsed, true)

        // 替 k2 買了通行證：那一趟不擋，別趟照舊。有通行證的那一趟講的次數不拿來改記號
        let ten: ServerPlanLeft = ServerPlanLeft(planLeft: 1, redoLeft: 10)
        passNote(&book, "k2", ServerLeft(left: 118, trialLeft: 18, passes: 1, plan: ten), at: 5)
        XCTAssertEqual(book.freeUsed, true)
        XCTAssertFalse(passFreeGone(book, "k2"))
        XCTAssertTrue(passFreeGone(book, "k1"))
        XCTAssertTrue(passFreeGone(book, nil))

        // 存起來讀回來還在；舊存檔沒有這一欄也讀得回來，當成還沒講過
        book.account = "acct-1"
        let data: Data = try JSONEncoder().encode(book)
        XCTAssertEqual(passBookRead(data, account: "acct-1").freeUsed, true)
        let oldText: String =
            "{\"account\":\"acct-1\",\"trial\":5,\"trips\":{\"k1\":{\"passes\":0,\"left\":5,\"trialLeft\":5,\"at\":9}}}"
        let old: PassBook = passBookRead(json(oldText), account: "acct-1")
        XCTAssertNil(old.freeUsed)
        XCTAssertFalse(passFreeGone(old, "k1"))
    }

    func test後端回免費那次用過了_手機記下來() {
        // plan_quota 那一包沒有句數、張數，照手機記的湊（passPlanAsLeft）。這一趟沒有通行證，記號就記起來
        var book: PassBook = PassBook()
        let none: ServerPlanLeft = ServerPlanLeft(planLeft: 0, redoLeft: 0)
        passNote(&book, "k9", passPlanAsLeft(book, "k9", none), at: 1)
        XCTAssertEqual(book.freeUsed, true)
        XCTAssertTrue(passFreeGone(book, nil))
    }
}
