// 這趟的回顧數什麼（Harvest.swift）
import XCTest

@testable import RadishCore

final class HarvestTests: XCTestCase {
    private func item(_ n: String, _ say: String? = nil, _ photos: [String]? = nil) -> BasketItem {
        return BasketItem(id: nil, n: n, s: .S, c: .cafe, say: say, photos: photos)
    }

    func test數去過的_寫的_照片() {
        let h: Harvest = harvestOf([
            item("景福宮", "下雨也好看", ["a", "b"]),
            item("廣藏市場"),
            item("北村", "腿很痠", ["c"]),
        ])
        XCTAssertEqual(h.stops, 3)
        XCTAssertEqual(h.lines, 2)
        XCTAssertEqual(h.photos, 3)
        XCTAssertEqual(h.longest, HarvestLine(index: 0, name: "景福宮", say: "下雨也好看"))
    }

    func test沒有照片沒有寫() {
        let h: Harvest = harvestOf([item("景福宮"), item("北村", nil, [])])
        XCTAssertEqual(h, Harvest(stops: 2, lines: 0, photos: 0, longest: nil))
    }

    func test一站都沒有() {
        XCTAssertEqual(harvestOf([]), Harvest(stops: 0, lines: 0, photos: 0, longest: nil))
    }

    func test只有空白的不算_前後空白不算長度() {
        let h: Harvest = harvestOf([
            item("景福宮", "  \n　"),
            item("廣藏市場", "   好吃      "),
            item("北村", "腿很痠"),
        ])
        XCTAssertEqual(h.lines, 2)
        XCTAssertEqual(h.longest, HarvestLine(index: 2, name: "北村", say: "腿很痠"))
    }

    func test一樣長取先去的() {
        let h: Harvest = harvestOf([item("甲", "好"), item("乙", "很好吃"), item("丙", "很好看")])
        XCTAssertEqual(h.longest?.index, 1)
    }

    func test超過上限只畫前面幾張_數字照實() {
        let items: [BasketItem] = (0..<30).map { (i: Int) -> BasketItem in item("站\(i)", "嗯", ["p\(i)"]) }
        let h: Harvest = harvestOf(items)
        XCTAssertGreaterThan(items.count, HARVEST_MAX)
        XCTAssertEqual(h.stops, 30)
        XCTAssertEqual(h.lines, 30)
        XCTAssertEqual(h.photos, 30)
    }

    /* ---------- 這趟記的花費（2026-12-30 客群模擬第三輪） ---------- */

    private func seoulTrip() -> Trip {
        let draft: TripDraft = TripDraft(city: "seoul", start: "2026-12-01", days: 3, arrive: .pm, leave: .pm, people: 2)
        return generate(draft, defaultSettings())
    }

    func test沒記花費_沒留整趟_那一格不畫() {
        XCTAssertNil(harvestSpend(nil))
        XCTAssertNil(harvestSpend(seoulTrip()))
    }

    func test只記台幣_就是加起來_不寫約() throws {
        var trip: Trip = seoulTrip()
        _ = addSpend(&trip, 260, "門票", 1, cur: .twd)
        _ = addSpend(&trip, 820, "晚餐", 2, cur: .twd)
        let x: HarvestSpend = try XCTUnwrap(harvestSpend(trip))
        XCTAssertEqual(x.amount, money(1080))
        XCTAssertEqual(x.label, "這趟記的花費")
    }

    func test有韓元_換成台幣寫約_講照誰的匯率() throws {
        var trip: Trip = seoulTrip()
        _ = addSpend(&trip, 10000, "午餐", 1)
        _ = addSpend(&trip, 500, "車票", 1, cur: .twd)
        let est: HarvestSpend = try XCTUnwrap(harvestSpend(trip))
        XCTAssertTrue(est.amount.hasPrefix("約 "), est.amount)
        XCTAssertTrue(est.label.contains(rateFromText(false)), "沒填匯率要寫照估的匯率算：\(est.label)")
        trip.rate = 25
        let own: HarvestSpend = try XCTUnwrap(harvestSpend(trip))
        XCTAssertEqual(own.amount, "約 " + money(750))
        XCTAssertTrue(own.label.contains(rateFromText(true)), own.label)
    }

    func test落下的先後差不超過指定的秒數() {
        XCTAssertEqual(harvestDelay(0, 1, 0.55), 0)
        XCTAssertEqual(harvestDelay(0, 10, 0.55), 0)
        XCTAssertEqual(harvestDelay(6, 7, 0.55), 0.55, accuracy: 0.0001)
        XCTAssertEqual(harvestDelay(6, 30, 0.55), 0.55, accuracy: 0.0001)
        XCTAssertLessThan(harvestDelay(4, 10, 0.55), harvestDelay(5, 10, 0.55))
    }
}
