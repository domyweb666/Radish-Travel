// 貼連結解析。甲、乙、丙三張表照抄 docs/競品研究-2026-12-22/10-貼連結解析.md 第六節，那裡的網址和轉址是 2026-12-23 實測到的。
// 全部只看字，不連網。
import XCTest

@testable import RadishCore

/// 甲表的一列
private struct LinkCase {
    let no: Int
    let url: String
    let site: LinkSite
    let name: String?
    let lat: Double?
    let lng: Double?
    let nearLat: Double?
    let nearLng: Double?
    let code: String?
    let kr: String?
}

final class PlaceLinkTests: XCTestCase {
    /* ---------- 甲、只讀網址 ---------- */

    private let cases: [LinkCase] = [
        LinkCase(
            no: 1, url: "https://www.google.co.kr/maps/place/%EC%84%B1%EC%88%98%EB%8F%99%EB%8C%80%EB%A6%BC%EC%B0%BD%EA%B3%A0%EA%B0%A4%EB%9F%AC%EB%A6%AC/@37.5415661,127.0565816,17z/data=!4m6!3m5!1s0x357ca493e338f38b:0x7a08aa8d3dde5f05!8m2!3d37.5418384!4d127.0564636!16s%2Fg%2F1tsymqlx?hl=ko&entry=tts",
            site: .google, name: "성수동대림창고갤러리", lat: 37.5418384, lng: 127.0564636, nearLat: 37.5415661, nearLng: 127.0565816, code: nil, kr: nil),
        LinkCase(
            no: 2, url: "https://www.google.com/maps/place/Leeum+Museum+of+Art/@37.5378932,126.9968188,16z/data=!3m1!4b1!4m6!3m5!1s0x357ca31be3dcde53:0xfbec8b809878a1bb!8m2!3d37.5378932!4d126.9993937!16s%2Fm%2F0406_x_",
            site: .google, name: "Leeum Museum of Art", lat: 37.5378932, lng: 126.9993937, nearLat: 37.5378932, nearLng: 126.9968188, code: nil, kr: nil),
        LinkCase(
            no: 3, url: "https://www.google.com/maps/place/Leeum+Museum+of+Art/@37.5378932,126.9968188,16z",
            site: .google, name: "Leeum Museum of Art", lat: nil, lng: nil, nearLat: 37.5378932, nearLng: 126.9968188, code: nil, kr: nil),
        LinkCase(
            no: 4, url: "https://maps.google.com?q=Pra%C3%A7a+do+Com%C3%A9rcio+2-113,+1100-148,+Portugal&ftid=0xd19347a6ca0796f:0xc5fa8d0ee58ee54&entry=gps&g_st=ic",
            site: .google, name: "Praça do Comércio 2-113, 1100-148, Portugal", lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 5, url: "https://www.google.com/maps?q=37.579617,126.977041",
            site: .google, name: nil, lat: 37.579617, lng: 126.977041, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 6, url: "https://maps.google.com/?ie=UTF8&f=q&source=s_q&q=loc:37.5415714,+127.0542764+(%EC%84%9C%EC%9A%B8%20%EC%84%B1%EB%8F%99%EA%B5%AC%20%EC%84%B1%EC%88%98%EC%9D%B4%EB%A1%9C7%EA%B8%B8%2026)&sll=37.541202,127.052172&ll=37.543116,127.05539&z=17",
            site: .google, name: nil, lat: 37.5415714, lng: 127.0542764, nearLat: nil, nearLng: nil, code: nil, kr: "서울 성동구 성수이로7길 26"),
        LinkCase(
            no: 7, url: "https://www.google.com/maps?q=%EA%B2%BD%EB%B3%B5%EA%B6%81",
            site: .google, name: "경복궁", lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 8, url: "https://www.google.com/maps/search/?api=1&query=Gyeongbokgung",
            site: .google, name: "Gyeongbokgung", lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 9, url: "https://www.google.com/maps?cid=8793465796045987589",
            site: .google, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 10, url: "https://www.google.com/maps/@37.5665,126.978,15z",
            site: .google, name: nil, lat: nil, lng: nil, nearLat: 37.5665, nearLng: 126.978, code: nil, kr: nil),
        LinkCase(
            no: 11, url: "https://map.naver.com/p/entry/place/35597924?placePath=%2Fhome",
            site: .naver, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: "35597924", kr: nil),
        LinkCase(
            no: 12, url: "https://m.place.naver.com/restaurant/35597924/home",
            site: .naver, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: "35597924", kr: nil),
        LinkCase(
            no: 13, url: "https://m.map.naver.com/appLink.naver?pinId=35597924&pinType=site&id=35597924",
            site: .naver, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: "35597924", kr: nil),
        LinkCase(
            no: 14, url: "https://applink.map.kakao.com/place?id=1128989913&t_src=share&t_ch=copy_url&t_obj=place&pf=android&appVersion=6.31.0",
            site: .kakao, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: "1128989913", kr: nil),
        LinkCase(
            no: 15, url: "https://place.map.kakao.com/18619553",
            site: .kakao, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: "18619553", kr: nil),
        LinkCase(
            no: 16, url: "https://map.kakao.com/?itemId=18619553",
            site: .kakao, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: "18619553", kr: nil),
        LinkCase(
            no: 17, url: "https://map.kakao.com/link/map/%EA%B2%BD%EB%B3%B5%EA%B6%81,37.579617,126.977041",
            site: .kakao, name: "경복궁", lat: 37.579617, lng: 126.977041, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 18, url: "https://maps.apple.com/place?address=Apple%20Inc.,%201%20Apple%20Park%20Way,%20Cupertino,%20CA%2095014,%20United%20States&coordinate=37.334859,-122.009040&name=Apple%20Park&place-id=I7C250D2CDCB364A&map=h",
            site: .apple, name: "Apple Park", lat: 37.334859, lng: -122.00904, nearLat: nil, nearLng: nil, code: "I7C250D2CDCB364A", kr: nil),
        LinkCase(
            no: 19, url: "https://maps.apple.com/?ll=37.579617,126.977041&q=Gyeongbokgung",
            site: .apple, name: "Gyeongbokgung", lat: 37.579617, lng: 126.977041, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 20, url: "https://maps.apple.com/place?coordinate=37.579617%2C126.977041&name=Gyeongbokgung",
            site: .apple, name: "Gyeongbokgung", lat: 37.579617, lng: 126.977041, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 21, url: "https://maps.apple.com/frame?center=37.5665,126.978",
            site: .apple, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 22, url: "https://www.booking.com/hotel/kr/lotte-seoul.zh-tw.html",
            site: .booking, name: "lotte seoul", lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 23, url: "https://www.agoda.com/zh-tw/lotte-hotel-seoul/hotel/seoul-kr.html",
            site: .agoda, name: "lotte hotel seoul", lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 24, url: "https://www.airbnb.com/rooms/53561908",
            site: .airbnb, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 25, url: "https://www.instagram.com/reel/DcH0KmKz2nC/",
            site: .instagram, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 26, url: "https://www.threads.net/@_ybseogemitsa/post/DEXCZJMyijV",
            site: .threads, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: nil, kr: nil),
        LinkCase(
            no: 27, url: "https://vocus.cc/article/6600f0bffd897800017aa94e",
            site: .other, name: nil, lat: nil, lng: nil, nearLat: nil, nearLng: nil, code: nil, kr: nil),
    ]

