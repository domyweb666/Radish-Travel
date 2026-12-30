// 這趟頁、下一站卡、這一天的路線共用的幾句字（TripLines.swift），加上重排那頁的說明跟實際行為對得起來。
import XCTest

@testable import RadishCore

/// 東京三天，第 2 天三站，來回跑（東、西、東）。mine 是自己加的，不是就當 AI 加的
private func linesTrip(mine: Bool = false) throws -> Trip {
    var d: TripDraft = TripDraft(base: .D, start: "2027-04-13", days: 3, arrive: .am, leave: .eve, people: 2)
    d.setCity(try XCTUnwrap(newCity("東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671)))
    var t: Trip = blankTrip(d)
    let spots: [(n: String, lat: Double, lng: Double, part: Part)] = [
        (n: "淺草寺", lat: 35.7148, lng: 139.7967, part: .am),
        (n: "澀谷天空", lat: 35.6584, lng: 139.7022, part: .pm),
        (n: "上野公園", lat: 35.7156, lng: 139.7745, part: .eve),
    ]
    for x in spots {
        var it: Stop = placedStop(x.n, kr: "", lat: x.lat, lng: x.lng, c: .sight)
        it.id = "tl-" + x.n
        if !mine {
            it.mine = nil
            it.ai = true
        }
        let si: Int = try XCTUnwrap(slotAt(t, 2, x.part))
        t.slots[si].items = [it]
    }
    return t
}

/// 改第 at 站
private func edit(_ t: inout Trip, _ at: Int, _ change: (inout Stop) -> Void) {
    let x: Found = allItems(t)[at]
    change(&t.slots[x.si].items[x.ii])
}

final class TripLinesTests: XCTestCase {
    /* ---------- 幾站是 AI 加的 ---------- */

    func test整趟_都是AI加的就合成一句() throws {
        let t: Trip = try linesTrip()
        XCTAssertEqual(aiStops(t).count, 3)
        XCTAssertEqual(uncheckedLine(t), "這趟有 3 站是 AI 加的，營業時間還沒核對，要自己查。")
    }

    func test整趟_沒有AI加的不寫() throws {
        let t: Trip = try linesTrip(mine: true)
        XCTAssertTrue(aiStops(t).isEmpty)
        XCTAssertNil(uncheckedLine(t))
    }

    func test整趟_去過的還是AI加的_兩個數字分開寫() throws {
        var t: Trip = try linesTrip()
        edit(&t, 0) { (it: inout Stop) in it.status = .pulled }
        XCTAssertEqual(uncheckedLine(t), "這趟有 3 站是 AI 加的。2 站的營業時間還沒核對，要自己查。")
        edit(&t, 1) { (it: inout Stop) in it.status = .pulled }
        XCTAssertEqual(uncheckedLine(t), "這趟有 3 站是 AI 加的。第 2 天「上野公園」的營業時間還沒核對，要自己查。")
        edit(&t, 2) { (it: inout Stop) in it.status = .pulled }
        XCTAssertEqual(uncheckedLine(t), "這趟有 3 站是 AI 加的。")
    }

    func test整趟_只有一站寫出是哪一站() throws {
        var t: Trip = try linesTrip(mine: true)
        edit(&t, 1) { (it: inout Stop) in
            it.mine = nil
            it.ai = true
        }
        XCTAssertEqual(uncheckedLine(t), "第 2 天「澀谷天空」是 AI 加的，營業時間還沒核對，要自己查。")
        edit(&t, 1) { (it: inout Stop) in it.ai = nil }
        XCTAssertEqual(uncheckedLine(t), "第 2 天「澀谷天空」的營業時間還沒核對，要自己查。")
    }

    /* ---------- 下一站卡 ---------- */

    func test下一站卡_AI加的跟別的地方同一句() throws {
        var it: Stop = allItems(try linesTrip())[0].it
        XCTAssertEqual(stopFromText(it, ai: aiTag(it)), "AI 加的・未核對")
        it.a = .A
        XCTAssertEqual(stopFromText(it, ai: aiTag(it)), "\(areaOf(it))・AI 加的・未核對")
        it.ai = nil
        XCTAssertEqual(stopFromText(it, ai: aiTag(it)), areaOf(it))
        let own: Stop = allItems(try linesTrip(mine: true))[0].it
        XCTAssertEqual(stopFromText(own, ai: aiTag(own)), "自己加的")
    }

    /* ---------- 路上大約幾分鐘 ---------- */

    func test沒填住的地方_清單和地圖講同一件事() throws {
        var t: Trip = try linesTrip()
        let st: Settings = defaultSettings()
        XCTAssertTrue(stayMissing(t))
        let legs: [Leg?] = dayLegs(t, st, 2)
        XCTAssertEqual(legs.count, 4)
        let total: Int = legs.compactMap { (l: Leg?) -> Leg? in l }.reduce(0) { (sum: Int, l: Leg) -> Int in sum + l.min }
        XCTAssertGreaterThan(total, 0)
        XCTAssertEqual(
            routeTotalText(roadLegs(t, st, 2), pack: false, noStay: true), "2 段・路上大約 \(total) 分鐘（估）。還沒填住的地方，來回沒算")
        XCTAssertEqual(
            dayTotalText(stops: 3, legs: 2, total: total, unknown: 0, noStay: true),
            "3 站・路上大約 \(total) 分鐘（估）。還沒填住的地方，來回沒算")

        // 填了但查不到位置：維持距離不明
        t.stayName = "某飯店"
        XCTAssertFalse(stayMissing(t))
        XCTAssertEqual(
            routeTotalText(roadLegs(t, st, 2), pack: false, noStay: false),
            "4 段・路上大約 \(total) 分鐘（估）。有 2 段距離不明，沒算進去")
        XCTAssertEqual(
            dayTotalText(stops: 3, legs: 4, total: total, unknown: 2, noStay: false),
            "3 站・路上大約 \(total) 分鐘（估），有 2 段不知道多遠")

        // 位置也有了：全部算進去，什麼都不補
        t.stayName = nil
        t.staySpot = StaySpot(name: "某飯店", kr: "", lat: 35.6909, lng: 139.7003)
        XCTAssertFalse(stayMissing(t))
        XCTAssertTrue(routeTotalText(roadLegs(t, st, 2), pack: false, noStay: false).hasSuffix("分鐘（估）"))
    }

    func test只有一站_一段都算不出來() {
        XCTAssertNil(dayTotalText(stops: 0, legs: 0, total: 0, unknown: 0, noStay: true))
        XCTAssertEqual(dayTotalText(stops: 1, legs: 0, total: 0, unknown: 0, noStay: true), "1 站。還沒填住的地方，來回沒算")
        XCTAssertEqual(routeTotalText([RoadLeg(), RoadLeg()], pack: false, noStay: true), "還沒填住的地方，來回沒算")
        XCTAssertEqual(routeTotalText([RoadLeg(), RoadLeg()], pack: false, noStay: false), "路上多遠還不知道，到時查地圖")
        XCTAssertEqual(
            dayTotalText(stops: 1, legs: 2, total: 0, unknown: 2, noStay: false), "1 站・路上多遠都不知道，到時查地圖")
    }

    /// 2026-12-30：當天來回、沒寫住哪的不叫他填住處（清單、地圖那一行都不接那句）
    func test當天來回沒寫住哪_不講還沒填住的地方() throws {
        var t: Trip = try linesTrip()
        XCTAssertFalse(oneDayNoStay(t), "三天的照舊")
        t.days = 1
        XCTAssertTrue(oneDayNoStay(t))
        t.stayName = "某飯店"
        XCTAssertFalse(oneDayNoStay(t), "寫了住哪就照一般的講")
        XCTAssertEqual(dayTotalText(stops: 1, legs: 0, total: 0, unknown: 0, noStay: true, quiet: true), "1 站")
        XCTAssertEqual(
            dayTotalText(stops: 3, legs: 2, total: 40, unknown: 0, noStay: true, quiet: true)?.contains("還沒填"), false)
        let none: DayEnds = DayEnds(start: nil, end: nil, startMissing: true, endMissing: true)
        XCTAssertEqual(routeTotalText([RoadLeg(), RoadLeg()], pack: false, ends: none, quiet: true), "")
        XCTAssertEqual(routeTotalText([RoadLeg(), RoadLeg()], pack: false, ends: none), "還沒填住的地方，來回沒算")
        let legs: [RoadLeg] = [RoadLeg(), RoadLeg(), RoadLeg()]
        XCTAssertEqual(routeTotalText(legs, pack: false, ends: none, quiet: true), "路上多遠還不知道，到時查地圖")
    }

    func test首爾一定知道住哪一帶() {
        let t: Trip = blankTrip(TripDraft(base: .C, start: "2027-03-18", days: 4, arrive: .am, leave: .pm, people: 2))
        XCTAssertFalse(stayMissing(t))
    }

    /* ---------- 當地名 ---------- */

    func test當地名跟站名一樣就不再寫一次() {
        XCTAssertNil(otherName("築地場外市場", than: "築地場外市場"))
        XCTAssertNil(otherName(" 築地 場外市場　", than: "築地場外市場"))
        XCTAssertNil(otherName("TOKYO tower", than: "Tokyo Tower"))
        XCTAssertNil(otherName("", than: "築地場外市場"))
        XCTAssertNil(otherName(nil, than: "築地場外市場"))
        XCTAssertEqual(otherName("浅草寺", than: "淺草寺"), "浅草寺")
    }

    /* ---------- 重排這一天的說明 ---------- */

    /// 別的城市用手機排：自己加的會換時段，鎖住和訂好的不動；請 AI 排的時候自己加的不動
    func test用手機排_說明跟實際行為一樣() throws {
        let t: Trip = try linesTrip(mine: true)
        var d: AppState = AppState()
        d.trip = t
        _ = replanDay(&d, 2, nil)
        let next: Trip = try XCTUnwrap(d.trip)
        func parts(_ x: Trip) -> [String: Part] {
            var out: [String: Part] = [:]
            for f in dayStops(x, 2) { out[f.it.id] = f.s.part }
            return out
        }
        XCTAssertNotEqual(parts(next), parts(t), "自己加的站會換時段")
        XCTAssertEqual(Set<String>(parts(next).keys), Set<String>(parts(t).keys), "只換順序，站沒有增減")
        XCTAssertEqual(dayHeldAI(t, 2, [:]).count, 3, "請 AI 排，自己加的都不動")

        var locked: Trip = t
        edit(&locked, 0) { (it: inout Stop) in it.lock = true }
        let ids: [String] = dayStops(locked, 2).map { (x: Found) -> String in x.it.id }
        XCTAssertEqual(dayHeld(locked, 2, [bookKey(ids[1]): true]), Set<String>(ids.prefix(2)), "鎖住、訂好的不動")

        XCTAssertTrue(DAY_ASK_WHEN.contains("AI 都不會動"))
        XCTAssertEqual(dayPhoneNote(pack: false)?.contains("自己加的站也可能換時段"), true)
        XCTAssertNil(dayPhoneNote(pack: true), "首爾用手機排，自己加的也不動")
    }
}
