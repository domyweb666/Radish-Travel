// 第三輪客群模擬 F 包：聊天 AI 講的和做的要一樣（2026-12-30）。
// 聊天加站、換站可以帶要先訂，多一個動作 book；移站時須知寫那天星期幾休要提醒。送給後端的欄位在 ServerTests。
import XCTest

@testable import RadishCore

final class PersonaR3ChatTests: XCTestCase {
    private func stop(_ id: String, _ n: String, _ c: Cat = .sight, ai: Bool? = true) -> Stop {
        return Stop(
            id: id, n: n, kr: "", a: nil, s: .S, c: c, lat: 34.34, lng: 134.05, status: .kept, swaps: 0, why: "", ai: ai)
    }

    /// 高松 3 天，2027-04-11（日）出發：第 2 天星期一、第 3 天星期二
    private func takamatsu() -> Trip {
        var d: TripDraft = TripDraft(start: "2027-04-11", days: 3, arrive: .am, leave: .eve, people: 2)
        d.city = "takamatsu"
        d.cityInfo = CityInfo(key: "takamatsu", name: "高松", country: "日本", lat: 34.34, lng: 134.05, cc: "JP")
        return blankTrip(d)
    }

    private func put(_ t: inout Trip, _ day: Int, _ part: Part, _ items: [Stop]) throws {
        let si: Int = try XCTUnwrap(slotAt(t, day, part))
        t.slots[si].items = items
        t.slots[si].rest = false
    }

    private func items(_ t: Trip, _ day: Int, _ part: Part) -> [Stop] {
        guard let si = slotAt(t, day, part) else { return [] }
        return t.slots[si].items
    }

    private func place(_ n: String, book: Any? = nil) -> [String: Any] {
        var p: [String: Any] = ["n": n, "kr": "", "c": "fun", "s": "S", "tip": "", "lat": 34.34, "lng": 134.05]
        if let b = book { p["book"] = b }
        return p
    }

    /* ---------- 加站、換站帶要先訂 ---------- */

    func test聊天加的站帶要先訂_進行李箱那一套() throws {
        var t: Trip = takamatsu()
        var seeds: [Seed] = []
        let ops: [Any] = [
            ["op": "add", "day": 2, "part": "am", "place": place("接駁巴士", book: true)] as [String: Any],
            ["op": "add", "day": 2, "part": "am", "place": place("沒說要訂的")] as [String: Any],
            // 不是 true 的都不算：舊後端不回、AI 亂寫
            ["op": "add", "day": 2, "part": "am", "place": place("寫成字的", book: "true")] as [String: Any],
            ["op": "add", "day": 2, "part": "am", "place": place("寫成否的", book: false)] as [String: Any],
        ]
        let r: (changes: [String], notes: [String]) = applyOps(&t, &seeds, ops)
        XCTAssertEqual(r.changes.count, 4)
        XCTAssertEqual(r.notes, [])
        let got: [Stop] = items(t, 2, .am)
        XCTAssertEqual(got.map { (it: Stop) -> Bool? in it.mustBook }, [true, nil, nil, nil])
        XCTAssertEqual(got.map { (it: Stop) -> Bool in needsBook(it) }, [true, false, false, false])
        XCTAssertTrue(tripHasBooks(t))
        XCTAssertNil(got[0].b, "跟排整趟時 AI 標的一樣，只記 mustBook")
        XCTAssertEqual(got[0].ai, true)
    }

    func test聊天換的站也帶要先訂() throws {
        var t: Trip = takamatsu()
        try put(&t, 2, .pm, [stop("a", "甲")])
        var seeds: [Seed] = []
        let ops: [Any] = [["op": "replace", "id": "a", "with": place("要訂的店", book: true)] as [String: Any]]
        XCTAssertEqual(applyOps(&t, &seeds, ops).notes, [])
        let got: Stop = try XCTUnwrap(items(t, 2, .pm).first)
        XCTAssertEqual(got.n, "要訂的店")
        XCTAssertEqual(got.mustBook, true)
    }

    func test地點寫回JSON_要先訂跟著走_舊的沒這欄照讀() throws {
        var p: AiPlace = AiPlace(n: "接駁巴士")
        XCTAssertNil(p.book)
        let bare: [String: Any] = opJSON(.add(day: 1, part: .pm, id: nil, place: p))
        XCTAssertNil((bare["place"] as? [String: Any])?["book"], "沒標的不寫這一欄")
        p.book = true
        let o: [String: Any] = opJSON(.add(day: 1, part: .pm, id: nil, place: p))
        XCTAssertEqual((o["place"] as? [String: Any])?["book"] as? Bool, true)
        let old: Data = Data("{\"n\":\"甲\"}".utf8)
        XCTAssertNil(try JSONDecoder().decode(AiPlace.self, from: old).book)
    }

    /* ---------- book：對現有的站標、拿掉 ---------- */