    private func link(_ no: Int) throws -> LinkCase {
        return try XCTUnwrap(cases.first { (c: LinkCase) -> Bool in c.no == no })
    }

    func test甲表_只讀網址() {
        XCTAssertEqual(cases.count, 27)
        for c in cases {
            let r: LinkRead = readLink(c.url)
            let at: String = "甲表第 \(c.no) 列"
            XCTAssertEqual(r.site, c.site, at)
            XCTAssertEqual(r.name, c.name, at)
            XCTAssertEqual(r.lat, c.lat, at)
            XCTAssertEqual(r.lng, c.lng, at)
            XCTAssertEqual(r.nearLat, c.nearLat, at)
            XCTAssertEqual(r.nearLng, c.nearLng, at)
            XCTAssertEqual(r.code, c.code, at)
            XCTAssertEqual(r.kr, c.kr, at)
            XCTAssertNil(r.ask, "\(at)：不是短網址，不用連出去")
        }
    }

    func test訂房網站的名字標成猜的() throws {
        XCTAssertEqual(readLink(try link(22).url).hint, .guessed)
        XCTAssertEqual(readLink(try link(23).url).hint, .guessed)
        XCTAssertNil(readLink(try link(1).url).hint)
    }

    func test位置不在首爾附近不收() {
        XCTAssertFalse(linkInSeoul(37.334859, -122.00904), "Apple Park")
        XCTAssertFalse(linkInSeoul(35.1587, 129.1604), "釜山海雲台")
        XCTAssertTrue(linkInSeoul(37.579617, 126.977041), "景福宮")
        XCTAssertTrue(linkInSeoul(37.7914, 127.5255), "南怡島，資料包裡也有近郊")
    }

