// 出發前的行李箱（Suitcase.swift）：放進去的有哪些、做完了沒。核對資料和檢查表用自己編的，只有最後一條對真的清單。
import XCTest

@testable import RadishCore

private func sStop(_ id: String, _ name: String, _ c: Cat = .sight, book: Bool = true) -> Stop {
    var it: Stop = Stop(
        id: id, n: name, kr: "", a: nil, s: .S, c: c, lat: nil, lng: nil,
        status: .kept, swaps: 0, why: "測試"
    )
    it.b = book
    return it
}

/// 三天，12/7 到。一天放一站
private func sTrip(_ stops: [Stop]) -> Trip {
    var slots: [Slot] = []
    for day in 1...3 {
        let items: [Stop] = day <= stops.count ? [stops[day - 1]] : []
        slots.append(Slot(day: day, part: .am, items: items))
    }
    return Trip(start: "2026-12-07", days: 3, arrive: .am, leave: .eve, people: 2, slots: slots)
}

private func sItem(_ id: String, _ group: CheckGroup, _ text: String) -> CheckItem {
    return CheckItem(id: id, group: group, text: text, status: "未核對", checked: "", source: "—")
}

final class SuitcaseTests: XCTestCase {
    private let dated: SeoulChecked = SeoulChecked(
        checked: "2026-11-25", facts: [:], drop: [], add: [], lunar: [:], holidays: [],
        dated: [
            DatedText(id: "c2", until: "2026-12-31", before: "K-ETA 不用辦：你 {start}到", after: "K-ETA 再查一次：你 {start}到")
        ])

    /// 行李排在要辦的中間，看順序有沒有分開
    private let list: [CheckItem] = [
        sItem("c1", .todo, "電子入境卡"),
        sItem("c2", .todo, "K-ETA"),
        sItem("c4", .pack, "轉接頭"),
        sItem("c5", .todo, "買好網卡"),
        sItem("x1", .pack, "雨傘：折的那種"),
    ]

    private let books: [Stop] = [
        sStop("g", "昌德宮與後苑"), sStop("walk", "不用訂的", book: false), sStop("m", "名店烤肉（挑一間）", .eat),
    ]

    private func box(_ stops: [Stop], _ checks: [String: Bool]) -> Suitcase {
        return suitcaseOf(sTrip(stops), checks, dated, list: list)
    }

    private func ids(_ items: [SuitcaseItem]) -> [String] {
        return items.map { (x: SuitcaseItem) -> String in x.id }
    }

    func test空的() {
        let s: Suitcase = box(books, [:])
        XCTAssertEqual(s, Suitcase(items: [], hasBooks: true, booksDone: false, allDone: false))
        XCTAssertEqual(suitcaseSpoken(s), "行李箱，還沒放東西。在下面打勾、標訂好，東西就會放進來。")
    }

    func test勾一件就放進去_取消就拿出來() {
        let s: Suitcase = box(books, ["c5": true])
        XCTAssertEqual(s.items, [SuitcaseItem(id: "c5", name: "網卡", kind: .sim)])
        XCTAssertFalse(s.booksDone)
        XCTAssertFalse(s.allDone)
        XCTAssertEqual(suitcaseSpoken(s), "行李箱，放進 1 件：網卡")
        XCTAssertTrue(box(books, ["c5": false]).items.isEmpty)
    }

    func test順序固定_先要先訂的再要辦的再行李() {
        let s: Suitcase = box(books, ["x1": true, "c4": true, "c5": true, "c1": true, "b_m": true, "b_g": true])
        XCTAssertEqual(ids(s.items), ["b_g", "b_m", "c1", "c5", "c4", "x1"])
        XCTAssertEqual(s.items[0].kind, .ticket)
        XCTAssertEqual(s.items[1], SuitcaseItem(id: "b_m", name: "名店烤肉", kind: .meal))
        XCTAssertEqual(s.items[5], SuitcaseItem(id: "x1", name: "雨傘", kind: .other), "沒配過名字的用第一個標點前面那段")
    }

    func test清單上沒有的勾不會放進去() {
        // 別趟留下來的勾、不用訂的站、期限內只是說明的 K-ETA
        let s: Suitcase = box(books, ["b_old": true, "b_walk": true, "c99": true, "c2": true])
        XCTAssertTrue(s.items.isEmpty)
    }

    func test同一站排兩次只放一件() {
        let s: Suitcase = box([sStop("g", "昌德宮與後苑"), sStop("g", "昌德宮與後苑")], ["b_g": true])
        XCTAssertEqual(ids(s.items), ["b_g"])
        XCTAssertTrue(s.booksDone)
    }

