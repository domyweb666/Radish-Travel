// SubwayNet.swift：離線地鐵算路。數字是 ios/tools/subway/check_subway.py 印的，重產 subway.json 之後要重對。
import XCTest

@testable import RadishCore

private let SUB_MYEONGDONG: GeoPt = GeoPt(lat: 37.5636, lng: 126.985)
private let SUB_HONGDAE: GeoPt = GeoPt(lat: 37.5563, lng: 126.9236)
private let SUB_GANGNAM: GeoPt = GeoPt(lat: 37.498, lng: 127.0276)
private let SUB_PALACE: GeoPt = GeoPt(lat: 37.5796, lng: 126.977)
private let SUB_SEONGSU: GeoPt = GeoPt(lat: 37.5446, lng: 127.056)
private let SUB_LOTTE: GeoPt = GeoPt(lat: 37.5111, lng: 127.098)
private let SUB_AIRPORT: GeoPt = GeoPt(lat: 37.4476, lng: 126.4523)

final class SubwayNetTests: XCTestCase {
    private func net() throws -> SubwayNet {
        return try XCTUnwrap(SubwayNet.shared, "subway.json 讀不進來")
    }

    private func go(_ a: GeoPt, _ b: GeoPt, _ minute: Int, _ day: SubwayDay? = .weekday) throws -> SubwayRoute {
        return try XCTUnwrap(net().route(from: a, to: b, minute: minute, day: day))
    }

    func testPackLoads() throws {
        XCTAssertGreaterThan(try net().stopCount, 500)
        XCTAssertFalse(try net().sources.isEmpty, "要列得出出處")
    }

    /// 線、站、轉幾次、總分鐘，跟 Python 對照版一模一樣
    func testCommonRoutes() throws {
        let palace: SubwayRoute = try go(SUB_MYEONGDONG, SUB_PALACE, 600)
        XCTAssertEqual(palace.legs.map { (x: SubwayLeg) -> String in x.line.name }, ["3 號線"])
        XCTAssertEqual(palace.legs[0].to.name, "景福宮站")
        XCTAssertEqual(palace.stops, 3)
        XCTAssertEqual(palace.total, 31)

        let seongsu: SubwayRoute = try go(SUB_HONGDAE, SUB_SEONGSU, 840)
        XCTAssertEqual(seongsu.transfers, 0)
        XCTAssertEqual(seongsu.stops, 15)
        XCTAssertEqual(seongsu.total, 35)
        XCTAssertEqual(subwayText(seongsu), "2 號線 15 站，約 35 分（估）")

        let ring: SubwayRoute = try go(SUB_GANGNAM, SUB_HONGDAE, 840)
        XCTAssertEqual(ring.transfers, 0, "差不多快的時候選不用轉的")
        XCTAssertEqual(ring.legs[0].toward.kr, "교대", "環線寫下一站，不寫終點")
        XCTAssertEqual(ring.total, 47)

        XCTAssertEqual(try go(SUB_MYEONGDONG, SUB_LOTTE, 600).total, 42)
    }

    func testAirportAndTransfer() throws {
        let air: SubwayRoute = try go(SUB_HONGDAE, SUB_AIRPORT, 600)
        XCTAssertEqual(air.legs.map { (x: SubwayLeg) -> String in x.line.name }, ["機場線"])
        XCTAssertEqual(air.total, 62)
        XCTAssertEqual(air.legs[0].to.name, "仁川國際機場1號航站樓")

        let river: SubwayRoute = try go(SUB_GANGNAM, GeoPt(lat: 37.5285, lng: 126.934), 840)
        XCTAssertEqual(river.legs.map { (x: SubwayLeg) -> String in x.line.name }, ["9 號線快車", "5 號線"])
        XCTAssertEqual(river.transfers, 1)
        XCTAssertEqual(river.total, 45)
    }

