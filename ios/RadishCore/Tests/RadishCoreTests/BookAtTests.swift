// 2026-12-24 介面重新規劃片 2：訂好的站自己記的時間（Stop.bookAt）。舊檔讀得進來、存了再讀一樣、只有標訂好的站才顯示。
import XCTest

@testable import RadishCore

final class BookAtTests: XCTestCase {
    private func stop(_ id: String, book: Bool = true) -> Stop {
        var it: Stop = Stop(id: id, n: "測試餐廳", kr: "", s: .S, c: .eat)
        it.b = book
        it.mine = true
        return it
    }

    private func state(_ it: Stop) -> AppState {
        var t: Trip = Trip(start: "2027-01-08", days: 3, arrive: .pm, leave: .pm, people: 2)
        t.slots = [Slot(day: 2, part: .eve, items: [it])]
        var d: AppState = AppState()
        d.trip = t
        return d
    }

    func test舊檔沒有訂的時間_讀得進來() throws {
        let old: String = """
            {"trip":{"start":"2027-01-08","days":3,"arrive":"pm","leave":"pm","people":2,"flight":0,
            "slots":[{"day":2,"part":"eve","rest":false,"items":[
            {"id":"own1","n":"測試餐廳","kr":"","s":"S","c":"eat","status":"kept","swaps":0,"why":"","b":true,"mine":true}
            ]}]},"checks":{"b_own1":true}}
            """
        let d: AppState = try JSONDecoder().decode(AppState.self, from: Data(old.utf8))
        let it: Stop = try XCTUnwrap(d.trip?.slots.first?.items.first)
        XCTAssertNil(it.bookAt)
        XCTAssertTrue(stopBooked(it, d.checks))
        XCTAssertNil(bookedAt(it, d.checks))
    }

    func test訂的時間_存了再讀一樣() throws {
        var d: AppState = state(stop("own1"))
        d.checks[bookKey("own1")] = true
        XCTAssertEqual(setBookAt(&d, "own1", "18:30"), "「測試餐廳」記成 18:30，這是你自己記的時間。")
        let back: AppState = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.trip, d.trip)
        let it: Stop = try XCTUnwrap(back.trip?.slots.first?.items.first)
        XCTAssertEqual(it.bookAt, "18:30")
        XCTAssertEqual(bookedAt(it, back.checks), "18:30")
    }

    func test沒標訂好_不顯示時間() throws {
        var d: AppState = state(stop("own1"))
        _ = setBookAt(&d, "own1", "18:30")
        let it: Stop = try XCTUnwrap(d.trip?.slots.first?.items.first)
        XCTAssertNil(bookedAt(it, d.checks), "還沒標訂好")
        d.checks[bookKey("own1")] = true
        XCTAssertEqual(bookedAt(it, d.checks), "18:30")
        d.checks[bookKey("own1")] = false
        XCTAssertNil(bookedAt(it, d.checks), "改回還沒標訂好")
    }

    /// 訂好的那一站在第 2 天晚上
    func test訂的時間過了_接一句時間過了() throws {
        var d: AppState = state(stop("own1"))
        d.checks[bookKey("own1")] = true
        func said(_ phase: Phase, _ hour: Int, _ minute: Int = 0) throws -> String {
            let t: Trip = try XCTUnwrap(d.trip)
            let it: Stop = try XCTUnwrap(t.slots.first?.items.first)
            return bookedText(t, it, d.checks, ChatClock(phase: phase, hour: hour, minute: minute))
        }
        XCTAssertEqual(try said(.trip(day: 2), 23), "訂好了", "沒記時間")
        _ = setBookAt(&d, "own1", "18:30")
        XCTAssertEqual(try said(.trip(day: 2), 18, 29), "訂好了 18:30")
        XCTAssertEqual(try said(.trip(day: 2), 18, 30), "訂好了 18:30", "剛好那一分鐘不算過")
        XCTAssertEqual(try said(.trip(day: 2), 18, 31), "訂好了 18:30・時間過了")
        XCTAssertEqual(try said(.trip(day: 1), 23), "訂好了 18:30", "還沒到那一天")
        XCTAssertEqual(try said(.trip(day: 3), 9), "訂好了 18:30・時間過了", "隔天")
        XCTAssertEqual(try said(.plan(daysToGo: 3), 23), "訂好了 18:30", "還沒出發")
        XCTAssertEqual(try said(.done, 23), "訂好了 18:30", "回來了")
        // 排在晚上的 0:30 是隔天凌晨，晚上 8 點還沒過
        _ = setBookAt(&d, "own1", "0:30")
        XCTAssertEqual(try said(.trip(day: 2), 20), "訂好了 0:30")
        XCTAssertEqual(try said(.trip(day: 2), 24, 30), "訂好了 0:30", "過了半夜還算第 2 天")
        XCTAssertEqual(try said(.trip(day: 2), 25), "訂好了 0:30・時間過了")
        d.checks[bookKey("own1")] = false
        let t: Trip = try XCTUnwrap(d.trip)
        let it: Stop = try XCTUnwrap(t.slots.first?.items.first)
        XCTAssertFalse(bookedPast(t, it, d.checks, ChatClock(phase: .trip(day: 3), hour: 9, minute: 0)), "沒標訂好")
    }

    func test拿掉時間_找不到那一站() throws {
        var d: AppState = state(stop("own1"))
        d.checks[bookKey("own1")] = true
        _ = setBookAt(&d, "own1", "9:05")
        XCTAssertEqual(setBookAt(&d, "own1", nil), "「測試餐廳」記的時間拿掉了。")
        XCTAssertNil(d.trip?.slots.first?.items.first?.bookAt)
        XCTAssertNil(setBookAt(&d, "nobody", "9:05"))
    }

    func test記時間不動順序() throws {
        var first: Stop = stop("own1")
        first.n = "第一站"
        var second: Stop = stop("own2")
        second.n = "第二站"
        var d: AppState = state(first)
        d.trip?.slots[0].items.append(second)
        d.checks[bookKey("own2")] = true
        _ = setBookAt(&d, "own2", "7:00")
        let ids: [String] = try XCTUnwrap(d.trip).slots[0].items.map { (it: Stop) -> String in it.id }
        XCTAssertEqual(ids, ["own1", "own2"], "時間比較早也不往前排")
    }

    func test打的字認成幾點幾分() {
        XCTAssertEqual(parseBookAt("18:30"), "18:30")
        XCTAssertEqual(parseBookAt(" 18：30 "), "18:30")
        XCTAssertEqual(parseBookAt("18.30"), "18:30")
        XCTAssertEqual(parseBookAt("1830"), "18:30")
        XCTAssertEqual(parseBookAt("930"), "9:30")
        XCTAssertEqual(parseBookAt("09:05"), "9:05")
        XCTAssertEqual(parseBookAt("18"), "18:00")
        XCTAssertEqual(parseBookAt("18點30分"), "18:30")
        XCTAssertEqual(parseBookAt("18點"), "18:00")
        XCTAssertNil(parseBookAt(""))
        XCTAssertNil(parseBookAt("25:00"))
        XCTAssertNil(parseBookAt("18:60"))
        XCTAssertNil(parseBookAt("晚上"))
        XCTAssertNil(parseBookAt("18:30:00"))
        XCTAssertNil(parseBookAt("12345"))
    }
}