    func test要先訂的都標了_其他還沒() {
        XCTAssertFalse(box(books, ["b_g": true]).booksDone, "還有一站沒標")
        let s: Suitcase = box(books, ["b_g": true, "b_m": true])
        XCTAssertTrue(s.booksDone)
        XCTAssertFalse(s.allDone)
    }

    func test全部做完_取消一項就回到平常() {
        // c2 在期限內只是說明，不用勾
        var checks: [String: Bool] = [
            "b_g": true, "b_m": true, "c1": true, "c5": true, "c4": true, "x1": true,
        ]
        let s: Suitcase = box(books, checks)
        XCTAssertTrue(s.allDone)
        XCTAssertTrue(s.booksDone)
        XCTAssertEqual(s.items.count, 6)
        checks["c4"] = false
        XCTAssertFalse(box(books, checks).allDone)
        XCTAssertTrue(box(books, checks).booksDone)
    }

    func test沒有要先訂的站_不算都訂好了() {
        let none: [Stop] = [sStop("walk", "不用訂的", book: false)]
        let some: Suitcase = box(none, ["c1": true])
        XCTAssertFalse(some.hasBooks)
        XCTAssertFalse(some.booksDone)
        XCTAssertFalse(suitcaseHint(some).contains("訂"))
        let all: Suitcase = box(none, ["c1": true, "c5": true, "c4": true, "x1": true])
        XCTAssertFalse(all.booksDone)
        XCTAssertTrue(all.allDone, "清單上的都打勾了")
    }

    func test什麼都沒有要做_不算做完了() {
        let s: Suitcase = suitcaseOf(sTrip([]), [:], dated, list: [])
        XCTAssertFalse(s.allDone)
        XCTAssertFalse(s.booksDone)
    }

    func test過了期限的KETA要辦_勾了也放進去() {
        var t: Trip = sTrip([])
        t.start = "2027-01-05"
        let rest: [String: Bool] = ["c1": true, "c5": true, "c4": true, "x1": true]
        XCTAssertFalse(suitcaseOf(t, rest, dated, list: list).allDone)
        var all: [String: Bool] = rest
        all["c2"] = true
        let s: Suitcase = suitcaseOf(t, all, dated, list: list)
        XCTAssertTrue(s.allDone)
        XCTAssertEqual(ids(s.items), ["c1", "c2", "c5", "c4", "x1"])
    }

    func test畫不下只畫前幾樣_新放的換到最後一格() {
        let items: [SuitcaseItem] = (1...5).map { (i: Int) -> SuitcaseItem in
            SuitcaseItem(id: "i\(i)", name: "第 \(i) 樣", kind: .other)
        }
        XCTAssertEqual(ids(suitcaseShown(items, 6, latest: "i5")), ["i1", "i2", "i3", "i4", "i5"])
        XCTAssertEqual(ids(suitcaseShown(items, 3, latest: nil)), ["i1", "i2", "i3"])
        XCTAssertEqual(ids(suitcaseShown(items, 3, latest: "i2")), ["i1", "i2", "i3"])
        XCTAssertEqual(ids(suitcaseShown(items, 3, latest: "i5")), ["i1", "i2", "i5"])
        XCTAssertEqual(ids(suitcaseShown(items, 3, latest: "拿出來了")), ["i1", "i2", "i3"])
        XCTAssertTrue(suitcaseShown(items, 0, latest: "i5").isEmpty)
    }

    /// 箱子裡的短名字要是清單那一條原本就有的字，不多講。清單多了一條沒配圖示，這裡會提醒
    func test真的清單每一條都配了名字和圖示() {
        var checks: [String: Bool] = [:]
        for r in CHECKLIST { checks[r.id] = true }
        var t: Trip = sTrip([])
        // 2030 年：K-ETA 過了期限，也要辦
        t.start = "2030-01-05"
        let s: Suitcase = suitcaseOf(t, checks)
        XCTAssertEqual(s.items.count, CHECKLIST.count)
        for x in s.items {
            let text: String = CHECKLIST.first { (r: CheckItem) -> Bool in r.id == x.id }?.text ?? ""
            XCTAssertTrue(text.contains(x.name), "\(x.id) 的「\(x.name)」不是原句的字：\(text)")
            XCTAssertNotEqual(x.kind, .other, "\(x.id) 還沒配圖示")
        }
    }
}
