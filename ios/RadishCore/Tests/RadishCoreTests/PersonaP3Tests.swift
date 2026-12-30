// 客群模擬的卡點（2026-12-29）P3：換過住處的每天頭尾、自己開車、同一段路大家寫一樣、第 1 天從機場過來。
import Foundation
import XCTest

@testable import RadishCore

/// 京都五天，住京都，第 3 天晚上起住大阪。第 2、3、4 天上午各一站在京都
private func kyotoTrip(_ osaka: TripStay?) throws -> Trip {
    var d: TripDraft = TripDraft(start: "2027-04-01", days: 5, arrive: .am, leave: .eve, people: 2)
    d.setCity(try XCTUnwrap(newCity("京都", cc: "JP", country: "日本", lat: 35.0116, lng: 135.7681)))
    d.stayName = "京都那間"
    d.staySpot = StaySpot(name: "京都那間", kr: "", lat: 35.0035, lng: 135.7590)
    if let osaka { d.stays = [osaka] }
    var t: Trip = blankTrip(d)
    for day in 2...4 {
        var it: Stop = placedStop("站\(day)", kr: "", lat: 34.9671, lng: 135.7727, c: .sight)
        it.id = "k\(day)"
        let si: Int = try XCTUnwrap(slotAt(t, day, .am))
        t.slots[si].items = [it]
    }
    return t
}

private let osakaStay: TripStay = TripStay(
    from: 3, name: "大阪那間", spot: StaySpot(name: "大阪那間", kr: "", lat: 34.6659, lng: 135.5011))

final class PersonaP3Tests: XCTestCase {
    /* ---------- 換過住處 ---------- */

    func test換住處那天_早上從舊的出發晚上回新的() throws {
        let st: Settings = defaultSettings()
        let t: Trip = try kyotoTrip(osakaStay)
        func minutes(_ day: Int) throws -> [Int] {
            return try dayLegs(t, st, day).map { (l: Leg?) -> Int in try XCTUnwrap(l).min }
        }
        let before: [Int] = try minutes(2)
        let moving: [Int] = try minutes(3)
        let after: [Int] = try minutes(4)
        XCTAssertEqual(before[0], before[1])
        XCTAssertEqual(moving[0], before[0], "早上還在京都")
        XCTAssertGreaterThan(moving[1], before[1] + 20, "晚上回大阪")
        XCTAssertEqual(after[0], moving[1], "隔天從大阪出發")
        XCTAssertTrue(stayMoves(t, 3))
        XCTAssertFalse(stayMoves(t, 4))
        XCTAssertEqual(homePlace(t, 3, .start)?.name, "京都那間")
        XCTAssertEqual(homePlace(t, 3, .end)?.name, "大阪那間")
    }

    func test換過去的那間沒查到位置_那一段距離不明() throws {
        let t: Trip = try kyotoTrip(TripStay(from: 3, name: "大阪那間", spot: nil))
        let legs: [Leg?] = dayLegs(t, defaultSettings(), 3)
        XCTAssertNotNil(legs[0])
        XCTAssertNil(legs[1], "不能拿京都那間冒充")
        let ends: DayEnds = dayEnds(defaultSettings(), t, 3)
        XCTAssertFalse(ends.endMissing, "有填名字，不講成還沒填")
    }

    func test送給AI看路線_第二間的名字和位置不出去() throws {
        let t: Trip = try kyotoTrip(osakaStay)
        let text: String = routePrompt(t, defaultSettings(), 3)
        XCTAssertFalse(text.contains("大阪那間"))
        XCTAssertTrue(text.contains("今晚換住的地方"))
        XCTAssertNil(homeSpotAt(defaultSettings(), tripForRoute(t, defaultSettings()), 3, .end))
    }

    func test住處改了_AI寫的從住處過來只清掉受影響的那幾天() throws {
        let old: Trip = try kyotoTrip(nil)
        var t: Trip = old
        for si in t.slots.indices {
            for ii in t.slots[si].items.indices {
                t.slots[si].items[ii].go = "地鐵 20 分鐘（估）"
                t.slots[si].items[ii].goFrom = WHOLE_GO_HOME
            }
        }
        t.stays = [osakaStay]
        clearHomeGo(&t, from: old)
        XCTAssertNotNil(findItem(t, "k3")?.it.go, "第 3 天早上還是從京都出發")
        XCTAssertNil(findItem(t, "k4")?.it.go)
    }

