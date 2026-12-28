// 離線地鐵包接進行程：清單和一站頁寫什麼、哪些地方還是照直線估（Plan.swift 的 leg、legRough、dayLegs，StopWay.swift）。
// 路線的數字跟 SubwayNetTests 同一批，重產 subway.json 之後要重對。
import XCTest

@testable import RadishCore

private let legHongdae: GeoPt = GeoPt(lat: 37.5563, lng: 126.9236)
private let legSeongsu: GeoPt = GeoPt(lat: 37.5446, lng: 127.056)
private let legGangnam: GeoPt = GeoPt(lat: 37.498, lng: 127.0276)
private let legYeouido: GeoPt = GeoPt(lat: 37.5285, lng: 126.934)
private let legAirport: GeoPt = GeoPt(lat: 37.4476, lng: 126.4523)

private func legStop(_ name: String, _ pt: GeoPt) throws -> Stop {
    var it: Stop = planToStop(try XCTUnwrap(PLACES.first), "測試")
    it.id = "t-" + name
    it.n = name
    it.lat = pt.lat
    it.lng = pt.lng
    return it
}

/// 住弘大，一天，下午、晚上各放幾站。2026-12-16 是週三
private func legTrip(pm: [Stop], eve: [Stop] = [], start: String = "2026-12-16") -> Trip {
    let slots: [Slot] = [
        Slot(day: 1, part: .am, items: []),
        Slot(day: 1, part: .pm, items: pm),
        Slot(day: 1, part: .eve, items: eve),
    ]
    var t: Trip = Trip(start: start, days: 1, arrive: .am, leave: .eve, people: 2, slots: slots)
    t.base = .D
    return t
}

final class SubwayLegTests: XCTestCase {
    override func tearDown() {
        SubwayGate.open()
        super.tearDown()
    }

    func test搭地鐵的寫線和幾站_總分鐘照班表() throws {
        let l: Leg = try XCTUnwrap(leg(legHongdae, legSeongsu, defaultSettings(), minute: 840, day: .weekday))
        XCTAssertEqual(l.mode, "地鐵")
        XCTAssertEqual(l.min, 35)
        XCTAssertEqual(l.min, l.sub?.total)
        XCTAssertEqual(legText(l), "2 號線 15 站，約 35 分（估）")
        XCTAssertEqual(legBrief(l, " "), "2 號線 15 站，約 35 分（估）")
        XCTAssertTrue(nearbyWayText(l).hasSuffix(" 公里・2 號線 15 站，約 35 分（估）"), nearbyWayText(l))
    }

    func test要轉車的_清單只寫線_整句才寫幾站() throws {
        let l: Leg = try XCTUnwrap(leg(legGangnam, legYeouido, defaultSettings(), minute: 840, day: .weekday))
        XCTAssertEqual(legBrief(l), "9 號線快車轉 5 號線，約 45 分（估）")
        XCTAssertTrue(legText(l).contains(" 站，轉 5 號線 "), legText(l))
    }

    func test計程車和直線估的不查班表() throws {
        var st: Settings = defaultSettings()
        let rough: Leg = try XCTUnwrap(legRough(legHongdae, legSeongsu, st))
        XCTAssertNil(rough.sub)
        XCTAssertEqual(rough.mode, "地鐵或公車")
        XCTAssertTrue(legText(rough).hasPrefix("地鐵或公車・約 "), legText(rough))
        st.move = .taxi
        let taxi: Leg = try XCTUnwrap(leg(legHongdae, legSeongsu, st))
        XCTAssertEqual(taxi.mode, "計程車")
        XCTAssertNil(taxi.sub)
    }

