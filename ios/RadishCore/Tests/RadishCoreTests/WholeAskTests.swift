// 「幫我排」這句話怎麼認、排整趟畫面上的字、AI 重排收進下次再來的原因（WholeAsk.swift、ReplanDay.swift 的 settleReplan）。
import Foundation
import XCTest

@testable import RadishCore

final class WholeAskTests: XCTestCase {
    /* ---------- 聊天裡那句 ---------- */

    func test幫我排這一類的認得() {
        let yes: [String] = [
            "幫我排", "幫我排行程", "請幫我排行程！", "幫我排一下", "麻煩幫我排這趟", "幫我排整趟行程",
            "幫我安排行程", "幫我排好了", "幫我把行程排好", " 幫我排 。",
        ]
        for s in yes {
            XCTAssertEqual(talkWantsPlan(s), WholeAsk(note: ""), s)
        }
    }

    func test只說重排也算_跟原本認重排的同一套() {
        for s in ["重排", "整趟重排一次", "幫我重新排", "照新的設定重排"] {
            XCTAssertTrue(talkWantsRegen(s), s)
            XCTAssertEqual(talkWantsPlan(s), WholeAsk(note: ""), s)
        }
    }

    func test逗號後面那一句當成附的話() {
        XCTAssertEqual(talkWantsPlan("重排，這次不要那麼趕"), WholeAsk(note: "這次不要那麼趕"))
        XCTAssertEqual(talkWantsPlan("幫我排,想多逛市場"), WholeAsk(note: "想多逛市場"))
        XCTAssertEqual(talkWantsPlan("幫我排行程。媽媽不吃牛"), WholeAsk(note: "媽媽不吃牛"))
        // 附的話太長就截
        let long: String = String(repeating: "多", count: WHOLE_NOTE_MAX + 50)
        XCTAssertEqual(talkWantsPlan("重排，" + long)?.note.count, WHOLE_NOTE_MAX)
    }

    func test一般的句子和問句不算() {
        let no: [String] = [
            "", "   ", "幫我排第 2 天", "幫我排一間咖啡廳", "幫我排景福宮在上午", "可以幫我排嗎", "幫我排行程要多久？",
            "怎麼重排", "不要重排", "第 3 天重排", "這天太滿", "接下來去哪", "重排，會不會很久？", "幫我排，可以嗎",
            "這趟想輕鬆一點，幫我排", "幫我看一下行程", "排", "行程",
        ]
        for s in no {
            XCTAssertNil(talkWantsPlan(s), s)
        }
    }

    /* ---------- 畫面上的字 ---------- */

    func test等了幾秒() {
        XCTAssertEqual(wholeWaitedText(0), "已經等了 0 秒")
        XCTAssertEqual(wholeWaitedText(42), "已經等了 42 秒")
        XCTAssertEqual(wholeWaitedText(-3), "已經等了 0 秒")
    }

    func test排不進去的那一塊_AI說的加手機拿掉的_不重複() {
        var notes: WholeNotes = WholeNotes()
        XCTAssertTrue(wholeLeftLines(notes).isEmpty)
        XCTAssertNil(wholeFixedLine(notes))
        notes.left = ["太宰府：1/2、1/3 人太多", ""]
        notes.cut = ["「機場拉麵」：第 5 天晚上在路上，沒有排。", "太宰府：1/2、1/3 人太多"]
        notes.fixed = ["第 2 天下午超過 3 站，「櫛田神社」移到晚上", "「天神地下街」排了兩次，留第一次"]
        XCTAssertEqual(wholeLeftLines(notes), ["太宰府：1/2、1/3 人太多", "「機場拉麵」：第 5 天晚上在路上，沒有排。"])
        let mark: String = wholeNotesMark(notes)
        XCTAssertEqual(wholeNotesMark(notes), mark)
        var more: WholeNotes = notes
        more.warn.append("多一條")
        XCTAssertNotEqual(wholeNotesMark(more), mark, "內容變了要再打開")
        XCTAssertEqual(
            wholeFixedLine(notes), "手機幫你調過：第 2 天下午超過 3 站，「櫛田神社」移到晚上；「天神地下街」排了兩次，留第一次")
    }

    func test註記存得進行程_讀得回來() throws {
        var trip: Trip = blankTrip(TripDraft(start: "2027-03-18", days: 2, arrive: .am, leave: .pm, people: 2))
        trip.planNotes = WholeNotes(reply: "排好了", warn: ["週一美術館休"], left: ["直島"], cut: [], fixed: [], noSpot: [])
        let data: Data = try JSONEncoder().encode(trip)
        let back: Trip = try JSONDecoder().decode(Trip.self, from: data)
        XCTAssertEqual(back.planNotes?.warn, ["週一美術館休"])
        XCTAssertEqual(back, trip)
        // 舊檔沒有這一欄
        trip.planNotes = nil
        let old: Trip = try JSONDecoder().decode(Trip.self, from: try JSONEncoder().encode(trip))
        XCTAssertNil(old.planNotes)
    }

