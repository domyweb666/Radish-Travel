// 換一版、AI 改完之後的標記（TripMarks.swift）
import XCTest

@testable import RadishCore

final class TripMarksTests: XCTestCase {
    private func trip() -> Trip {
        var t: Trip = generate(
            TripDraft(city: "seoul", start: "2027-03-10", days: 4, arrive: .am, leave: .eve, people: 2),
            defaultSettings())
        t.id = "t1"
        return t
    }

    /// 第一站換成別的時段，回那一站的代號和新的天
    private func moveFirst(_ t: inout Trip) throws -> (id: String, day: Int) {
        let x: Found = try XCTUnwrap(allItems(t).first)
        XCTAssertNil(moveItem(&t, x.it.id, 3, .pm))
        return (id: x.it.id, day: 3)
    }

    private func fake(_ id: String) -> Stop {
        return Stop(id: id, n: "新的一站", kr: "", s: .S, c: .cafe)
    }

    func test沒動的不標() {
        let t: Trip = trip()
        XCTAssertTrue(stopMarks(t, t).isEmpty)
        XCTAssertNil(TripMarks(t, t, .shuffle))
    }

    func test新的標換了_換時段的標移了_其他不標() throws {
        let a: Trip = trip()
        var b: Trip = a
        let moved = try moveFirst(&b)
        let si: Int = try XCTUnwrap(slotAt(b, 2, .pm))
        b.slots[si].items.append(fake("new1"))
        let marks: [String: StopMark] = stopMarks(a, b)
        XCTAssertEqual(marks, [moved.id: .moved, "new1": .swapped])
        let m: TripMarks = try XCTUnwrap(TripMarks(a, b, .shuffle))
        XCTAssertEqual(m.days, [2, 3])
        XCTAssertEqual(m.word("new1"), "換了")
        XCTAssertEqual(m.word(moved.id), "移了")
        XCTAssertNil(m.word("沒這一站"))
    }

    func test拿掉的站不記() throws {
        let a: Trip = trip()
        var b: Trip = a
        let x: Found = try XCTUnwrap(allItems(b).first)
        b.slots[x.si].items.remove(at: x.ii)
        XCTAssertNil(TripMarks(a, b, .ai))
    }

    func testAI改的都寫剛改_一天只亮一次() throws {
        let a: Trip = trip()
        var b: Trip = a
        let moved = try moveFirst(&b)
        var m: TripMarks = try XCTUnwrap(TripMarks(a, b, .ai))
        XCTAssertEqual(m.word(moved.id), "剛改")
        XCTAssertTrue(m.shouldFlash(3))
        XCTAssertFalse(m.shouldFlash(4), "那天沒改到")
        m.seen.insert(3)
        XCTAssertFalse(m.shouldFlash(3))
        let s: TripMarks = try XCTUnwrap(TripMarks(a, b, .shuffle))
        XCTAssertFalse(s.shouldFlash(3), "換一版是翻的，不亮")
    }

    func test寫一句不收_再改行程_換趟_復原就收掉() throws {
        let a: Trip = trip()
        var b: Trip = a
        _ = try moveFirst(&b)
        let m: TripMarks = try XCTUnwrap(nextMarks(nil, before: a, after: b, source: .shuffle))
        var noted: Trip = b
        noted.planMark = planMarkOf(b)
        let x: Found = try XCTUnwrap(allItems(noted).first)
        noted.slots[x.si].items[x.ii].say = "好吃"
        XCTAssertEqual(nextMarks(m, before: b, after: noted), m)
        var again: Trip = b
        let si: Int = try XCTUnwrap(slotAt(again, 2, .pm))
        again.slots[si].items.append(fake("new2"))
        XCTAssertNil(nextMarks(m, before: b, after: again))
        XCTAssertNil(nextMarks(m, before: b, after: a), "復原")
        var other: Trip = b
        other.id = "t2"
        XCTAssertNil(nextMarks(m, before: b, after: other), "換了一趟")
        XCTAssertNil(nextMarks(m, before: b, after: nil))
    }

    func test同一輪分兩步_兩步動到的都標() throws {
        let a: Trip = trip()
        var b: Trip = a
        let moved = try moveFirst(&b)
        let first: TripMarks = try XCTUnwrap(nextMarks(nil, before: a, after: b, source: .ai))
        var c: Trip = b
        let si: Int = try XCTUnwrap(slotAt(c, 2, .pm))
        c.slots[si].items.append(fake("new3"))
        let both: TripMarks = try XCTUnwrap(nextMarks(first, before: b, after: c, source: .ai, joined: true))
        XCTAssertEqual(both.stops, [moved.id: .moved, "new3": .swapped])
        let alone: TripMarks = try XCTUnwrap(nextMarks(first, before: b, after: c, source: .ai))
        XCTAssertEqual(alone.stops, ["new3": .swapped])
    }

    func test同一輪分兩步_亮過的天不再亮_又改到的才亮() throws {
        let a: Trip = trip()
        var b: Trip = a
        _ = try moveFirst(&b)
        var first: TripMarks = try XCTUnwrap(nextMarks(nil, before: a, after: b, source: .ai))
        first.seen = [1, 2, 3]
        var c: Trip = b
        let si: Int = try XCTUnwrap(slotAt(c, 2, .pm))
        c.slots[si].items.append(fake("new3"))
        let both: TripMarks = try XCTUnwrap(nextMarks(first, before: b, after: c, source: .ai, joined: true))
        XCTAssertEqual(both.seen, [1, 3])
        XCTAssertTrue(both.shouldFlash(2))
    }

    func test換一版講的站數_跟行程對得起來() throws {
        var d: AppState = AppState()
        d.settings = defaultSettings()
        d.trip = trip()
        let start: AppState = d
        let before: Trip = try XCTUnwrap(d.trip)
        let said: String? = reshuffleCurrent(&d)
        let after: Trip = try XCTUnwrap(d.trip)
        let gone: Int = replanGone(start, d).count
        let swapped: Int = stopMarks(before, after).values.filter { (m: StopMark) -> Bool in m == .swapped }.count
        if swapped > 0 {
            XCTAssertEqual(said, replanCountText(gone: gone, fresh: swapped) + "，條件一樣。")
            XCTAssertEqual(allItems(before).count - gone + swapped, allItems(after).count)
        } else {
            XCTAssertEqual(said, "移了 \(stopMarks(before, after).count) 站，條件一樣。")
        }
    }

    func test排不出別的版本_行程不動() throws {
        var d: AppState = AppState()
        d.settings = defaultSettings()
        // 三個時段都在路上，怎麼洗都一樣
        var t: Trip = generate(
            TripDraft(city: "seoul", start: "2027-03-10", days: 1, arrive: .eve, leave: .am, people: 2),
            defaultSettings())
        t.id = "t1"
        d.trip = t
        guard allItems(t).isEmpty else { throw XCTSkip("這個條件現在排得出站") }
        XCTAssertEqual(reshuffleCurrent(&d), NO_OTHER_PLAN)
        XCTAssertEqual(d.trip, t)
    }
}
