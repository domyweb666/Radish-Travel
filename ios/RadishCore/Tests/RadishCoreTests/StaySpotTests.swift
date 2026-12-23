// 住宿查到位置之後：對到最近的一帶、改了一帶位置拿掉、每天的頭尾從那裡算。
import XCTest

@testable import RadishCore

final class StaySpotTests: XCTestCase {
    /// 弘大站旁邊
    private let spot: StaySpot = StaySpot(name: "測試旅館", kr: "서울 마포구 양화로 1", lat: 37.5570, lng: 126.9245, link: nil)

    func test選了位置_對到最近的一帶() {
        XCTAssertEqual(nearestBase(spot.lat, spot.lng), .D)
        for k in BaseKey.allCases {
            let h: HotelPt = HOTEL[need: k]
            XCTAssertEqual(nearestBase(h.lat, h.lng), k, h.n)
        }
    }

    func test手動改一帶_位置拿掉_同一帶留著() {
        XCTAssertEqual(stayAfterBase(spot, from: .D, to: .D), spot)
        XCTAssertNil(stayAfterBase(spot, from: .D, to: .C))
        XCTAssertNil(stayAfterBase(spot, from: .D, to: nil), "改成還沒決定也算改")
        XCTAssertNil(stayAfterBase(nil, from: .D, to: .D))
    }

    func test名稱清空_位置一起拿掉() {
        XCTAssertNil(stayAfterName(spot, ""))
        XCTAssertNil(stayAfterName(spot, "  "))
    }

    func test名稱改成別家_位置拿掉_只改空白大小寫不算() {
        XCTAssertNil(stayAfterName(spot, "另一家旅館"))
        XCTAssertNil(stayAfterName(spot, "測試旅館 別館"))
        XCTAssertNil(stayAfterName(nil, "測試旅館"))
        XCTAssertEqual(stayAfterName(spot, " 測試 旅館 "), spot)
        var hotel: StaySpot = spot
        hotel.name = "L7 Hongdae"
        XCTAssertEqual(stayAfterName(hotel, "l7hongdae"), hotel)
        XCTAssertEqual(stayAfterName(hotel, "Ｌ７ HONGDAE"), hotel, "全形半形也不算改")
        // 名稱那一格只存得下 40 個字
        hotel.name = String(repeating: "長", count: STAY_NAME_MAX + 5)
        XCTAssertEqual(stayAfterName(hotel, String(hotel.name.prefix(STAY_NAME_MAX))), hotel)
    }

    func test有位置時_第一段路從那裡算() throws {
        let st: Settings = defaultSettings()
        let d: TripDraft = TripDraft(
            city: "seoul", base: .D, start: "2026-12-04", days: 5, arrive: .pm, leave: .pm, people: 2)
        var t: Trip = generate(d, st)
        let byArea: [Leg?] = dayLegs(t, st, 2)
        // 江南站旁邊：離弘大很遠，頭尾兩段一定跟照弘大算的不一樣
        let far: StaySpot = StaySpot(name: "江南的旅館", kr: "", lat: 37.4980, lng: 127.0276, link: nil)
        t.staySpot = far
        let bySpot: [Leg?] = dayLegs(t, st, 2)
        XCTAssertGreaterThan(bySpot.count, 1)
        XCTAssertEqual(bySpot.count, byArea.count)
        let first: Stop = try XCTUnwrap(dayStops(t, 2).first?.it)
        let want: Leg = try XCTUnwrap(leg(GeoPt(lat: far.lat, lng: far.lng), GeoPt(first), st))
        XCTAssertEqual(bySpot[0]?.km, want.km)
        XCTAssertNotEqual(bySpot[0]?.km, byArea[0]?.km, "第一段要從旅館算")
        XCTAssertNotEqual(bySpot[bySpot.count - 1]?.km, byArea[byArea.count - 1]?.km, "最後一段也要")
    }
}
