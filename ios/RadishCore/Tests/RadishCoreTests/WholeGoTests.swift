// AI 寫的「從上一站怎麼來」什麼時候還能顯示、畫面上怎麼寫（WholeGo.swift），
// 還有排好的時候有沒有記下是從哪一站過來的（WholePlanCheck.swift 的 goFrom）。
import Foundation
import XCTest

@testable import RadishCore

private struct GoNotBuilt: Error {}

/// 東京三天：上午到、晚上走。第 2 天三個時段都能排
private func goTrip() throws -> Trip {
    var d: TripDraft = TripDraft(start: "2027-07-10", days: 3, arrive: .am, leave: .eve, people: 2)
    d.setCity(try XCTUnwrap(newCity("東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671)))
    return blankTrip(d)
}

private func goStop(_ n: String, go: String, lat: Double = 35.68, lng: Double = 139.76) -> WholeStop {
    return WholeStop(id: nil, n: n, local: "", c: .sight, s: .S, lat: lat, lng: lng, go: go, tip: "", why: "")
}

/// 第 2 天上午、下午各放哪幾站，排出來的那一趟
private func goBuilt(am: [WholeStop], pm: [WholeStop]) throws -> Trip {
    let days: [WholeDay] = [
        WholeDay(day: 1, parts: [:]),
        WholeDay(day: 2, parts: [.am: WholePart(off: false, stops: am), .pm: WholePart(off: false, stops: pm)]),
    ]
    let out: WholePlanOut = WholePlanOut(reply: "排好了", warn: [], days: days, left: [])
    guard case .ok(let trip, _) = buildWholeTrip(out, try goTrip(), defaultSettings()) else {
        XCTFail("沒排成")
        throw GoNotBuilt()
    }
    return trip
}

final class WholeGoTests: XCTestCase {
    /* ---------- 排好的時候記下從哪一站過來 ---------- */

    func test排好之後每一站記得是從哪一站過來的() throws {
        let trip: Trip = try goBuilt(
            am: [goStop("上野公園", go: "從旅館搭地鐵約 15 分（估）"), goStop("阿美橫町", go: "走路 5 分鐘（估）")],
            pm: [goStop("淺草寺", go: "計程車 10 分鐘（估）")])
        let stops: [Stop] = dayStops(trip, 2).map { (x: Found) -> Stop in x.it }
        XCTAssertEqual(stops.map { (s: Stop) -> String in s.n }, ["上野公園", "阿美橫町", "淺草寺"])
        XCTAssertEqual(stops[0].goFrom, WHOLE_GO_HOME)
        XCTAssertEqual(stops[1].goFrom, stops[0].id)
        XCTAssertEqual(stops[2].goFrom, stops[1].id)
        // 順序沒動：三句都還能顯示
        XCTAssertEqual(stopGoNow(stops[0], prev: nil), "從旅館搭地鐵約 15 分（估）")
        XCTAssertEqual(stopGoNow(stops[1], prev: stops[0].id), "走路 5 分鐘（估）")
        XCTAssertEqual(stopGoNow(stops[2], prev: stops[1].id), "計程車 10 分鐘（估）")
    }

    func test前一站換了_那一句就不顯示() throws {
        var trip: Trip = try goBuilt(
            am: [goStop("上野公園", go: "地鐵 15 分鐘（估）"), goStop("阿美橫町", go: "走路 5 分鐘（估）")],
            pm: [goStop("淺草寺", go: "計程車 10 分鐘（估）")])
        let before: [Stop] = dayStops(trip, 2).map { (x: Found) -> Stop in x.it }
        // 兩站對調：誰的前一站都不是原本那一站了
        XCTAssertNil(stopGoNow(before[1], prev: nil))
        XCTAssertNil(stopGoNow(before[0], prev: before[1].id))
        XCTAssertNil(stopGoNow(before[2], prev: before[0].id))
        // 拿掉第一站：第二站變成那天第一站，它那句是從上野公園過來的，不能留
        let si: Int = try XCTUnwrap(slotAt(trip, 2, .am))
        trip.slots[si].items.removeFirst()
        let after: [Stop] = dayStops(trip, 2).map { (x: Found) -> Stop in x.it }
        XCTAssertEqual(after.map { (s: Stop) -> String in s.n }, ["阿美橫町", "淺草寺"])
        XCTAssertNil(stopGoNow(after[0], prev: nil))
        // 後面那一站的前一站沒變，照樣顯示
        XCTAssertEqual(stopGoNow(after[1], prev: after[0].id), "計程車 10 分鐘（估）")
    }

    func test排的時候就被清掉的_不記從哪一站() throws {
        // 大阪城離東京太遠，手機拿掉；它後面那一站的「怎麼來」跟著清掉
        let trip: Trip = try goBuilt(
            am: [
                goStop("上野公園", go: "地鐵 15 分鐘（估）"),
                goStop("大阪城", go: "走路 5 分（估）", lat: 34.6873, lng: 135.5262),
                goStop("阿美橫町", go: "從大阪城走路 5 分（估）"),
            ],
            pm: [goStop("淺草寺", go: "搭地鐵約 10 分（估）")])
        let stops: [Stop] = dayStops(trip, 2).map { (x: Found) -> Stop in x.it }
        XCTAssertEqual(stops.map { (s: Stop) -> String in s.n }, ["上野公園", "阿美橫町", "淺草寺"])
        XCTAssertNil(stops[1].go)
        XCTAssertNil(stops[1].goFrom)
        XCTAssertNil(stopGoNow(stops[1], prev: stops[0].id))
        XCTAssertEqual(stops[2].goFrom, stops[1].id)
    }

    func test沒有那一句或沒記從哪一站_都不顯示() {
        var it: Stop = Stop(id: "s-1", n: "上野公園", kr: "", s: .S, c: .sight)
        XCTAssertNil(stopGoNow(it, prev: nil))
        // 有那一句、沒記是從哪一站寫的：不猜
        it.go = "走路 5 分鐘（估）"
        XCTAssertNil(stopGoNow(it, prev: nil))
        XCTAssertNil(stopGoNow(it, prev: "s-0"))
        it.goFrom = "s-0"
        XCTAssertEqual(stopGoNow(it, prev: "s-0"), "走路 5 分鐘（估）")
        XCTAssertNil(stopGoNow(it, prev: "s-9"))
        XCTAssertNil(stopGoNow(it, prev: nil))
        // 只有空白的當成沒寫
        it.go = "  "
        XCTAssertNil(stopGoNow(it, prev: "s-0"))
    }

    /* ---------- 畫面上的字 ---------- */

    func test畫面上一律掛AI估_不留原本的估() {
        XCTAssertEqual(goLegText("走路 5 分鐘（估）"), "走路 5 分鐘（AI 估）")
        XCTAssertEqual(goLegText("走路 5 分鐘"), "走路 5 分鐘（AI 估）")
        XCTAssertEqual(goLegText(" 計程車 10 分鐘 (估) "), "計程車 10 分鐘（AI 估）")
        XCTAssertEqual(goLegText("地鐵 20 分鐘（估），再走 5 分鐘（估）。"), "地鐵 20 分鐘，再走 5 分鐘（AI 估）")
    }

    func test那天第一站_AI自己講了從哪裡就不再放前面那幾個字() {
        XCTAssertEqual(goLegText("地鐵 20 分鐘（估）", lead: "從住的地方・"), "從住的地方・地鐵 20 分鐘（AI 估）")
        XCTAssertEqual(goLegText("從住的地方走路 5 分鐘（估）", lead: "從住的地方・"), "從住的地方走路 5 分鐘（AI 估）")
        XCTAssertEqual(goLegText("從旅館搭地鐵約 15 分（估）", lead: "從住的地方・"), "從旅館搭地鐵約 15 分（AI 估）")
    }

    func test讀得出幾分鐘() {
        XCTAssertEqual(goMinutes("地鐵 20 分鐘（估）"), 20)
        XCTAssertEqual(goMinutes("走路約5分"), 5)
        XCTAssertEqual(goMinutes("1 小時 10 分"), 70)
        XCTAssertEqual(goMinutes("火車 2小時（估）"), 120)
        XCTAssertEqual(goMinutes("搭地鐵 15 分，再走 5 分"), 20)
        XCTAssertEqual(goMinutes("走路 10 到 15 分鐘"), 15)
        XCTAssertEqual(goMinutes("3 號線 2 站，約 20 分（估）"), 20)
    }

    func test讀不出幾分鐘的回nil() {
        XCTAssertNil(goMinutes(""))
        XCTAssertNil(goMinutes("就在旁邊，走過去"))
        XCTAssertNil(goMinutes("3 號線 2 站"))
        XCTAssertNil(goMinutes("大約半小時"))
        // 帶小數的不猜
        XCTAssertNil(goMinutes("約 1.5 小時"))
        XCTAssertNil(goMinutes("0 分鐘"))
    }

    func test小圖示照最先寫到的那一種交通() {
        XCTAssertEqual(goMode("從住的地方走路 5 分鐘"), "走路")
        XCTAssertEqual(goMode("步行 5 分"), "走路")
        XCTAssertEqual(goMode("地鐵 20 分鐘，下車走 3 分鐘"), "地鐵")
        XCTAssertEqual(goMode("搭計程車 10 分鐘"), "計程車")
        XCTAssertEqual(goMode("搭公車 15 分"), "公車")
        XCTAssertEqual(goMode("坐機場巴士"), "公車")
        XCTAssertEqual(goMode("搭火車 40 分"), "火車")
        XCTAssertEqual(goMode("坐船過去"), "")
    }
}