    /* ---------- 自己開車、同一段路寫一樣 ---------- */

    func test自己開車_手機估的寫開車() throws {
        var t: Trip = try kyotoTrip(osakaStay)
        t.drive = true
        for l in dayLegs(t, defaultSettings(), 3) { XCTAssertEqual(l?.mode, LEG_DRIVE) }
        XCTAssertEqual(goMode("開車約 20 分鐘"), LEG_DRIVE)
    }

    func test一站頁跟清單寫同一個方式和分鐘() throws {
        var t: Trip = try kyotoTrip(nil)
        t.drive = true
        let x: Found = try XCTUnwrap(dayStops(t, 2).first)
        t.slots[x.si].items[x.ii].go = "開車約 20 分鐘（估）"
        t.slots[x.si].items[x.ii].goFrom = WHOLE_GO_HOME
        let found: Found = try XCTUnwrap(dayStops(t, 2).first)
        XCTAssertEqual(stopWays(t, defaultSettings(), found).first?.line, "從住的地方・開車約 20 分鐘（AI 估）")
        XCTAssertEqual(roadLegs(t, defaultSettings(), 2)[0].min, 20)
        // 排好之後才改成自己開車：AI 寫的地鐵不算數
        t.slots[x.si].items[x.ii].go = "地鐵 20 分鐘（估）"
        XCTAssertNil(roadLegs(t, defaultSettings(), 2)[0].go)
    }

    /* ---------- 第 1 天 ---------- */

    func test第一天第一段先到住的地方() {
        XCTAssertEqual(homeGoText("從住的地方走路 5 分鐘（估）", day: 1), "先到住的地方，再過去・走路 5 分鐘（AI 估）")
        XCTAssertEqual(homeGoText("走路 5 分鐘（估）", day: 2), "從住的地方・走路 5 分鐘（AI 估）")
    }

    func test凌晨到首爾住弘大_講得到N6002() throws {
        var t: Trip = generate(
            TripDraft(city: "seoul", base: .D, start: "2027-01-22", days: 4, arrive: .am, leave: .eve, people: 2),
            defaultSettings())
        let top: String = try XCTUnwrap(landingHint(t, defaultSettings(), 1, hour: LAST_NIGHT_UNTIL)?.tops.first)
        XCTAssertTrue(top.contains("N6002"), top)
        XCTAssertNil(landingHint(t, defaultSettings(), 1, hour: 26), "上午到的，到了半夜早就在市區了")
        // 下午到、一站都沒按去過了：晚上還講，過了半夜換成回住的地方
        var noon: Trip = t
        noon.arrive = .pm
        XCTAssertNotNil(landingHint(noon, defaultSettings(), 1, hour: 23))
        XCTAssertNil(landingHint(noon, defaultSettings(), 1, hour: 24))
        // 晚上到、過了半夜才落地：還算第 1 天，照樣講
        var late: Trip = t
        late.arrive = .eve
        let night: String = try XCTUnwrap(landingHint(late, defaultSettings(), 1, hour: 26)?.tops.first)
        XCTAssertTrue(night.contains("N6002"), night)
        XCTAssertFalse(top.contains("N6701"), "只留到弘大的那條：\(top)")
        XCTAssertNotNil(landingHint(t, defaultSettings(), 1, hour: 10))
        XCTAssertNil(landingHint(t, defaultSettings(), 2, hour: 10))
        let x: Found = try XCTUnwrap(dayStops(t, 1).first)
        t.slots[x.si].items[x.ii].status = .pulled
        XCTAssertNil(landingHint(t, defaultSettings(), 1, hour: 14), "去過一站就收掉")
    }

    func test其他城市不編怎麼從機場過去() throws {
        // 沒有資料的城市不放那張「沒有資料請自己查」的卡，今日頁照平常放回住的地方（2026-12-30）
        XCTAssertNil(landingHint(try kyotoTrip(nil), defaultSettings(), 1, hour: 10))
        // 自己開車的那句有用，照舊放
        var drive: Trip = try kyotoTrip(nil)
        drive.drive = true
        XCTAssertEqual(landingHint(drive, defaultSettings(), 1, hour: 10), LandingHint(tops: [LANDING_DRIVE], lines: []))
    }
}
