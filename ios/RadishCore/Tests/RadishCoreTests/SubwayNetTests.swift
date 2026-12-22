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
        XCTAssertEqual(subwayLastText(off), "末班 23:42 從聖水站開（假日班表）")
        let guess: SubwayRoute = try go(SUB_SEONGSU, SUB_MYEONGDONG, 1200, nil)
        XCTAssertTrue(guess.dayGuessed)
        XCTAssertEqual(guess.day, .weekday)
        XCTAssertEqual(try net().lastTrain(from: SUB_SEONGSU, to: SUB_MYEONGDONG, day: .weekday)?.minute, 1485)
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
