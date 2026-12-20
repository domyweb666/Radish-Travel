// MapFit.swift：地圖真正看得到的範圍、號碼圓點會疊到才併、疊到房子就錯開、「住的地方」字牌放哪邊。
// 座標用首爾附近的數字手刻，跟 seoul.json 無關。SwiftUI 版才有，mobile/tests/ 沒有對應的。
import XCTest

@testable import RadishCore

/// 住明洞
private let HOME: MapDotIn = MapDotIn(key: "home", num: 0, lat: 37.5636, lng: 126.985)
/// 這趟分頁最上面那張：扁長形，右上角有膠囊蓋住 42 點
private let TRIP_W: Double = 362
private let TRIP_H: Double = 136
private let TRIP_TOP: Double = 42

private func pt(_ num: Int, _ lat: Double, _ lng: Double) -> MapDotIn {
    return MapDotIn(key: "p\(num)", num: num, lat: lat, lng: lng)
}

private func tripFit(_ stops: [MapDotIn], top: Double = TRIP_TOP) throws -> MapFit {
    return try XCTUnwrap(
        mapFit(
            [HOME] + stops, width: TRIP_W, height: TRIP_H, padLat: 2.6, padLng: 1.5, minSpan: 0.01, top: top))
}

/// 一度 1000 點的地圖，正中間是住的地方。測併和錯開用，差 0.001 度就是 1 點
private func flatFit(top: Double = 0) -> MapFit {
    return MapFit(
        centerLat: HOME.lat, centerLng: HOME.lng, ptLat: 1000, ptLng: 1000, width: 360, height: 150, top: top)
}

/// 從房子往右、往下幾點的一站
private func near(_ num: Int, _ right: Double, _ down: Double) -> MapDotIn {
    return pt(num, HOME.lat - down / 1000, HOME.lng + right / 1000)
}

/// 挪完之後，圓點正中間離房子幾點
private func spot(_ d: MapPlaced, _ fit: MapFit) -> (x: Double, y: Double) {
    return (x: fit.x(d.group.lng) + d.dx - fit.x(HOME.lng), y: fit.y(d.group.lat) + d.dy - fit.y(HOME.lat))
}

final class MapFitTests: XCTestCase {
    /* ---------- 看得到哪一塊 ---------- */

    func test範圍跟地圖同一個寬高比_經度有乘cos() throws {
        // 南北差得多、東西差得少：高度先滿，東西向要放寬
        let fit: MapFit = try tripFit([pt(1, 37.60, 126.990)], top: 0)
        XCTAssertEqual(fit.ptLng / fit.ptLat, cos(37.5818 * Double.pi / 180), accuracy: 0.0001)
        XCTAssertEqual(fit.spanLat, 0.0364 * 2.6, accuracy: 0.0001)
        XCTAssertGreaterThan(fit.spanLng, 0.005 * 1.5 * 10)
        // 東西差得多：寬度先滿
        let wide: MapFit = try tripFit([pt(1, 37.5636, 127.10)], top: 0)
        XCTAssertEqual(wide.spanLng, 0.115 * 1.5, accuracy: 0.0001)
    }

    func test只有一個點_至少看一小塊_沒有點是nil() throws {
        let fit: MapFit = try tripFit([])
        XCTAssertEqual(max(fit.spanLat, fit.spanLng) >= 0.01, true)
        XCTAssertGreaterThan(fit.ptLat, 0)
        XCTAssertNil(mapFit([], width: 360, height: 136, padLat: 2.6, padLng: 1.5, minSpan: 0.01, top: 0))
    }

    func test上面有膠囊_點和房子整顆都在膠囊下面_也沒出去() throws {
        let lists: [[MapDotIn]] = [
            [pt(1, 37.5796, 126.9770)], [pt(1, 37.4980, 127.0276)], [pt(1, 37.5700, 127.0000), pt(2, 37.5560, 126.9230)],
            [],
        ]
        for stops in lists {
            let fit: MapFit = try tripFit(stops)
            for p in [HOME] + stops {
                XCTAssertGreaterThanOrEqual(fit.y(p.lat) - MAP_DOT / 2, TRIP_TOP)
                XCTAssertLessThanOrEqual(fit.y(p.lat) + MAP_DOT / 2, TRIP_H)
                XCTAssertGreaterThanOrEqual(fit.x(p.lng) - MAP_DOT / 2, 0)
                XCTAssertLessThanOrEqual(fit.x(p.lng) + MAP_DOT / 2, TRIP_W)
            }
        }
    }

    /* ---------- 併 ---------- */

    func test座標一樣的併成一顆() {
        let out: [MapDotGroup] = mapMerge([near(1, 60, 0), near(2, 60, 0), near(3, -60, 0)], flatFit(), em: 12)
        XCTAssertEqual(out.map { (g: MapDotGroup) -> String in g.label }, ["1–2", "3"])
    }

