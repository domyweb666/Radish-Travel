// 哪一站是住的地方，和送給 AI 的字裡有沒有住哪一家。寧可多藏。
import XCTest

@testable import RadishCore

private let HOME: StaySpot = StaySpot(
    name: "秘密旅館", kr: "서울특별시 중구 비밀로 14", lat: 37.5601, lng: 126.9902, link: "https://example.com/h")

private func own(
    _ name: String, kr: String = "", c: Cat = .shop, lat: Double? = nil, lng: Double? = nil, link: String? = nil
) -> Stop {
    return Stop(
        id: "m1", n: name, kr: kr, a: nil, s: .S, c: c, lat: lat, lng: lng, why: "你自己加的", mine: true, link: link)
}

private func pack(_ id: String) throws -> Stop {
    let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.id == id })
    return planToStop(p, "測試")
}

/// 只有一天，住明洞
private func stayTrip(_ name: String?, _ spot: StaySpot?, _ items: [Stop] = []) -> Trip {
    return Trip(
        base: .C, stayName: name, start: "2026-12-16", days: 1, arrive: .am, leave: .eve, people: 2,
        slots: [
            Slot(day: 1, part: .am, items: items), Slot(day: 1, part: .pm), Slot(day: 1, part: .eve),
        ],
        staySpot: spot)
}

final class StayStopTests: XCTestCase {
    /* ---------- 是不是住的地方 ---------- */

    func test名字一樣或互相包含() {
        let t: Trip = stayTrip("明洞某某 House", nil)
        for name in ["明洞某某 House", "明洞某某house", "某某 House", "明洞某某 House 2 號店"] {
            XCTAssertTrue(stopIsStay(t, own(name)), name)
        }
        for name in ["明洞", "某家餃子", "聖水咖啡"] {
            XCTAssertFalse(stopIsStay(t, own(name)), name)
        }
        XCTAssertTrue(stopIsStay(stayTrip("樂天飯店", nil), own("明洞樂天")), "拿掉地名和種類之後一樣")
        XCTAssertFalse(stopIsStay(stayTrip("樂天飯店", nil), own("樂天超市")))
    }

    func test看起來是旅館就算_沒填住宿也是() {
        let t: Trip = stayTrip(nil, nil)
        for name in ["롯데호텔 서울", "신라스테이 광화문", "Nine Tree Hotel", "Hanok Stay", "北村某某民宿", "回飯店休息"] {
            XCTAssertTrue(stopIsStay(t, own(name)), name)
        }
        XCTAssertTrue(stopIsStay(t, own("新羅", kr: "신라호텔")), "中文名看不出來，韓文名看得出來")
        for name in ["某某 스테이크", "dinner", "某某咖啡"] {
            XCTAssertFalse(stopIsStay(t, own(name)), name)
        }
    }

    func test有座標比距離_吃的不比() {
        let t: Trip = stayTrip("秘密旅館", HOME)
        XCTAssertTrue(stopIsStay(t, own("L7", lat: 37.5603, lng: 126.9904)))
        XCTAssertFalse(stopIsStay(t, own("L7", lat: 37.5651, lng: 126.9902)), "差五百公尺")
        XCTAssertFalse(stopIsStay(t, own("樓下的湯飯", c: .eat, lat: 37.5601, lng: 126.9902)))
    }

    func test地址有門牌才比_連結一樣也算() {
        let t: Trip = stayTrip("秘密旅館", HOME)
        XCTAssertTrue(stopIsStay(t, own("L7", kr: "서울특별시 중구 비밀로 14")))
        XCTAssertFalse(stopIsStay(t, own("L7", kr: "서울특별시 중구")))
        XCTAssertTrue(stopIsStay(t, own("L7", link: "https://example.com/h")))
    }

    func test資料包的景點不會因為飯店名字裡有地名就被藏() {
        let t: Trip = stayTrip("明洞某某飯店", nil)
        for p in PLACES { XCTAssertFalse(stopIsStay(t, planToStop(p, "測試")), p.n) }
    }

    /* ---------- 送給 AI 的 ---------- */

    private func hotelStop() -> Stop {
        return own("秘密旅館", kr: "서울특별시 중구 비밀로 14", lat: 37.5601, lng: 126.9902)
    }

    func test看路線的提示詞_住處那一站只給那一帶() throws {
        let t: Trip = try stayTrip("秘密旅館", HOME, [pack("p0"), hotelStop()])
        let text: String = routePrompt(t, defaultSettings(), 1)
        for word in ["秘密旅館", "비밀로", "37.5601", "126.9902"] { XCTAssertFalse(text.contains(word), word) }
        let area: HotelPt = HOTEL[need: BaseKey.C]
        XCTAssertTrue(text.contains("[m1] 住的地方("), "代號要在，AI 才移得動")
        XCTAssertTrue(text.contains("約 " + String(format: "%.4f,%.4f", area.lat, area.lng)))
        XCTAssertTrue(text.contains("景福宮"))
    }

    func test問AI的提示詞_行程對話和這一句都沒有飯店名() throws {
        let t: Trip = try stayTrip("秘密旅館", HOME, [pack("p0"), hotelStop()])
        let chat: [ChatMsg] = [ChatMsg(r: .me, t: "我住秘密旅館"), ChatMsg(r: .ai, t: "「秘密旅館」移到上午了。")]
        let focus: String = talkFocus(t, nil, "m1")
        XCTAssertTrue(focus.contains("「住的地方」[m1]"), focus)
        let text: String = aiPrompt("把秘密旅館移到晚上", t, defaultSettings(), chat, nil, focus)
        for word in ["秘密旅館", "비밀로", "37.5601"] { XCTAssertFalse(text.contains(word), word) }
        XCTAssertTrue(text.contains("把住的地方移到晚上"))
        XCTAssertTrue(text.contains("[m1] 住的地方("))
        XCTAssertTrue(text.contains("[p0] 景福宮"))
    }

    func test沒有住處那一站_提示詞照舊() throws {
        let t: Trip = try stayTrip(nil, nil, [pack("p0")])
        XCTAssertEqual(tripHidingStay(t, defaultSettings()), t)
        XCTAssertFalse(aiPrompt("你好", t, defaultSettings(), []).contains("叫什麼、在哪沒有給你"))
    }

    func test換字_只有地名或種類的不換() {
        let t: Trip = stayTrip("明洞", nil, [own("飯店")])
        XCTAssertEqual(textHidingStay("推薦明洞的飯店", t), "推薦明洞的飯店")
        let hotel: Trip = stayTrip("Secret Inn", nil)
        XCTAssertEqual(textHidingStay("從 secret inn 出發", hotel), "從 住的地方 出發")
    }
}