    func testGoogle_路線和兩個位置都不猜() {
        let dir: LinkRead = readLink("https://www.google.com/maps/dir/A/B/@37.5,127.0,15z/data=!3d37.5!4d127.0")
        XCTAssertNil(dir.name)
        XCTAssertNil(dir.lat)
        let two: LinkRead = readLink("https://www.google.com/maps/place/Cafe/data=!3d37.5!4d127.0!3d37.6!4d127.1")
        XCTAssertEqual(two.name, "Cafe")
        XCTAssertNil(two.lat)
        let same: LinkRead = readLink("https://www.google.com/maps/place/Cafe/data=!3d37.5!4d127.0!3d37.5!4d127.0")
        XCTAssertEqual(same.lat, 37.5)
    }

    func testGoogle_圖釘沒有名字_一整區要講() {
        let pin: LinkRead = readLink(
            "https://www.google.com/maps/place/37%C2%B034'46.6%22N+126%C2%B058'37.3%22E/@37.57,126.97,17z/data=!3d37.5796!4d126.977")
        XCTAssertNil(pin.name)
        XCTAssertEqual(pin.lat, 37.5796)
        let area: LinkRead = readLink("https://www.google.com/maps/place/Gangnam+District,+Seoul,+South+Korea/")
        XCTAssertEqual(area.hint, .area)
        let shop: LinkRead = readLink("https://maps.google.com?q=Some+Cafe,+78+Seongsui-ro,+Seongdong-gu,+Seoul")
        XCTAssertNil(shop.hint, "地址裡有區，但指的是一家店")
    }

    func testGoogle搜尋頁不是地圖() {
        XCTAssertEqual(readLink("https://www.google.com/search?q=cafe").site, .other)
        XCTAssertEqual(readLink("https://google.com.evil.com/maps/place/Cafe").site, .other)
    }

    /* ---------- 乙、短網址，轉址寫死 ---------- */

    func test乙表_Google短網址轉一次就讀到() throws {
        let short: String = "https://maps.app.goo.gl/V5HRXnbq6rSmSqRG9"
        XCTAssertEqual(readLink(short).ask, short)
        let first: LinkCase = try link(1)
        guard case .done(let r) = linkHop(first.url, from: short, count: 1) else {
            XCTFail("第一次轉址就該讀到")
            return
        }
        XCTAssertEqual(r.name, first.name)
        XCTAssertEqual(r.lat, first.lat)
        XCTAssertEqual(r.lng, first.lng)
    }

    func test乙表_Naver和Kakao的短網址不連_轉到的也只有編號() throws {
        for (short, no) in [("https://naver.me/FW6hFEuf", 11), ("https://kko.to/XUHbBr5jeL", 14)] {
            let r: LinkRead = readLink(short)
            XCTAssertNil(r.ask, "連了也只有編號，不連")
            XCTAssertFalse(linkFollows(short))
            XCTAssertEqual(linkTitle(r), "")
            XCTAssertTrue((linkLine(r) ?? "").contains("複製整段貼過來"))
            let c: LinkCase = try link(no)
            guard case .done(let far) = linkHop(c.url, from: short, count: 1) else {
                XCTFail("\(short) 轉到的網址該讀得到編號")
                return
            }
            XCTAssertEqual(far.code, c.code)
            XCTAssertNil(far.name)
            XCTAssertNil(far.lat)
        }
    }

    func test短網址_轉到名單外或太多次就停() {
        let short: String = "https://maps.app.goo.gl/abc"
        XCTAssertEqual(linkHop("https://example.com/maps/place/Cafe", from: short, count: 1), .stop)
        XCTAssertEqual(linkHop("http://maps.google.com?q=Cafe", from: short, count: 1), .stop, "轉到 http 不跟")
        XCTAssertEqual(linkHop("https://127.0.0.1/maps/place/Cafe", from: short, count: 1), .stop)
        let more: String = "https://maps.app.goo.gl/next"
        XCTAssertEqual(linkHop(more, from: short, count: LINK_HOPS_MAX - 1), .go(more))
        XCTAssertEqual(linkHop("/next", from: short, count: 1), .go(more), "只給路徑的轉址")
        XCTAssertEqual(linkHop(more, from: short, count: LINK_HOPS_MAX), .stop)
    }

    func test短網址_歐盟同意頁裡的原網址() {
        let consent: String =
            "https://consent.google.com/m?continue=https%3A%2F%2Fmaps.google.com%2Fmaps%3Fq%3DGyeongbokgung%2BPalace&gl=DE"
        guard case .done(let r) = linkHop(consent, from: "https://maps.app.goo.gl/abc", count: 1) else {
            XCTFail("continue 裡就有名字")
            return
        }
        XCTAssertEqual(r.name, "Gyeongbokgung Palace")
    }