    func test空的才能按幫我排_回來了不行() {
        var trip: Trip = blankTrip(TripDraft(start: "2027-03-18", days: 2, arrive: .am, leave: .pm, people: 2))
        XCTAssertTrue(wholeStartable(trip, Phase.plan(daysToGo: 3)))
        XCTAssertFalse(wholeStartable(trip, Phase.done))
        XCTAssertEqual(wholeDoneText(trip, redo: false), "排好了，2 天 0 站。")
        let stop: Stop = Stop(id: "x1", n: "自己加的店", kr: "", a: nil, s: .S, c: .eat, mine: true)
        if let si = slotAt(trip, 1, .pm) { trip.slots[si].items.append(stop) }
        XCTAssertFalse(wholeStartable(trip, Phase.plan(daysToGo: 3)))
        XCTAssertEqual(wholeDoneText(trip, redo: true), "重排好了，2 天 1 站。")
    }

    /* ---------- AI 重排：沒排進去的站收進下次再來，原因要對 ---------- */

    func testAI重排沒排的自己加的站_收進下次再來_原因不是到離時間() throws {
        var d: TripDraft = TripDraft(start: "2027-01-02", days: 3, arrive: .am, leave: .pm, people: 2)
        d.setCity(try XCTUnwrap(newCity("福岡", cc: "JP", country: "日本", lat: 33.5902, lng: 130.4017)))
        var old: Trip = blankTrip(d)
        let mine: Stop = Stop(id: "m1", n: "朋友推薦的咖啡", kr: "", a: nil, s: .S, c: .cafe, lat: 33.59, lng: 130.4, mine: true)
        var ai: Stop = Stop(id: "a1", n: "一蘭總本店", kr: "一蘭", a: nil, s: .S, c: .eat, lat: 33.59, lng: 130.4)
        ai.ai = true
        let si: Int = try XCTUnwrap(slotAt(old, 2, .pm))
        old.slots[si].items = [mine, ai]
        var next: Trip = old
        next.slots[si].items = []
        var state: AppState = AppState()
        state.trip = old
        let said: ReplanSaid = settleReplan(&state, old, next, byAI: true)
        // 自己加的收進下次再來；AI 加的被換掉不收
        XCTAssertEqual(state.seeds.map { (s: Seed) -> String in s.n }, ["朋友推薦的咖啡"])
        XCTAssertEqual(state.seeds.first?.why, REPLAN_AI_SEED_WHY)
        XCTAssertTrue(said.lost.contains("「朋友推薦的咖啡」AI 這次沒排，放進下次再來。"), said.lost)
        XCTAssertFalse(said.lost.contains("在路上"), said.lost)
        // 手機規則重排照舊
        var plain: AppState = AppState()
        plain.trip = old
        let before: ReplanSaid = settleReplan(&plain, old, next)
        XCTAssertEqual(plain.seeds.count, 2)
        XCTAssertTrue(before.lost.contains("原本的時段在路上"), before.lost)
    }

    /* ---------- 排整趟要回來的那一段字 ---------- */

    func test從Claude和後端回的那一包拿出字() throws {
        let claude: [String: Any] = [
            "stop_reason": "end_turn", "content": [["type": "text", "text": "{\"reply\":\"好\",\"days\":[]}"]],
        ]
        let a: String = try wholeTextFromClaude(try JSONSerialization.data(withJSONObject: claude, options: []))
        XCTAssertNotNil(readWholePlan(a))
        let cut: [String: Any] = ["stop_reason": "max_tokens", "content": [["type": "text", "text": "{"]]]
        XCTAssertThrowsError(try wholeTextFromClaude(try JSONSerialization.data(withJSONObject: cut, options: [])))
        // 電腦上的轉接程式回 {text}；後端直接回 JSON 物件也讀得到
        let bridge: Data = try JSONSerialization.data(withJSONObject: ["text": "```json\n{\"reply\":\"好\",\"days\":[]}\n```"], options: [])
        XCTAssertEqual(readWholePlan(try wholeTextFromServer(bridge))?.reply, "好")
        let direct: Data = Data("{\"reply\":\"直接回的\",\"days\":[]}".utf8)
        XCTAssertEqual(readWholePlan(try wholeTextFromServer(direct))?.reply, "直接回的")
        XCTAssertThrowsError(try wholeTextFromServer(Data("不是 JSON".utf8)))
    }
}