    /// 平日、週六、假日的末班不一樣。不知道哪一天就照平日，並且講出來
    func testLastTrainByDay() throws {
        XCTAssertEqual(try go(SUB_SEONGSU, SUB_MYEONGDONG, 1200, .weekday).last?.minute, 1485)
        XCTAssertEqual(try go(SUB_SEONGSU, SUB_MYEONGDONG, 1200, .saturday).last?.minute, 1422)
        let off: SubwayRoute = try go(SUB_SEONGSU, SUB_MYEONGDONG, 1200, .holiday)
        XCTAssertEqual(off.last?.minute, 1422)
        XCTAssertFalse(off.dayGuessed)
        XCTAssertEqual(subwayLastText(off), "末班大概 23:42 從聖水站開（假日班表），出發前再查一次。")
        let guess: SubwayRoute = try go(SUB_SEONGSU, SUB_MYEONGDONG, 1200, nil)
        XCTAssertTrue(guess.dayGuessed)
        XCTAssertEqual(guess.day, .weekday)
        XCTAssertEqual(try net().lastTrain(from: SUB_SEONGSU, to: SUB_MYEONGDONG, day: .weekday)?.minute, 1485)
    }

    /// 轉乘是估的，每轉一次多留 5 分鐘，只會更早。不用轉的照班表
    func testLastTrainSparesTransfer() throws {
        let itaewon: GeoPt = GeoPt(lat: 37.5345, lng: 126.994)
        let r: SubwayRoute = try go(itaewon, SUB_HONGDAE, 1260)
        XCTAssertEqual(r.transfers, 1)
        XCTAssertEqual(r.last?.minute, 1419, "沒多留的話是 23:48")
        XCTAssertEqual(subwayLastText(r, home: true), "回去的末班大概 23:39 從梨泰院站開（平日班表），出發前再查一次。")
    }

    /// 班表算得出坐得到底的那一班，最晚那幾班坐不到底也要一起講
    func testAirportLastTrain() throws {
        let into: String = try XCTUnwrap(subwayLastText(go(SUB_AIRPORT, SUB_HONGDAE, 1260)))
        XCTAssertTrue(into.hasPrefix("末班大概 23:38 從"), into)
        XCTAssertTrue(into.hasSuffix("機場線再晚的車只到數位媒體城，到不了弘大和首爾站（二手資料）。"), into)
        let away: String = try XCTUnwrap(subwayLastText(go(SUB_HONGDAE, SUB_AIRPORT, 1260)))
        XCTAssertTrue(away.hasPrefix("末班大概 23:48 從弘大入口站開"), away)
        XCTAssertTrue(away.hasSuffix("機場線再晚的車只到黔岩，到不了機場（二手資料）。"), away)
    }

    func testExitStation() {
        XCTAssertEqual(exitStation("2、8 號線蠶室站 4 號出口，走 144 公尺"), "蠶室")
        XCTAssertEqual(exitStation("4 號線、京義中央線二村站 2 號出口"), "二村")
        XCTAssertEqual(exitStation("弘大入口站 9 號出口"), "弘大入口")
        XCTAssertNil(exitStation("沒有寫"))
        XCTAssertNil(exitStation(""))
    }

    /// 核對過出口的，在那一站下車；多花太多時間、找不到那一站就照最省的走
    func testExitPicksStation() throws {
        let n: SubwayNet = try net()
        func end(_ from: GeoPt, _ to: GeoPt, _ exit: String?) throws -> SubwayRoute {
            return try XCTUnwrap(n.route(from: from, to: to, minute: 840, day: .weekday, exit: exit))
        }
        let museum: GeoPt = GeoPt(lat: 37.5786, lng: 126.98)
        XCTAssertEqual(try end(SUB_HONGDAE, museum, nil).legs.last?.to.name, "市廳站")
        let pinned: SubwayRoute = try end(SUB_HONGDAE, museum, "3 號線安國站 1 號出口")
        XCTAssertEqual(pinned.legs.last?.to.name, "安國站")
        XCTAssertEqual(pinned.total, 40)
        XCTAssertEqual(try end(SUB_HONGDAE, museum, "2 號線蠶室站 1 號出口").legs.last?.to.name, "市廳站", "太遠")
        XCTAssertEqual(try end(SUB_HONGDAE, museum, "沒這個站 1 號出口").legs.last?.to.name, "市廳站")
        // 弘大到明洞坐到乙支路入口走過去，比坐到明洞快十幾分鐘
        XCTAssertEqual(
            try end(SUB_HONGDAE, SUB_MYEONGDONG, "4 號線明洞站 6 號出口").legs.last?.to.kr,
            try end(SUB_HONGDAE, SUB_MYEONGDONG, nil).legs.last?.to.kr)
    }

