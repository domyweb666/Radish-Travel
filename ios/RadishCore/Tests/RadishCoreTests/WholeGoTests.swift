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
    /// 只有 UI 測試的假 AI 會放長，平常一定是 120 秒
    func test排整趟平常等120秒() {
        XCTAssertEqual(WHOLE_TIMEOUT, 120)
        XCTAssertEqual(wholeTimeout(), WHOLE_TIMEOUT)
    }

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

    /* ---------- 一天的每一段：清單、地圖、改路線、問 AI 同一份 ---------- */

    /// 東京第 2 天：淺草寺 → 澀谷 → 上野公園。澀谷那一站 AI 估了 go
    private func roadTrip(_ go: String) throws -> Trip {
        var t: Trip = try goTrip()
        let spots: [(id: String, lat: Double, lng: Double, part: Part)] = [
            (id: "asakusa", lat: 35.7134, lng: 139.7955, part: .am),
            (id: "shibuya", lat: 35.6601, lng: 139.6995, part: .pm),
            (id: "ueno", lat: 35.7140, lng: 139.7739, part: .eve),
        ]
        for x in spots {
            var it: Stop = placedStop(x.id, kr: "", lat: x.lat, lng: x.lng, c: .shop)
            it.id = x.id
            if x.id == "shibuya" {
                it.go = go
                it.goFrom = "asakusa"
            }
            let si: Int = try XCTUnwrap(slotAt(t, 2, x.part))
            t.slots[si].items = [it]
        }
        return t
    }

    func testAI估的有效_合計用它的_沒填住處頭尾不算() throws {
        let t: Trip = try roadTrip("地鐵約 35 分鐘（估）")
        let st: Settings = defaultSettings()
        let phone: [Leg?] = dayLegs(t, st, 2)
        let roads: [RoadLeg] = roadLegs(t, st, 2)
        XCTAssertEqual(roads.count, 4)
        XCTAssertNotEqual(phone[1]?.min, 35, "手機算的剛好一樣，這條就測不出來")
        XCTAssertNil(roads[0].min)
        XCTAssertEqual(roads[1].min, 35)
        XCTAssertEqual(roads[2].min, phone[2]?.min)
        XCTAssertNil(roads[3].min)
        let total: Int = 35 + (try XCTUnwrap(phone[2])).min
        XCTAssertEqual(roadTotal(roads), total)
        XCTAssertEqual(
            routeTotalText(roads, pack: false, noStay: stayMissing(t)),
            "2 段・路上大約 \(total) 分鐘（估）。還沒填住的地方，來回沒算")
    }

    func test沒填住處_AI寫的從旅館過來不算進去() throws {
        var t: Trip = try roadTrip("地鐵約 35 分鐘（估）")
        let first: Found = try XCTUnwrap(dayStops(t, 2).first)
        t.slots[first.si].items[first.ii].go = "地鐵 20 分鐘（估）"
        t.slots[first.si].items[first.ii].goFrom = WHOLE_GO_HOME
        let st: Settings = defaultSettings()
        XCTAssertNil(roadLegs(t, st, 2)[0].go)
        XCTAssertNil(roadLegs(t, st, 2)[0].min)
        // 填了、查到位置，才用 AI 那句
        t.staySpot = StaySpot(name: "某飯店", kr: "", lat: 35.6909, lng: 139.7003)
        XCTAssertEqual(roadLegs(t, st, 2)[0].min, 20)
        XCTAssertNotNil(roadLegs(t, st, 2)[3].min)
    }

    func test前一站換了_AI讀不出幾分鐘_都照手機算的() throws {
        let st: Settings = defaultSettings()
        var t: Trip = try roadTrip("地鐵約 35 分鐘（估）")
        var seeds: [Seed] = []
        applyOps(&t, &seeds, [Op.swapParts(day: 2, a: .pm, b: .eve)] as [Any], nil, true)
        XCTAssertEqual(dayStops(t, 2).map { (x: Found) -> String in x.it.id }, ["asakusa", "ueno", "shibuya"])
        for (r, l) in zip(roadLegs(t, st, 2), dayLegs(t, st, 2)) {
            XCTAssertNil(r.go)
            XCTAssertEqual(r.min, l?.min)
        }
        // 句子還在、讀不出幾分鐘：照寫那一句，合計用手機算的
        let vague: Trip = try roadTrip("搭地鐵過去")
        XCTAssertEqual(roadLegs(vague, st, 2)[1].go, "搭地鐵過去")
        XCTAssertEqual(roadLegs(vague, st, 2)[1].min, dayLegs(vague, st, 2)[1]?.min)
    }

    func test首爾照班表的不受影響() {
        let st: Settings = defaultSettings()
        let t: Trip = generate(
            TripDraft(base: .C, start: "2026-12-16", days: 4, arrive: .am, leave: .eve, people: 2), st)
        for day in 1...4 {
            let phone: [Leg?] = dayLegs(t, st, day)
            let roads: [RoadLeg] = roadLegs(t, st, day)
            XCTAssertEqual(roads.map { (r: RoadLeg) -> Leg? in r.leg }, phone)
            XCTAssertEqual(roads.map { (r: RoadLeg) -> Int? in r.min }, phone.map { (l: Leg?) -> Int? in l?.min })
            XCTAssertTrue(roads.allSatisfy { (r: RoadLeg) -> Bool in r.go == nil })
            XCTAssertEqual(roadTotal(roads), routeMinutes(t, st, day))
        }
    }

    func test改路線_原本跟清單一樣_省幾分鐘兩邊都照手機算() throws {
        let st: Settings = defaultSettings()
        let t: Trip = try roadTrip("地鐵約 35 分鐘（估）")
        let ops: [Any] = [Op.swapParts(day: 2, a: .pm, b: .eve)]
        guard case .plan(let p) = routeTry(t, st, 2, ops, nil, by: .ai) else { return XCTFail("對調比較省，該拿出來") }
        var after: Trip = t
        var seeds: [Seed] = []
        applyOps(&after, &seeds, ops, nil, true)
        XCTAssertEqual(p.before, roadTotal(roadLegs(t, st, 2)))
        XCTAssertEqual(p.after, roadTotal(roadLegs(after, st, 2)))
        let was: Int = try XCTUnwrap(routeMinutes(t, st, 2))
        let now: Int = try XCTUnwrap(routeMinutes(after, st, 2))
        XCTAssertEqual(p.saved, was - now)
        XCTAssertNotEqual(p.saved, p.before - p.after)
        XCTAssertEqual(
            routeSavingText(p),
            "原本大約 \(p.before) 分鐘（估），裡面有 AI 估的。改前改後都照手機算的比，少 \(p.saved) 分鐘（估）。")
        // 問 AI 改好的那一則：數字跟清單一樣，差多少另外照手機算的講
        XCTAssertEqual(
            dayDeltas(t, after, st),
            [
                "第 2 天：3 站 → 3 站，路上大約 \(p.before) → \(p.after) 分鐘（估），"
                    + "都照手機算的比是少 \(p.saved) 分鐘（估）"
            ])
    }

    func testAI估得很短_改完清單的數字反而變多_就不拿出來() throws {
        let st: Settings = defaultSettings()
        let t: Trip = try roadTrip("地鐵 1 分鐘（估）")
        let ops: [Any] = [Op.swapParts(day: 2, a: .pm, b: .eve)]
        guard case .smooth = routeTry(t, st, 2, ops, nil, by: .ai) else { return XCTFail("清單上會變多，不該說比較省") }
    }
}
