// 2026-12-20 手感修正第 7 項：去過的地方，地圖上的蘿蔔照去過幾趟分三級大小。
import XCTest

@testable import RadishCore

final class WorldRadishTests: XCTestCase {
    /// 收起來 n 趟，每趟去過一站；現在沒有排好的行程
    private func state(_ n: Int) -> AppState {
        var d: AppState = AppState()
        d.settings = defaultSettings()
        let item: BasketItem = BasketItem(n: "景福宮", s: .L, c: .sight)
        d.baskets = (0..<n).map { (i: Int) -> Basket in
            Basket(id: "b\(i)", title: "首爾 5 天", items: [item], start: "2025-05-01", days: 5)
        }
        return d
    }

    func test蘿蔔大小_一趟_兩趟_三趟以上() {
        XCTAssertEqual(worldRadishSize(1), .small)
        XCTAssertEqual(worldRadishSize(2), .medium)
        XCTAssertEqual(worldRadishSize(3), .large)
        XCTAssertEqual(worldRadishSize(10), .large)
    }

    func test蘿蔔大小_從存檔算() throws {
        let want: [(Int, WorldRadishSize)] = [(1, .small), (2, .medium), (3, .large), (10, .large)]
        for (n, size) in want {
            let city: WorldCity = try XCTUnwrap(worldOf(state(n)).first?.cities.first)
            XCTAssertEqual(city.trips.count, n)
            XCTAssertEqual(worldRadishSize(city.trips.count), size, "去過 \(n) 趟")
            XCTAssertEqual(worldCityLine(city), "首爾，去過 \(n) 趟")
        }
    }

    func test沒去過的城市沒有蘿蔔() {
        XCTAssertTrue(worldOf(state(0)).isEmpty)
    }

    func test現在這趟有去過的站也算一趟() throws {
        var d: AppState = state(1)
        let draft: TripDraft = TripDraft(city: "seoul", start: "2026-12-01", days: 3, arrive: .pm, leave: .pm, people: 1)
        var trip: Trip = generate(draft, defaultSettings())
        d.trip = trip
        let before: WorldCity = try XCTUnwrap(worldOf(d).first?.cities.first)
        XCTAssertEqual(worldRadishSize(before.trips.count), .small, "排好了還沒去，不算")

        let found: Found = try XCTUnwrap(allItems(trip).first)
        trip.slots[found.si].items[found.ii].status = .pulled
        d.trip = trip
        let after: WorldCity = try XCTUnwrap(worldOf(d).first?.cities.first)
        XCTAssertEqual(worldRadishSize(after.trips.count), .medium)
        XCTAssertEqual(worldCityLine(after), "首爾，去過 2 趟")
    }
}
