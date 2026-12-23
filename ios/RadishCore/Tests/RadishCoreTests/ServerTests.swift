// 蘿蔔旅行的 AI 後端：剩幾句、錯誤代號換成白話。後端程式在 server/。
import XCTest

@testable import RadishCore

final class ServerTests: XCTestCase {
    private func body(_ code: String) -> Data {
        return Data("{\"ok\":false,\"error\":\"\(code)\"}".utf8)
    }

    func test剩幾句_後端講的算數_沒問過是二十句_不走後端不限() {
        XCTAssertEqual(aiLeft(nil, metered: true), 20)
        XCTAssertEqual(aiLeft(3, metered: true), 3)
        XCTAssertEqual(aiLeft(-1, metered: true), 0)
        XCTAssertNil(aiLeft(3, metered: false))
    }

    func test剩幾句_附著代號存_換手機和舊格式當沒問過() {
        let saved: String = aiLeftSave(0, device: "AAAA-1")
        XCTAssertEqual(aiLeftLoad(saved, device: "AAAA-1"), 0)
        XCTAssertNil(aiLeftLoad(saved, device: "BBBB-2"), "備份還原到新手機，代號不一樣")
        XCTAssertNil(aiLeftLoad(saved, device: ""), "新手機還沒有代號")
        XCTAssertNil(aiLeftLoad("0", device: "AAAA-1"), "舊格式只有數字")
        XCTAssertNil(aiLeftLoad(nil, device: "AAAA-1"))
        XCTAssertEqual(aiLeft(aiLeftLoad(saved, device: "BBBB-2"), metered: true), AI_FREE_SAYS)
    }

    func test回答裡帶剩幾句() throws {
        let out: BrainOut = try brainFromServer(Data("{\"ok\":true,\"reply\":\"好\",\"ops\":[],\"left\":7}".utf8))
        XCTAssertEqual(out.reply, "好")
        XCTAssertEqual(out.left, 7)
        XCTAssertNil(try brainFromServer(Data("{\"reply\":\"好\",\"ops\":[]}".utf8)).left)
    }

    func test錯誤代號() {
        XCTAssertEqual(serverError(402, body("quota")), AskError.quota)
        XCTAssertEqual(serverError(503, body("budget")), AskError.budget)
        XCTAssertEqual(serverError(401, body("attest_failed")), AskError.attest)
        XCTAssertEqual(serverError(401, body("not_registered")), AskError.attest)
        XCTAssertEqual(serverError(422, body("refused")), AskError.refused)
        XCTAssertEqual(serverError(502, body("cut_off")), AskError.cutOff)
        XCTAssertEqual(serverError(502, body("bad_output")), AskError.badReply)
        XCTAssertEqual(serverError(502, body("ai_down")), AskError.http(502))
        XCTAssertEqual(serverError(503, body("not_ready")), AskError.http(503))
        XCTAssertEqual(serverError(400, body("clock")), AskError.clock)
        XCTAssertEqual(serverError(400, body("bad_request")), AskError.badRequest)
        XCTAssertEqual(serverError(409, body("busy")), AskError.waiting)
        XCTAssertEqual(serverError(413, body("too_long")), AskError.tooLong)
        XCTAssertEqual(serverError(429, body("too_many")), AskError.tooMany)
        XCTAssertEqual(serverError(500, Data("壞的".utf8)), AskError.http(500))
    }

    func test白話原因_用完和這個月休息不叫他再送() {
        XCTAssertEqual(talkFailWhy(talkFailCode(AskError.quota)), AI_USED_UP + "。")
        XCTAssertFalse(talkFailCanRetry(talkFailCode(AskError.quota)))
        XCTAssertEqual(talkFailWhy(talkFailCode(AskError.budget)), "這個月的 AI 額度用完了，下個月一號再開。")
        XCTAssertFalse(talkFailCanRetry(talkFailCode(AskError.budget)))
        XCTAssertTrue(talkFailCanRetry(talkFailCode(AskError.attest)))
        XCTAssertEqual(talkFailOf("quota"), TalkFail.quota, "存進對話再讀回來是同一種")
    }

    func test每個後端代號都有白話原因_再送有用的才放再送一次() {
        let all: [(code: String, status: Int, retry: Bool)] = [
            ("bad_request", 400, false), ("clock", 400, true), ("not_registered", 401, true),
            ("attest_failed", 401, true), ("quota", 402, false), ("too_long", 413, false), ("refused", 422, false),
            ("too_many", 429, false), ("ai_down", 502, true), ("cut_off", 502, true), ("bad_output", 502, true),
            ("budget", 503, false), ("not_ready", 503, true), ("busy", 409, true),
        ]
        for x in all {
            let fail: TalkFail = talkFailCode(serverError(x.status, body(x.code)))
            XCTAssertNotNil(talkFailWhy(fail), x.code)
            XCTAssertEqual(talkFailCanRetry(fail), x.retry, x.code)
            XCTAssertEqual(fail == TalkFail.quota, x.code == "quota", "只有 quota 算用完：\(x.code)")
            XCTAssertEqual(talkFailOf(fail.rawValue), fail, x.code)
        }
    }

    func test手機不支援_講明不能用_不叫他再送() {
        let fail: TalkFail = talkFailCode(AskError.noAttest)
        XCTAssertEqual(talkFailWhy(fail), "這支手機不能用蘿蔔旅行的 AI。手機做得到的照樣改。")
        XCTAssertFalse(talkFailCanRetry(fail))
    }

    /// 題庫用：把真的會送出去的提示詞和行程寫成檔，給 server/eval 用。只有 CI 設了 RADISH_EVAL_OUT 才寫
    func test題庫的提示詞() throws {
        let d: TripDraft = TripDraft(city: "seoul", start: "2027-03-10", days: 5, arrive: .pm, leave: .pm, people: 2)
        let t: Trip = generate(d, defaultSettings())
        let mark: String = "《這一句》"
        let prompt: String = aiPrompt(mark, t, defaultSettings(), [])
        XCTAssertEqual(prompt.components(separatedBy: mark).count, 2, "只有一個地方放他講的話")
        XCTAssertLessThan(prompt.utf8.count, 60_000, "後端一句最多收 60,000 位元組（server/src/money.ts）")
        guard let path = ProcessInfo.processInfo.environment["RADISH_EVAL_OUT"], !path.isEmpty else { return }
        var stops: [[String: Any]] = []
        for x in allItems(t) {
            stops.append([
                "id": x.it.id, "name": x.it.n, "cat": x.it.c.rawValue, "size": x.it.s.rawValue, "day": x.s.day,
                "part": x.s.part.rawValue,
            ])
        }
        let out: [String: Any] = ["mark": mark, "prompt": prompt, "stops": stops]
        let data: Data = try JSONSerialization.data(withJSONObject: out, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: URL(fileURLWithPath: path))
    }
}
