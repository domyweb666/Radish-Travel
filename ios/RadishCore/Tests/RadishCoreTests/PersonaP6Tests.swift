// 客群模擬卡點 19：排整趟等到一半離開 app、斷線，回來用同一個代號接著問（Server.swift 的 waitServerPlan）。
import Foundation
import XCTest

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@testable import RadishCore

final class PersonaP6Tests: XCTestCase {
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
        AI_ENDPOINT = "https://radish-ai.domyweb.org"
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

    private let busy: String = "{\"ok\":false,\"error\":\"busy\"}"
    private let good: String =
        "{\"ok\":true,\"plan\":{\"reply\":\"好\",\"days\":[{\"day\":1,\"pm\":{\"stops\":[{\"n\":\"淺草寺\"}]}}]}}"

    private func makeAsk() -> ServerPlanAsk {
        return ServerPlanAsk(tripId: "k1", requestId: "r-one", input: Data("{\"days\":3}".utf8))
    }

    func test斷線之後後端還在做_用同一個代號等到結果() async throws {
        let dest: AIDest = try XCTUnwrap(aiDestNow())
        let busyBody: Data = Data(busy.utf8)
        let goodBody: Data = Data(good.utf8)
        var ids: [String] = []
        AI_SERVER_SEND = { (_: String, fields: Data) async throws -> (body: Data, status: Int) in
            let parsed: Any = try JSONSerialization.jsonObject(with: fields, options: [])
            let sent: [String: Any] = (parsed as? [String: Any]) ?? [:]
            ids.append((sent["request_id"] as? String) ?? "")
            if ids.count == 1 { throw URLError(.networkConnectionLost) }
            if ids.count < 4 { return (body: busyBody, status: 409) }
            return (body: goodBody, status: 200)
        }
        var naps: [Double] = []
        let got: ServerPlanGot = try await waitServerPlan(makeAsk(), dest, nap: { (secs: Double) in naps.append(secs) })
        XCTAssertEqual(got.plan.stopCount, 1)
        XCTAssertEqual(ids, ["r-one", "r-one", "r-one", "r-one"], "換了代號後端會多算一次")
        XCTAssertEqual(naps, [SERVER_PLAN_DROP_SECS, SERVER_PLAN_POLL_SECS, SERVER_PLAN_POLL_SECS])
    }

    func test等太久和連不上分開講_問的次數夠等到後端放掉位子() {
        // 後端的位子佔 5 分鐘（packages/core 的 HOLD_MS），一把金鑰一分鐘收 20 次
        XCTAssertGreaterThan(SERVER_PLAN_POLL_SECS * Double(SERVER_PLAN_BUSY_MAX), 300)
        XCTAssertLessThan(60 / SERVER_PLAN_POLL_SECS, 20)

        var wait: ServerPlanWait = ServerPlanWait()
        for _ in 0..<SERVER_PLAN_BUSY_MAX {
            XCTAssertEqual(serverPlanNext(&wait, AskError.busy(409)), ServerPlanNext.again(SERVER_PLAN_POLL_SECS))
        }
        XCTAssertEqual(serverPlanNext(&wait, AskError.busy(409)), ServerPlanNext.stop(.still))

        wait = ServerPlanWait()
        for _ in 0..<SERVER_PLAN_DROP_MAX {
            XCTAssertEqual(
                serverPlanNext(&wait, URLError(.notConnectedToInternet)), ServerPlanNext.again(SERVER_PLAN_DROP_SECS))
        }
        XCTAssertEqual(serverPlanNext(&wait, URLError(.notConnectedToInternet)), ServerPlanNext.stop(.lost))
    }

    func test其他的錯不接著問() async throws {
        let dest: AIDest = try XCTUnwrap(aiDestNow())
        var sent: Int = 0
        AI_SERVER_SEND = { (_: String, _: Data) async throws -> (body: Data, status: Int) in
            sent += 1
            return (body: Data("{\"ok\":false,\"error\":\"bad_output\"}".utf8), status: 502)
        }
        do {
            _ = try await waitServerPlan(makeAsk(), dest, nap: { (_: Double) in XCTFail("不該等") })
            XCTFail("要丟錯")
        } catch {
            XCTAssertEqual(error as? AskError, AskError.badReply)
        }
        XCTAssertEqual(sent, 1)
        for e in [AskError.busy(429), AskError.stale, AskError.refused, AskError.destChanged] {
            var wait: ServerPlanWait = ServerPlanWait()
            XCTAssertEqual(serverPlanNext(&wait, e), ServerPlanNext.fail)
        }
        var wait: ServerPlanWait = ServerPlanWait()
        XCTAssertEqual(serverPlanNext(&wait, URLError(.cancelled)), ServerPlanNext.fail)
    }
}
