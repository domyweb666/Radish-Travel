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
}