    /// 資料包每一個寫了出口的地方，站名在路網裡都找得到
    func testEveryExitHasStation() throws {
        let file: [String: Any] = try stationFile()
        let stops: [[String: Any]] = try XCTUnwrap(file["stops"] as? [[String: Any]])
        let all: [SubwayStop] = stops.map { (x: [String: Any]) -> SubwayStop in
            let zh: String = x["zh"] as? String ?? ""
            return SubwayStop(
                kr: x["kr"] as? String ?? "", zh: zh.isEmpty ? nil : zh, en: x["en"] as? String ?? "", converted: false)
        }
        for (id, f) in SeoulChecked.bundled.facts {
            guard let exit = f.exit else { continue }
            let name: String = try XCTUnwrap(exitStation(exit), "\(id) \(exit)")
            XCTAssertTrue(all.contains { (s: SubwayStop) -> Bool in subwayNamed(s, name) }, "\(id) \(name)")
        }
    }

    /// 站名只有字：沒有括號、空白，也沒有簡體字
    func testStationNamesAreClean() throws {
        let stops: [[String: Any]] = try XCTUnwrap(stationFile()["stops"] as? [[String: Any]])
        XCTAssertGreaterThan(stops.count, 500)
        let bad: CharacterSet = CharacterSet(charactersIn: "()（）[]·,，. \u{200B}\u{3000}历鹭坟轮报勋韩创奥产门东龙汉乡")
        for x in stops {
            let zh: String = x["zh"] as? String ?? ""
            XCTAssertNil(zh.rangeOfCharacter(from: bad), zh)
        }
        XCTAssertTrue(stops.contains { (x: [String: Any]) -> Bool in x["zh"] as? String == "二村" })
    }

