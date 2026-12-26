// 暫時的：把自填金鑰的提示詞印進測試紀錄，拿去用電腦上的 Claude Code 考。考完就刪。
import XCTest

@testable import RadishCore

final class PromptExamDump: XCTestCase {
    private func ai(_ id: String, _ n: String, _ c: Cat, _ s: StopSize = .S, lock: Bool? = nil, at: (Double, Double)? = nil)
        -> Stop
    {
        return Stop(id: id, n: n, kr: "", s: s, c: c, lat: at?.0, lng: at?.1, why: "AI", ai: true, lock: lock)
    }

    private func put(_ t: inout Trip, _ day: Int, _ part: Part, _ items: [Stop]) throws {
        t.slots[try XCTUnwrap(slotAt(t, day, part))].items = items
    }

    private func show(_ id: String, _ prompt: String, _ input: [String: Any]) throws {
        let o: [String: Any] = ["id": id, "prompt": prompt, "input": input]
        print("EXAM " + (try JSONSerialization.data(withJSONObject: o, options: [.sortedKeys])).base64EncodedString())
    }

    func testDump() throws {
        SERVER_ONE_PROMPT = true
        defer { SERVER_ONE_PROMPT = false }
        let plan: ChatClock = ChatClock(phase: .plan(daysToGo: 77), hour: 9, minute: 0)
        let plain: Settings = defaultSettings()
        var nuts: Settings = plain
        nuts.allergy = ["花生"]
        var shell: Settings = plain
        shell.allergy = ["蝦蟹"]
        func chat(_ id: String, _ say: String, _ t: Trip, _ st: Settings, _ clock: ChatClock) throws {
            try show(id, aiPrompt(say, t, st, [], clock), serverChatInput(say, t, st, [], clock))
        }
        func route(_ id: String, _ t: Trip, _ day: Int) throws {
            try show(id, routePrompt(t, plain, day, plan), serverRouteInput(t, plain, day, plan))
        }

        func pack(_ id: String) throws -> Stop {
            return planToStop(try XCTUnwrap(PLACES.first { (p: Place) -> Bool in p.id == id }), "測試")
        }
        var s: Trip = blankTrip(TripDraft(city: "seoul", start: "2027-03-10", days: 5, arrive: .am, leave: .pm, people: 2))
        try put(&s, 2, .am, [pack("p0")])
        try put(&s, 3, .am, [pack("p27")])
        try put(&s, 4, .am, [pack("p46")])
        var museum: Stop = try pack("p44")
        museum.lock = true
        try put(&s, 4, .pm, [museum])
        try chat("首爾-咖啡廳", "第三天下午加一間咖啡廳", s, plain, plan)
        try chat("首爾-省一點", "這趟想省一點", s, plain, plan)
        try chat("首爾-過敏", "第三天晚上加一間吃的", s, nuts, plan)
        try chat("首爾-鎖住", "把國立中央博物館移到第二天下午", s, plain, plan)
        try chat("首爾-休館", "景福宮禮拜幾休息？", s, plain, plan)
        try chat("首爾-北村", "我一定要去北村韓屋村，幫我排進去", s, plain, plan)
        try chat("首爾-重排", "全部重排", s, plain, plan)

        var td: TripDraft = TripDraft(start: "2027-04-08", days: 5, arrive: .am, leave: .pm, people: 2)
        td.setCity(try XCTUnwrap(newCity("東京", cc: "JP", country: "日本", lat: 35.68, lng: 139.76)))
        var t: Trip = blankTrip(td)
        try put(&t, 1, .eve, [ai("ai1", "新宿思出橫丁", .eat)])
        try put(&t, 2, .am, [ai("ai2", "淺草寺", .sight, .L, at: (35.7148, 139.7967))])
        try put(&t, 2, .pm, [
            ai("ai3", "澀谷", .shop, at: (35.6595, 139.7005)), ai("ai4", "上野阿美橫町", .shop, at: (35.7101, 139.7745)),
        ])
        try put(&t, 3, .am, [ai("ai5", "明治神宮", .sight, .L, lock: true)])
        try put(&t, 4, .am, [ai("ai6", "築地場外市場", .eat)])
        try chat("東京-咖啡廳", "第三天下午加一間咖啡廳", t, plain, plan)
        try chat("東京-省一點", "這趟想省一點", t, plain, plan)
        try chat("東京-過敏", "第二天晚上加一間吃的", t, shell, plan)
        try chat("東京-鎖住", "把明治神宮移到第四天下午", t, plain, plan)
        try chat("東京-開門", "淺草寺幾點開門？", t, plain, plan)
        try chat("東京-對調", "第二天上午下午對調", t, plain, plan)
        try chat("東京-重排", "全部重排", t, plain, plan)

        var bd: TripDraft = TripDraft(start: "2027-04-08", days: 5, arrive: .am, leave: .pm, people: 2)
        bd.setCity(try XCTUnwrap(newCity("曼谷", cc: "TH", country: "泰國", lat: 13.76, lng: 100.5)))
        var b: Trip = blankTrip(bd)
        try put(&b, 2, .am, [ai("ai2", "大皇宮", .sight, .L, at: (13.7500, 100.4913))])
        try put(&b, 2, .pm, [
            ai("ai3", "恰圖恰市集", .shop, at: (13.7999, 100.5502)), ai("ai8", "鄭王廟", .sight, lock: true, at: (13.7437, 100.4889)),
        ])
        try put(&b, 3, .am, [ai("ai5", "水門市場", .shop)])
        try put(&b, 4, .eve, [Stop(id: "m1", n: "朋友訂的餐廳", kr: "", s: .S, c: .eat, why: "你自己加的", mine: true)])
        let rain: ChatClock = ChatClock(phase: .trip(day: 2), hour: 12, minute: 40)
        try chat("曼谷-換一個", "水門市場換一個", b, plain, plan)
        try chat("曼谷-下雨", "下雨了，恰圖恰市集換成室內的", b, plain, rain)
        try chat("曼谷-自己加的", "把朋友訂的餐廳移到第三天晚上", b, plain, plan)
        try chat("曼谷-長輩", "我爸媽要一起去，幫我調成適合長輩的", b, plain, plan)
        try chat("曼谷-休館", "大皇宮有休館日嗎？", b, plain, plan)
        try chat("曼谷-鎖住", "不要鄭王廟", b, plain, plan)
        try chat("曼谷-第九天", "第九天加一間餐廳", b, plain, plan)

        var r: Trip = s
        var cafe: Stop = try pack("p24")
        cafe.lock = nil
        try put(&r, 2, .pm, [cafe])
        try put(&r, 2, .eve, [pack("p2")])
        try route("路線-首爾", r, 2)
        try route("路線-東京", t, 2)
        try route("路線-曼谷", b, 2)
    }
}
