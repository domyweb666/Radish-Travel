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
        XCTAssertTrue(harvestRows(0).isEmpty)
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

    func test超過24顆只畫24顆_數字照實() {
        let items: [BasketItem] = (0..<30).map { (i: Int) -> BasketItem in item("站\(i)", "嗯", ["p\(i)"]) }
        let h: Harvest = harvestOf(items)
        XCTAssertEqual(h.stops, 30)
        XCTAssertEqual(h.lines, 30)
        XCTAssertEqual(h.photos, 30)
        let rows: [[Int]] = harvestRows(items.count)
        XCTAssertEqual(rows.count, 4)
        XCTAssertEqual(rows.flatMap { (r: [Int]) -> [Int] in r }, Array(0..<24))
    }

    func test每一排不超過一排的顆數_每顆都排到() {
        for n in 1...HARVEST_MAX {
            let rows: [[Int]] = harvestRows(n)
            XCTAssertEqual(rows.flatMap { (r: [Int]) -> [Int] in r }, Array(0..<n))
            for row in rows {
                XCTAssertLessThanOrEqual(row.count, harvestColumns(n))
            }
        }
    }

    func test落下的先後差不超過指定的秒數() {
        XCTAssertEqual(harvestDelay(0, 1, 0.55), 0)
        XCTAssertEqual(harvestDelay(0, 10, 0.55), 0)
        XCTAssertEqual(harvestDelay(9, 10, 0.55), 0.55, accuracy: 0.0001)
        XCTAssertEqual(harvestDelay(23, 30, 0.55), 0.55, accuracy: 0.0001)
        XCTAssertLessThan(harvestDelay(4, 10, 0.55), harvestDelay(5, 10, 0.55))
    }
}