    private func stationFile() throws -> [String: Any] {
        // 測試檔旁邊的原始碼資料夾，不靠打包
        let root: URL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data: Data = try Data(contentsOf: root.appendingPathComponent("Sources/RadishCore/Resources/subway.json"))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    /// 線名接在中文字後面：數字開頭的前面空一格，中文開頭的不空
    func testLineNameSpacing() {
        func stop(_ zh: String) -> SubwayStop {
            return SubwayStop(kr: "", zh: zh, en: "", converted: false)
        }
        func leg(_ line: String) -> SubwayLeg {
            return SubwayLeg(
                line: SubwayLine(zh: line, kr: "", en: "", fast: false, asOf: ""), toward: stop("丙"), from: stop("甲"),
                to: stop("乙"), stops: 2, change: 0, wait: 3, ride: 5)
        }
        func route(_ a: String, _ b: String) -> SubwayRoute {
            return SubwayRoute(
                legs: [leg(a), leg(b)], walkFrom: 4, walkTo: 4, change: 3, wait: 6, ride: 10, last: nil, running: true,
                day: .weekday, dayGuessed: false)
        }
        let han: SubwayRoute = route("2 號線", "水仁盆唐線")
        XCTAssertEqual(subwayShort(han), "2 號線轉水仁盆唐線，約 27 分（估）")
        XCTAssertEqual(subwayText(han), "2 號線 2 站，轉水仁盆唐線 2 站，約 27 分（估）")
        XCTAssertEqual(subwaySteps(han)[2], "在甲站轉水仁盆唐線，往丙站方向，坐 2 站到乙站")
        let digit: SubwayRoute = route("水仁盆唐線", "2 號線")
        XCTAssertEqual(subwayShort(digit), "水仁盆唐線轉 2 號線，約 27 分（估）")
        XCTAssertEqual(subwaySteps(digit)[1], "搭水仁盆唐線，往丙站方向，坐 2 站到乙站")
        XCTAssertEqual(subwaySteps(digit)[2], "在甲站轉 2 號線，往丙站方向，坐 2 站到乙站")
    }

    func testNoTrainAtNight() throws {
        for minute in [90, 240] {
            let r: SubwayRoute = try go(SUB_SEONGSU, SUB_MYEONGDONG, minute)
            XCTAssertFalse(r.running)
            XCTAssertEqual(subwayText(r), "2 號線 9 站，這個時間沒有車")
        }
    }

    func testNilWhenNotWorthIt() throws {
        let n: SubwayNet = try net()
        XCTAssertNil(n.route(from: SUB_MYEONGDONG, to: SUB_MYEONGDONG, minute: 600, day: .weekday), "同一個點")
        XCTAssertNil(n.route(from: SUB_MYEONGDONG, to: GeoPt(lat: 37.5645, lng: 126.9835), minute: 600, day: .weekday))
        XCTAssertNil(n.route(from: SUB_MYEONGDONG, to: GeoPt(lat: 37.79, lng: 127.525), minute: 600, day: .weekday), "南怡島附近沒站")
        XCTAssertNil(n.route(from: SUB_MYEONGDONG, to: GeoPt(lat: nil, lng: nil), minute: 600, day: .weekday), "沒有座標")
    }

    /// 四個住處到每個資料包地點都算得完，分鐘不離譜
    func testEveryPlace() throws {
        let n: SubwayNet = try net()
        for h in HOTEL.values {
            for p in PLACES {
                guard let r = n.route(from: GeoPt(h), to: GeoPt(p), minute: 840, day: .weekday) else { continue }
                XCTAssertTrue(r.running, p.n)
                XCTAssertGreaterThan(r.stops, 0, p.n)
                XCTAssertLessThan(r.total, 150, p.n)
                XCTAssertNotNil(r.last, p.n)
            }
        }
    }

    func testDayKind() {
        XCTAssertEqual(subwayDay("2026-12-23", holidays: []), .weekday)
        XCTAssertEqual(subwayDay("2026-12-26", holidays: []), .saturday)
        XCTAssertEqual(subwayDay("2026-12-27", holidays: []), .holiday)
        XCTAssertEqual(subwayDay("2026-12-25", holidays: ["2026-12-25"]), .holiday)
        XCTAssertEqual(subwayClock(1421), "23:41")
        XCTAssertEqual(subwayClock(1471), "凌晨 0:31")
    }

    /// 壞檔、號碼超出範圍都回 nil，不閃退
    func testBadFile() {
        XCTAssertNil(SubwayNet(data: Data()))
        XCTAssertNil(SubwayNet(data: Data("{}".utf8)))
        let head: String = "{\"hour0\":4,\"checked\":\"\",\"sources\":[],"
        let line: String = "\"lines\":[{\"zh\":\"a\",\"kr\":\"a\",\"en\":\"a\",\"fast\":false,\"asof\":\"\"}],"
        let stop: String = "\"stops\":[{\"kr\":\"a\",\"zh\":\"\",\"src\":\"\",\"en\":\"\",\"lat\":37.5,\"lng\":127.0}],"
        let tail: String = "\"pats\":[],\"xfer\":[],\"thru\":[]}"
        XCTAssertNotNil(SubwayNet(data: Data((head + line + stop + "\"dirs\":[]," + tail).utf8)))
        let wrong: String = "\"dirs\":[{\"l\":0,\"s\":[9],\"e\":[],\"f\":[\"\"]}],"
        XCTAssertNil(SubwayNet(data: Data((head + line + stop + wrong + tail).utf8)), "沒有第 9 站")
    }
}