    func test舊的Google短網址和Apple短網址也要連() {
        XCTAssertNotNil(readLink("https://goo.gl/maps/5URZH1fAZ6S6Ew2k9").ask)
        XCTAssertNotNil(readLink("https://maps.apple/p/U8rE9v8n8iVZjr").ask)
        XCTAssertEqual(readLink("http://goo.gl/maps/abc").ask, "https://goo.gl/maps/abc", "http 改用 https 連")
        XCTAssertNil(readLink("https://goo.gl/abc").ask, "不是地圖的 goo.gl 不連")
    }

    /* ---------- 丙、分享文字 ---------- */

    private func share(_ text: String, _ name: String?, _ kr: String?, _ link: String?) {
        let r: LinkRead? = readShared(text)
        XCTAssertNotNil(r, text)
        XCTAssertEqual(r?.name, name, text)
        XCTAssertEqual(r?.kr, kr, text)
        XCTAssertEqual(r?.link, link, text)
    }

    func test丙表_分享文字() {
        share(
            "[네이버지도]\n유소바 안국역점\n서울 종로구 창덕궁1길 32 1층\nhttps://naver.me/FvTH6o34",
            "유소바 안국역점", "서울 종로구 창덕궁1길 32 1층", "https://naver.me/FvTH6o34")
        share(
            "[카카오맵] 성수동대림창고갤러리\n서울 성동구 성수이로 78 1층 (성수동2가)\nhttps://kko.to/XUHbBr5jeL",
            "성수동대림창고갤러리", "서울 성동구 성수이로 78 1층 (성수동2가)", "https://kko.to/XUHbBr5jeL")
        share(
            "[네이버지도] 스탠다드브레드 성수 서울 성동구 성수이로18길 37 1층 https://naver.me/xPYtLvZ6",
            "스탠다드브레드 성수", "서울 성동구 성수이로18길 37 1층", "https://naver.me/xPYtLvZ6")
        share("[지도] 성수동대림창고갤러리", "성수동대림창고갤러리", nil, nil)
        share(
            "[카카오맵] 서울 연말결산 2025 TOP 100 장소를 확인해 보세요! https://kko.to/q8IUiQBheU",
            nil, nil, "https://kko.to/q8IUiQBheU")
        share("明天想去 https://naver.me/FW6hFEuf", nil, nil, "https://naver.me/FW6hFEuf")
    }

    func test清單要先問() {
        let r: LinkRead? = readShared("[카카오맵] 서울 연말결산 2025 TOP 100 장소를 확인해 보세요! https://kko.to/q8IUiQBheU")
        XCTAssertEqual(r?.hint, .list)
    }

    func test換行被吃掉_黏在一起也切得開() {
        share(
            "[네이버지도]유소바 안국역점서울 종로구 창덕궁1길 32 1층https://naver.me/FvTH6o34",
            "유소바 안국역점", "서울 종로구 창덕궁1길 32 1층", "https://naver.me/FvTH6o34")
    }

    func test一般打的字不當成連結() {
        for text in ["景福宮", "Cafe Onion", "서울 종로구 사직로 161", "http", "https://", "naver.me"] {
            XCTAssertNil(readShared(text), text)
            XCTAssertFalse(holdsLink(text), text)
        }
        XCTAssertTrue(holdsLink("https://naver.me/FW6hFEuf"))
    }

    /* ---------- 挑連結、清連結 ---------- */

    func test挑出第一個網址() {
        XCTAssertNil(firstLink("沒有網址"))
        XCTAssertEqual(firstLink("看這家https://naver.me/abc很好吃"), "https://naver.me/abc", "緊接的中文不吃進去")
        XCTAssertEqual(firstLink("（https://naver.me/abc）"), "https://naver.me/abc")
        XCTAssertEqual(firstLink("(https://naver.me/abc)."), "https://naver.me/abc")
        XCTAssertEqual(firstLink("Https://naver.me/abc https://kko.to/b"), "https://naver.me/abc")
        XCTAssertEqual(
            firstLink("https://map.kakao.com/link/map/경복궁,37.579617,126.977041"),
            "https://map.kakao.com/link/map/경복궁,37.579617,126.977041")
        XCTAssertEqual(readLink("https://map.kakao.com/link/map/경복궁,37.579617,126.977041").name, "경복궁")
    }