    func test標要先訂和拿掉_直接改_講得出改了什麼() throws {
        var t: Trip = takamatsu()
        var mine: Stop = stop("m1", "朋友訂的店", .eat, ai: nil)
        mine.mine = true
        var locked: Stop = stop("b", "乙")
        locked.lock = true
        var been: Stop = stop("c", "丙")
        been.status = .pulled
        try put(&t, 2, .am, [stop("a", "甲"), mine, locked, been])
        var seeds: [Seed] = []
        func mark(_ id: String, _ on: Any? = true) -> [String: Any] {
            var o: [String: Any] = ["op": "book", "id": id]
            if let on = on { o["on"] = on }
            return o
        }
        // 不搬站，所以自己加的也直接改，不用按套用；鎖住的、去過的也能標
        for id in ["a", "m1", "b", "c"] { XCTAssertEqual(opLevel(t, mark(id)), OpLevel.direct) }
        XCTAssertEqual(splitOps(t, [mark("m1")]).confirm.count, 0)
        XCTAssertEqual(opLine(t, mark("a")), "「甲」標成要先訂")
        XCTAssertEqual(opLine(t, mark("a", false)), "「甲」不用先訂了")

        // on 沒給當成要標
        let on: (changes: [String], notes: [String]) = applyOps(
            &t, &seeds, [mark("a", nil), mark("m1"), mark("b"), mark("c")])
        XCTAssertEqual(on.changes, ["「甲」標成要先訂", "「朋友訂的店」標成要先訂", "「乙」標成要先訂", "「丙」標成要先訂"])
        XCTAssertEqual(on.notes, [])
        XCTAssertTrue(items(t, 2, .am).allSatisfy { (it: Stop) -> Bool in it.mustBook == true && needsBook(it) })
        XCTAssertEqual(items(t, 2, .am).map { (it: Stop) -> String in it.id }, ["a", "m1", "b", "c"], "站不動")

        // 已經標了再標：不說改了，講原因
        let again: (changes: [String], notes: [String]) = applyOps(&t, &seeds, [mark("a")])
        XCTAssertEqual(again.changes, [])
        XCTAssertEqual(again.notes, ["「甲」本來就標要先訂了"])

        let off: (changes: [String], notes: [String]) = applyOps(&t, &seeds, [mark("a", false), mark("zz")])
        XCTAssertEqual(off.changes, ["「甲」不用先訂了"])
        XCTAssertEqual(off.notes, ["找不到要標要先訂的那一站"])
        let a: Stop = try XCTUnwrap(findItem(t, "a")?.it)
        XCTAssertNil(a.mustBook)
        XCTAssertFalse(needsBook(a))
        XCTAssertEqual(applyOps(&t, &seeds, [mark("a", false)]).notes, ["「甲」本來就沒有標要先訂"])
    }

    func test資料包寫要先訂的站_用講的拿不掉() throws {
        let p: Place = try XCTUnwrap(PLACES.first { (x: Place) -> Bool in x.b == true })
        let d: TripDraft = TripDraft(city: "seoul", start: "2026-12-04", days: 3, arrive: .am, leave: .eve, people: 2)
        var t: Trip = blankTrip(d)
        try put(&t, 2, .am, [planToStop(p, "")])
        var seeds: [Seed] = []
        let off: [Any] = [["op": "book", "id": p.id, "on": false] as [String: Any]]
        let r: (changes: [String], notes: [String]) = applyOps(&t, &seeds, off)
        XCTAssertEqual(r.changes, [])
        XCTAssertEqual(r.notes, ["「\(p.n)」資料上寫要先訂，拿不掉"])
        XCTAssertTrue(needsBook(try XCTUnwrap(findItem(t, p.id)?.it)))
    }

    /* ---------- 移站：須知寫星期幾休 ---------- */

    func test須知裡的星期幾休_看得出來才算() {
        XCTAssertEqual(tipShutDays("通常週一休（估），要先訂時段票"), ["一"])
        XCTAssertEqual(tipShutDays("春天通常週二休館"), ["二"])
        XCTAssertEqual(tipShutDays("星期一、二公休，禮拜天不開"), ["一", "二", "日"])
        XCTAssertEqual(tipShutDays("週三和週四定休"), ["三", "四"])
        XCTAssertEqual(tipShutDays("周日通常休息"), ["日"])
        for s in [
            "每月第三個週一休", "隔週二休", "不定休，去之前查一下", "週一也有開", "週一不休", "週六日人多，早點去",
            "搭約 14:20 的船回高松（估）", "",
        ] {
            XCTAssertEqual(tipShutDays(s), [], s)
        }
    }

    func test移到須知寫休的那天_提醒一句_沒日期和看不出來的不講() throws {
        var t: Trip = takamatsu()
        var museum: Stop = stop("a", "地中美術館", .art)
        museum.tip = "通常週一休（估）"
        var pack: Stop = stop("b", "豐島美術館", .art, ai: nil)
        pack.aiTip = "春天通常週二休"
        let plain: Stop = stop("c", "紅南瓜")
        try put(&t, 3, .am, [museum, pack, plain])
        XCTAssertEqual(tipShutLine(t, museum, 2), "須知寫週一休（估的，沒核對過），第 2 天剛好是週一。去之前查一下。")
        XCTAssertNil(tipShutLine(t, museum, 3))
        XCTAssertNil(tipShutLine(t, museum, 1))
        XCTAssertNotNil(tipShutLine(t, pack, 3), "AI 排整趟時寫在資料包地點上的那句也看")
        XCTAssertNil(tipShutLine(t, pack, 2))
        for day in 1...3 { XCTAssertNil(tipShutLine(t, plain, day)) }
        XCTAssertNil(tipShutLine(t, museum, 0))
        XCTAssertNil(tipShutLine(t, museum, 4))
        t.start = ""
        XCTAssertNil(tipShutLine(t, museum, 2), "還沒選日期，不知道星期幾")
    }
}