    func test很近會疊到的併_剛好不疊的不併() {
        // 圓點 24 點寬、中間要空 2 點：差 25 點會疊，差 27 點不會
        let hit: [MapDotGroup] = mapMerge([near(1, 60, 0), near(2, 85, 0)], flatFit(), em: 12)
        XCTAssertEqual(hit.count, 1)
        XCTAssertEqual(hit[0].lng, HOME.lng + 0.0725, accuracy: 0.000001)
        XCTAssertEqual(mapMerge([near(1, 60, 0), near(2, 87, 0)], flatFit(), em: 12).count, 2)
        XCTAssertEqual(mapMerge([near(1, 60, 0), near(2, 60, 27)], flatFit(), em: 12).count, 2)
    }

    func test併完變寬又疊到旁邊的_再併一次_號碼照順序() {
        // 4 和 2 先併成「2、4」，變寬了碰到 3，再併成「2–4」
        let out: [MapDotGroup] = mapMerge([near(2, 60, 0), near(3, 92, 0), near(4, 66, 0)], flatFit(), em: 12)
        XCTAssertEqual(out.count, 1)
        XCTAssertEqual(out[0].label, "2–4")
        XCTAssertEqual(out[0].keys, ["p2", "p3", "p4"])
    }

    func test扁長形地圖_照真正看得到的範圍併() throws {
        // 南北拉很開，東西向被系統放寬：1 和 2 的經度差佔點的範圍一大半，畫出來其實疊在一起
        let stops: [MapDotIn] = [pt(1, 37.5800, 126.9850), pt(2, 37.5800, 126.9890)]
        let fit: MapFit = try tripFit(stops)
        let out: [MapDotGroup] = mapMerge(stops, fit, em: 12)
        XCTAssertEqual(out.map { (g: MapDotGroup) -> String in g.label }, ["1–2"])
    }

    /* ---------- 跟住的地方錯開 ---------- */

    func test跟住的地方同一個座標_往旁邊挪一顆_字牌還在() {
        let fit: MapFit = flatFit()
        let scene: MapScene = mapScene([near(1, 0, 0), near(2, 0, 60)], home: HOME, fit, em: 12)
        let at: (x: Double, y: Double) = spot(scene.dots[0], fit)
        XCTAssertEqual(at.x, -26, accuracy: 0.001)
        XCTAssertEqual(at.y, 0, accuracy: 0.001)
        XCTAssertEqual(scene.dots[1].dx, 0, accuracy: 0.001)
        XCTAssertEqual(scene.tag, .right)
    }

    func test離住的地方夠遠就不挪() {
        let scene: MapScene = mapScene([near(1, 27, 0), near(2, 0, -40)], home: HOME, flatFit(), em: 12)
        for d in scene.dots {
            XCTAssertEqual(d.dx, 0, accuracy: 0.001)
            XCTAssertEqual(d.dy, 0, accuracy: 0.001)
        }
        // 右邊有一顆，字牌換到左邊
        XCTAssertEqual(scene.tag, .left)
    }

    func test左右都有號碼_字牌收掉() {
        let scene: MapScene = mapScene([near(1, 40, 0), near(2, -40, 0)], home: HOME, flatFit(), em: 12)
        XCTAssertEqual(scene.tag, .hidden)
    }

    func test左邊被佔了_挪到右邊_不疊到別顆() {
        let fit: MapFit = flatFit()
        let scene: MapScene = mapScene([near(1, 0, 0), near(2, -30, 0)], home: HOME, fit, em: 12)
        XCTAssertEqual(spot(scene.dots[0], fit).x, 26, accuracy: 0.001)
    }

    func test這趟那張小地圖_挪完也沒有一顆蓋到房子或跑進膠囊下面() throws {
        // 第 2 站跟住的地方同一個座標，第 3 站就在旁邊
        let stops: [MapDotIn] = [
            pt(1, 37.5340, 126.9940), pt(2, 37.5636, 126.985), pt(3, 37.5512, 126.9882), pt(4, 37.5640, 126.9830),
        ]
        let fit: MapFit = try tripFit(stops)
        let scene: MapScene = mapScene(stops, home: HOME, fit, em: 16)
        for d in scene.dots {
            let at: (x: Double, y: Double) = spot(d, fit)
            XCTAssertGreaterThanOrEqual((at.x * at.x + at.y * at.y).squareRoot(), MAP_DOT, d.group.label)
            XCTAssertGreaterThanOrEqual(at.y + fit.y(HOME.lat) - MAP_DOT / 2, TRIP_TOP - 0.001, d.group.label)
        }
        let nums: [Int] = scene.dots.flatMap { (d: MapPlaced) -> [Int] in d.group.nums }
        XCTAssertEqual(nums.sorted(), [1, 2, 3, 4], "每一站的號碼都要在")
    }
}