    func test存起來前拿掉追蹤參數() {
        XCTAssertEqual(
            cleanLink("https://www.instagram.com/reel/DcH0KmKz2nC/?igsh=abc&utm_source=x"),
            "https://www.instagram.com/reel/DcH0KmKz2nC/")
        XCTAssertEqual(
            cleanLink("https://example.com/a?id=3&fbclid=zz&si=1#top"), "https://example.com/a?id=3#top")
        XCTAssertEqual(cleanLink("https://naver.me/abc"), "https://naver.me/abc")
    }

    /* ---------- 可不可以連 ---------- */

    func test不安全的網址不連() {
        let bad: [String] = [
            "http://maps.app.goo.gl/abc", "https://127.0.0.1/a", "https://192.168.1.1/a", "https://[::1]/a",
            "https://localhost/a", "https://mac.local/a", "https://0x7f.1/a", "https://maps.app.goo.gl:8080/a",
            "https://maps.app.goo.gl@example.com/a", "ftp://maps.app.goo.gl/a", "maps.app.goo.gl/a", "",
        ]
        for url in bad {
            XCTAssertFalse(linkAllowed(url), url)
            XCTAssertFalse(linkFollows(url), url)
        }
        XCTAssertTrue(linkAllowed("https://maps.app.goo.gl/abc"))
        XCTAssertTrue(linkAllowed("https://example.com/a"))
        XCTAssertFalse(linkFollows("https://example.com/a"), "安全，但不在要連的名單上")
        XCTAssertFalse(linkFollows("https://m.place.naver.com/place/35597924/home"), "店家頁不去開")
        XCTAssertTrue(linkFollows("https://www.google.co.kr/maps?q=a"))
    }

    /* ---------- 讀到之後 ---------- */

    func test查Apple地圖的字_先整串再逗號前面() {
        let r: LinkRead = readLink("https://maps.google.com?q=Some+Cafe,+78+Seongsui-ro,+Seoul&ftid=0x1:0x2")
        XCTAssertEqual(linkQueries(r), ["Some Cafe, 78 Seongsui-ro, Seoul", "Some Cafe"])
        XCTAssertEqual(linkTitle(r), "Some Cafe")
        XCTAssertNil(linkLine(r))
        XCTAssertEqual(linkQueries(readLink("https://www.google.com/maps?cid=1")), [])
    }

    func test讀不到名字要講清楚() throws {
        XCTAssertTrue((linkLine(readLink(try link(5).url)) ?? "").contains("只有位置"))
        XCTAssertTrue((linkLine(readLink(try link(6).url)) ?? "").contains("只有位置"))
        for no in [9, 10, 21, 24, 25, 26, 27] {
            let r: LinkRead = readLink(try link(no).url)
            XCTAssertEqual(linkTitle(r), "", "第 \(no) 列")
            XCTAssertTrue((linkLine(r) ?? "").contains("連結會幫你留著"), "第 \(no) 列")
            XCTAssertFalse((linkLine(r, stay: true) ?? "").contains("留著"), "住宿沒查到位置不會留連結，不能這樣講")
        }
    }

    func test名字像不像同一家() {
        XCTAssertTrue(linkSameName("성수동대림창고 갤러리", "성수동대림창고갤러리"))
        XCTAssertTrue(linkSameName("Cafe Onion", "cafe onion 安國"))
        XCTAssertFalse(linkSameName("本粥", "Apple 明洞"))
        XCTAssertFalse(linkSameName("", "Apple 明洞"))
    }

    func test用連結的位置加一站_照實寫位置哪來的() throws {
        let d: TripDraft = TripDraft(
            city: "seoul", base: .C, start: "2026-12-04", days: 5, arrive: .pm, leave: .pm, people: 2)
        var t: Trip = generate(d, defaultSettings())
        let before: [Stop] = allItems(t).map { (x: Found) -> Stop in x.it }
        var seeds: [Seed] = []
        let url: String = "https://maps.app.goo.gl/V5HRXnbq6rSmSqRG9"
        _ = addLinked(&t, &seeds, "大林倉庫", kr: "", lat: 37.5418384, lng: 127.0564636, 2, link: url)
        let x: Found = try XCTUnwrap(allItems(t).first { (y: Found) -> Bool in y.it.n == "大林倉庫" })
        XCTAssertEqual(x.it.why, LINK_PLACED_WHY)
        XCTAssertEqual(x.it.link, url)
        XCTAssertEqual(x.it.lat, 37.5418384)
        XCTAssertEqual(x.it.mine, true)
        let rest: [Stop] = allItems(t).map { (y: Found) -> Stop in y.it }.filter { (s: Stop) -> Bool in s.id != x.it.id }
        XCTAssertEqual(rest, before, "原本的站一個字都不能動")
    }
}
