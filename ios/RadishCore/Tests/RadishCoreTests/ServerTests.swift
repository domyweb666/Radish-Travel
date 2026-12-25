// 走蘿蔔旅行後端那條路的純邏輯（Server.swift）：送的欄位、回的怎麼讀、錯誤代碼、句數和通行證的狀態、買了綁哪一趟。
// SwiftUI 版才有，mobile/tests 沒有對應的。
import XCTest

@testable import RadishCore

final class ServerTests: XCTestCase {
    private var oldKey: String = ""
    private var oldEnd: String = ""
    private var oldBridge: String = ""
    private var oldOK: Bool = true

    override func setUp() {
        super.setUp()
        oldKey = CLAUDE_KEY
        oldEnd = AI_ENDPOINT
        oldBridge = BRIDGE_URL
        oldOK = AI_SERVER_OK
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
        XCTAssertFalse(serverWholeOn(), "後端的排整趟還沒接")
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
        XCTAssertEqual(fail(503, "not_ready", ""), PassFail.busy)
        XCTAssertEqual(passFailOf(500, json("")), PassFail.busy)
        // 東西給了、退款了才結；其他留著下次再綁，付了錢不能拿不到
        XCTAssertTrue(passFailFinishes(.otherTrip))
        XCTAssertTrue(passFailFinishes(.refunded))
        for f in [PassFail.offline, .busy, .verify, .unsupported, .rejected, .otherPhone, .noTrip] {
            XCTAssertFalse(passFailFinishes(f), f.rawValue)
        }
        XCTAssertTrue(passFailCanRetry(.offline))
        XCTAssertTrue(passFailCanRetry(.busy))
        XCTAssertFalse(passFailCanRetry(.otherPhone))
        XCTAssertFalse(passFailCanRetry(.refunded))
    }
}