    /// 明洞到現代美術館搭地鐵和走路剛好都是 29 分。以前當成不用搭，退回直線估的 16 分，
    /// 比更遠一點的景福宮（31 分）少一半
    func test跟走路一樣久_照班表寫_不退回直線估() throws {
        let home: GeoPt = GeoPt(try XCTUnwrap(HOTEL[.C]))
        let st: Settings = defaultSettings()
        func way(_ id: String) throws -> Leg {
            let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.id == id })
            return try XCTUnwrap(leg(home, GeoPt(p), st, minute: 600, day: .weekday))
        }
        XCTAssertEqual(legText(try way("p1")), "3 號線 2 站，約 29 分（估）")
        XCTAssertEqual(legText(try way("p0")), "3 號線 3 站，約 31 分（估）")
    }

    /// 開 app 時班表還沒讀好：先照直線，不等它。讀好了才換
    func test班表還沒讀好先照直線估() throws {
        let st: Settings = defaultSettings()
        SubwayGate.hold()
        XCTAssertNil(try XCTUnwrap(leg(legHongdae, legSeongsu, st)).sub)
        subwayWarm(legTrip(pm: [try legStop("聖水", legSeongsu)]), st)
        subwayWarm(nil, st)
        XCTAssertNil(SubwayGate.net, "先算好不等於打開")
        SubwayGate.open()
        XCTAssertNotNil(try XCTUnwrap(leg(legHongdae, legSeongsu, st)).sub)
    }

    /// 花費、給 AI 看的、重排時比的分鐘：班表讀好了沒都一樣
    func test排行程和花費不受班表影響() throws {
        let st: Settings = defaultSettings()
        let t: Trip = legTrip(pm: [try legStop("聖水", legSeongsu)], eve: [try legStop("江南", legGangnam)])
        let open: (Double, String, Int?) = (cost(t, st).total, routePrompt(t, st, 1), routeMinutes(t, st, 1, rough: true))
        SubwayGate.hold()
        XCTAssertEqual(cost(t, st).total, open.0)
        XCTAssertEqual(routePrompt(t, st, 1), open.1)
        XCTAssertEqual(routeMinutes(t, st, 1), open.2, "沒有班表時兩種算法一樣")
    }

    func test班表照那一天_沒選出發日照平日() throws {
        let st: Settings = defaultSettings()
        let stops: [Stop] = [try legStop("聖水", legSeongsu)]
        let wed: SubwayRoute = try XCTUnwrap(dayLegs(legTrip(pm: stops), st, 1)[0]?.sub)
        XCTAssertEqual(wed.day, .weekday)
        XCTAssertFalse(wed.dayGuessed)
        let sat: SubwayRoute = try XCTUnwrap(dayLegs(legTrip(pm: stops, start: "2026-12-19"), st, 1)[0]?.sub)
        XCTAssertEqual(sat.day, .saturday)
        let none: Trip = legTrip(pm: stops, start: "")
        XCTAssertTrue(try XCTUnwrap(dayLegs(none, st, 1)[0]?.sub).dayGuessed)
        let way: StopWay = try XCTUnwrap(stopWays(none, st, dayStops(none, 1)[0]).first)
        XCTAssertEqual(way.steps.last, GUESSED_DAY_TIP)
    }

    /* ---------- 一站頁 ---------- */

    func test一站頁_末班只有晚上和回住處才寫() throws {
        let st: Settings = defaultSettings()
        let t: Trip = legTrip(pm: [try legStop("聖水", legSeongsu)], eve: [try legStop("江南", legGangnam)])
        let all: [Found] = dayStops(t, 1)
        let noon: [StopWay] = stopWays(t, st, all[0])
        XCTAssertEqual(noon.count, 1, "不是最後一站，不寫回住處")
        XCTAssertEqual(noon[0].line, "先到住的地方，再過去・2 號線 15 站，約 35 分（估）", "第 1 天人還沒到飯店")
        XCTAssertEqual(noon[0].tips, [])
        XCTAssertTrue(noon[0].steps[0].hasPrefix("走到"), noon[0].steps[0])
        XCTAssertTrue(noon[0].steps[0].hasSuffix("（估）"), noon[0].steps[0])
        XCTAssertTrue(noon[0].steps[1].hasPrefix("搭 2 號線，往"), noon[0].steps[1])

        let night: [StopWay] = stopWays(t, st, all[1])
        XCTAssertEqual(night.map { (w: StopWay) -> Bool in w.home }, [false, true])
        XCTAssertTrue(night[0].line.hasPrefix("從聖水・"), night[0].line)
        XCTAssertTrue(night[1].line.hasPrefix("回住的地方・"), night[1].line)
        for w in night {
            XCTAssertTrue(w.tips.first?.hasPrefix(w.home ? "回去的末班大概" : "末班大概") == true, "\(w)")
            XCTAssertTrue(w.tips.first?.hasSuffix("（平日班表），出發前再查一次。") == true, "\(w)")
        }
    }

    func test一站頁_機場那段提醒多抓時間() throws {
        let st: Settings = defaultSettings()
        let t: Trip = legTrip(pm: [try legStop("機場", legAirport)])
        let ways: [StopWay] = stopWays(t, st, dayStops(t, 1)[0])
        XCTAssertEqual(ways.count, 2)
        for w in ways { XCTAssertTrue(w.tips.contains(AIRPORT_WAY_TIP), "\(w)") }
    }

    func test一站頁_沒有位置不寫_走路的不能點開() throws {
        let st: Settings = defaultSettings()
        var lost: Stop = try legStop("不知道在哪", legSeongsu)
        lost.lat = nil
        let near: Stop = try legStop("弘大旁邊", GeoPt(lat: 37.5590, lng: 126.9260))
        let t: Trip = legTrip(pm: [lost, near])
        let all: [Found] = dayStops(t, 1)
        XCTAssertEqual(stopWays(t, st, all[0]), [])
        let after: [StopWay] = stopWays(t, st, all[1])
        XCTAssertEqual(after.count, 1, "走路回住處不用另外寫")
        XCTAssertEqual(after[0].line, "從不知道在哪過去的距離不明，到時候查地圖")
        XCTAssertEqual(after[0].steps, [])
    }
}
