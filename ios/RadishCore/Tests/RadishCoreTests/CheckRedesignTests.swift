// 2026-12-09 檢查這趟改版（.uiux/06-改版研究 5-7、R02、R11、決定 7 與 10）：
// 要先訂的照急迫排、剛標的留在原位、開賣標籤、打電話的照資料寫、標訂好了可以只退那一個勾、只是說明的不算件數。
// 核對資料一律用自己編的，不靠 seoul-checked.json。
import XCTest

@testable import RadishCore

private func cStop(_ id: String, _ name: String, _ c: Cat = .sight) -> Stop {
    var it: Stop = Stop(
        id: id, n: name, kr: "", a: nil, s: .S, c: c, lat: nil, lng: nil,
        status: .kept, swaps: 0, why: "測試"
    )
    it.b = true
    return it
}

/// 空的五天，12/7（一）到 12/11（五）
private func cTrip() -> Trip {
    var slots: [Slot] = []
    for day in 1...5 {
        for part in PARTS {
            slots.append(Slot(day: day, part: part, items: []))
        }
    }
    return Trip(start: "2026-12-07", days: 5, arrive: .am, leave: .eve, people: 2, slots: slots)
}

private func cPut(_ t: inout Trip, _ day: Int, _ it: Stop) {
    guard let si = slotAt(t, day, .am) else {
        XCTFail("第 \(day) 天沒有上午")
        return
    }
    t.slots[si].items.append(it)
}

private func cFact(_ b: BookInfo, _ status: FactStatus = .official) -> PlaceFact {
    return PlaceFact(status: status, checked: "2026-11-25", src: [], book: b)
}

/// u 第 1 天（12/7）不知道什麼時候開賣
/// g 第 2 天（12/8）後苑：6 天前韓國 10 點開賣，網路賣到前一天，當天 9 點現場賣
/// m 第 3 天（12/9）2 天前開賣（12/7）
/// a 第 4 天（12/10）30 天前就開賣了
/// n 第 5 天（12/11）3 天前開賣（12/8）
private func cFacts(_ id: String) -> PlaceFact? {
    switch id {
    case "g":
        return cFact(
            BookInfo(
                how: "網路每場 50 張", url: "https://ticket.example.kr/web", opensDays: 6, opensAt: "10:00",
                onlineUntilDays: 1, onsiteAt: "09:00"))
    case "m":
        return cFact(BookInfo(how: "官網", url: "https://m.example.kr", opensDays: 2))
    case "a":
        return cFact(BookInfo(how: "官網", url: "https://a.example.kr", opensDays: 30))
    case "n":
        return cFact(BookInfo(how: "官網", url: "https://n.example.kr", opensDays: 3))
    default:
        return nil
    }
}

private func cRows(_ today: String, _ checks: [String: Bool] = [:], pulled: String? = nil) -> [BookRow] {
    var t: Trip = cTrip()
    cPut(&t, 1, cStop("u", "不知道的"))
    cPut(&t, 2, cStop("g", "昌德宮與後苑"))
    cPut(&t, 3, cStop("m", "後天開賣的"))
    cPut(&t, 4, cStop("a", "早就開賣的"))
    cPut(&t, 5, cStop("n", "大後天開賣的"))
    if let id = pulled {
        for si in t.slots.indices {
            for ii in t.slots[si].items.indices where t.slots[si].items[ii].id == id {
                t.slots[si].items[ii].status = .pulled
            }
        }
    }
    return bookPlan(t, checks, today, fact: cFacts)
}

private func ids(_ rows: [BookRow]) -> [String] {
    return rows.map { (r: BookRow) -> String in r.stop.id }
}

final class CheckRedesignTests: XCTestCase {

    /* ---------- 照急迫排 ---------- */

    func test照急迫排_開賣了的照期限_再來沒開賣的照開賣時間_不知道的最後() {
        let rows: [BookRow] = cRows("2026-12-06")
        XCTAssertEqual(ids(rows), ["u", "g", "m", "a", "n"], "原本照行程順序")
        // g 網路賣到 12/7，a 12/10 才去；m 12/7 開賣，n 12/8 開賣；u 不知道
        XCTAssertEqual(ids(bookUrgent(rows, "2026-12-06")), ["g", "a", "m", "n", "u"])
    }

    func test明天就要去_網路只賣到今天的排第一() {
        let rows: [BookRow] = cRows("2026-12-07")
        let sorted: [BookRow] = bookUrgent(rows, "2026-12-07")
        XCTAssertEqual(sorted.first?.stop.id, "g")
        XCTAssertEqual(sorted.first?.onlineUntil, "2026-12-07")
    }

    func test標訂好了和去過的放最後_剛標的提示條還在就留在原位() {
        let rows: [BookRow] = cRows("2026-12-06", ["b_g": true])
        XCTAssertEqual(ids(bookUrgent(rows, "2026-12-06")), ["a", "m", "n", "u", "g"])
        XCTAssertEqual(ids(bookUrgent(rows, "2026-12-06", hold: ["g"])), ["g", "a", "m", "n", "u"], "提示條還在，不跳位置")
        let gone: [BookRow] = cRows("2026-12-06", pulled: "a")
        XCTAssertEqual(ids(bookUrgent(gone, "2026-12-06")).last, "a")
    }

    func test去的日子過了還沒標的_排在還要訂的後面_標了的前面() {
        let rows: [BookRow] = cRows("2026-12-08", ["b_n": true])
        let sorted: [String] = ids(bookUrgent(rows, "2026-12-08"))
        XCTAssertEqual(Array(sorted.suffix(2)), ["u", "n"])
    }

    func test一樣急的照行程順序() {
        var t: Trip = cTrip()
        cPut(&t, 2, cStop("x", "甲"))
        cPut(&t, 2, cStop("y", "乙"))
        let rows: [BookRow] = bookPlan(t, [:], "2026-12-06", fact: { (_: String) -> PlaceFact? in nil })
        XCTAssertEqual(ids(bookUrgent(rows, "2026-12-06")), ["x", "y"])
    }

    /* ---------- 卡上的字 ---------- */

    func test已經開賣做成標籤_說明不再寫一次() throws {
        let rows: [BookRow] = cRows("2026-12-06")
        let a: BookRow = try XCTUnwrap(rows.first { (r: BookRow) -> Bool in r.stop.id == "a" })
        XCTAssertEqual(bookTag(a, "2026-12-06"), "已經開賣")
        XCTAssertFalse(bookCardNote(a, "2026-12-06").contains("已經開賣"))
        XCTAssertFalse(bookCardNote(a, "2026-12-06").contains("\n"))
        let m: BookRow = try XCTUnwrap(rows.first { (r: BookRow) -> Bool in r.stop.id == "m" })
        XCTAssertNil(bookTag(m, "2026-12-06"), "還沒開賣沒有標籤")
        XCTAssertEqual(bookCardNote(m, "2026-12-06"), bookNote(m, "2026-12-06"))
    }

    func test網路停賣了不掛已經開賣() throws {
        let rows: [BookRow] = cRows("2026-12-08")
        let g: BookRow = try XCTUnwrap(rows.first { (r: BookRow) -> Bool in r.stop.id == "g" })
        XCTAssertNil(bookTag(g, "2026-12-08"))
        XCTAssertTrue(bookCardNote(g, "2026-12-08").contains("網路賣到"), bookCardNote(g, "2026-12-08"))
    }

    func test打電話訂位_照資料寫_號碼另外拿來撥() throws {
        var t: Trip = cTrip()
        cPut(&t, 4, cStop("p", "無窮花（樂天飯店）", .eat))
        cPut(&t, 4, cStop("q", "有訂位頁的", .eat))
        cPut(&t, 4, cStop("r", "沒寫電話的", .sight))
        let fact: (String) -> PlaceFact? = { (id: String) -> PlaceFact? in
            switch id {
            case "p": return cFact(BookInfo(how: "打 02-317-7061 訂（米其林指南列的電話），熱門日期 3 個月前開放"), .second)
            case "q": return cFact(BookInfo(how: "打 02-548-3030 也可以", url: "https://q.example.kr"))
            default: return cFact(BookInfo(how: "可以到現場售票口買"))
            }
        }
        let rows: [BookRow] = bookPlan(t, [:], "2026-12-01", fact: fact)
        let p: BookRow = try XCTUnwrap(rows.first { (r: BookRow) -> Bool in r.stop.id == "p" })
        XCTAssertEqual(bookPhoneText(p), "打電話訂位，熱門日期 3 個月前開放")
        // 2026-12-15：那一列點了就撥，號碼照資料寫的拿出來（CallRow 轉成 +82）
        let call: (label: String, number: String, note: String?) = try XCTUnwrap(bookPhoneCall(p))
        XCTAssertEqual(call.label, "打電話訂位")
        XCTAssertEqual(call.number, "02-317-7061")
        XCTAssertEqual(call.note, "熱門日期 3 個月前開放")
        XCTAssertEqual(bookStatusWord(p.status), "二手資料")
        XCTAssertFalse(bookCardNote(p, "2026-12-01").contains("\n"), "下面另有打電話那一列")
        let q: BookRow = try XCTUnwrap(rows.first { (r: BookRow) -> Bool in r.stop.id == "q" })
        XCTAssertNil(bookPhoneText(q), "有訂位頁的用打開訂位頁")
        XCTAssertNil(bookPhoneCall(q))
        let r: BookRow = try XCTUnwrap(rows.first { (r: BookRow) -> Bool in r.stop.id == "r" })
        XCTAssertNil(bookPhoneText(r))
        XCTAssertEqual(bookStatusWord(.official), "看過官方頁")
        XCTAssertEqual(bookStatusWord(FactStatus.none), "未核對")
    }

    func test下面那句_只有一行_有查到資料才有() {
        XCTAssertEqual(bookFooter(cRows("2026-12-06")), "規則會變，訂之前以訂票頁為準。")
        var t: Trip = cTrip()
        cPut(&t, 1, cStop("u", "不知道的"))
        XCTAssertNil(bookFooter(bookPlan(t, [:], "2026-12-06", fact: cFacts)), "一站都沒查到怎麼訂，不寫")
    }

    func test算不出開賣日_不再叫人看下面() throws {
        var t: Trip = cTrip()
        cPut(&t, 2, cStop("w", "只知道怎麼訂的"))
        let fact: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in
            return cFact(BookInfo(how: "官網", url: "https://w.example.kr"))
        }
        let r: BookRow = try XCTUnwrap(bookPlan(t, [:], "2026-12-06", fact: fact).first)
        XCTAssertEqual(bookOpenText(r, "2026-12-06"), "哪天開賣沒查到")
    }

    /* ---------- 標訂好了可以復原 ---------- */

    func test標訂好了_提醒沒開就不講不再提醒() {
        var d: AppState = AppState()
        d.trip = cTrip()
        XCTAssertFalse(d.remind)
        XCTAssertEqual(toggleBooked(&d, "g", "昌德宮與後苑"), "昌德宮與後苑標成訂好了。")
    }

    func test標訂好了_復原只退那一個勾_後來打的勾不動() {
        var d: AppState = AppState()
        d.trip = cTrip()
        d.remind = true
        d.checks["c1"] = true
        syncAIUsed(&d)
        var snap: UndoSnap = undoSnap(d, swap: false)
        snap.checkKey = bookKey("g")
        snap.checkWas = d.checks[bookKey("g")]
        let said: String = toggleBooked(&d, "g", "昌德宮與後苑")
        XCTAssertEqual(said, "昌德宮與後苑標成訂好了，不再提醒。")
        XCTAssertEqual(d.checks["b_g"], true)
        d.checks["c5"] = true
        applyUndo(&d, snap)
        XCTAssertNil(d.checks["b_g"], "復原回到沒標")
        XCTAssertEqual(d.checks["c5"], true, "後來打的勾不跟著退")
        XCTAssertEqual(d.checks["c1"], true)
        d.checks["b_g"] = true
        XCTAssertEqual(toggleBooked(&d, "g", "昌德宮與後苑"), "昌德宮與後苑改回還沒標訂好。")
        XCTAssertEqual(d.checks["b_g"], false)
    }

    func test一般的復原不動勾() {
        var d: AppState = AppState()
        d.trip = cTrip()
        syncAIUsed(&d)
        let snap: UndoSnap = undoSnap(d, swap: false)
        d.checks["b_g"] = true
        applyUndo(&d, snap)
        XCTAssertEqual(d.checks["b_g"], true, "沒記哪個勾的那一步，跟以前一樣不動勾")
    }

    /* ---------- 只是說明的不算件數 ---------- */

    private let dated: SeoulChecked = SeoulChecked(
        checked: "2026-11-25", facts: [:], drop: [], add: [], lunar: [:], holidays: [],
        dated: [
            DatedText(id: "c1", until: "9999-12-31", before: "每次入境都要填，你 {start}到", after: ""),
            DatedText(id: "c2", until: "2026-12-31", before: "K-ETA 不用辦：你 {start}到", after: "K-ETA 再查一次：你 {start}到"),
        ])

    func test不用辦的只是說明_過了期限就要辦() {
        XCTAssertTrue(checkInfoOnly("c2", "2026-12-07", dated))
        XCTAssertTrue(checkInfoOnly("c2", "2026-12-31", dated))
        XCTAssertFalse(checkInfoOnly("c2", "2027-01-01", dated), "過了期限要再查一次")
        XCTAssertFalse(checkInfoOnly("c1", "2026-12-07", dated), "入境卡要填")
        XCTAssertFalse(checkInfoOnly("c3", "2026-12-07", dated))
        XCTAssertFalse(checkInfoOnly("c2", nil, dated))
    }

    func test資料包的KETA在期限內是說明() {
        XCTAssertTrue(checkInfoOnly("c2", "2026-12-07"))
    }

    /* ---------- 檢查這趟還剩什麼（2026-12-15） ---------- */

    func test過了公告期限_出現KETA那句_打勾後消失() {
        XCTAssertEqual(lateCheckLines("2027-01-05", [:], dated), ["K-ETA 再查一次：你 2027/1/5（二）到"])
        XCTAssertEqual(lateCheckLines("2027-01-05", ["c2": true], dated), [], "打勾了就不再頂在上面")
        XCTAssertEqual(lateCheckLines("2027-01-05", ["c2": false], dated).count, 1)
        XCTAssertEqual(lateCheckLines("2026-12-31", [:], dated), [], "期限當天還在期限內")
        XCTAssertEqual(lateCheckLines(nil, [:], dated), [], "沒有這趟")
        // 入境卡沒有期限，不會出現在這裡
        XCTAssertFalse(lateCheckLines("2030-01-05", [:], dated).contains { (s: String) -> Bool in s.contains("入境") })
        let one: LateCheck? = lateChecks("2027-01-05", [:], dated).first
        XCTAssertEqual(one?.id, "c2")
        XCTAssertNil(one?.url, "資料沒寫官方頁就沒有")
    }

    private let leftList: [CheckItem] = [
        CheckItem(id: "c1", group: .todo, text: "入境卡", status: "未核對", checked: "", source: "—"),
        CheckItem(id: "c2", group: .todo, text: "K-ETA", status: "未核對", checked: "", source: "—"),
        CheckItem(id: "c5", group: .todo, text: "網卡", status: "未核對", checked: "", source: "—"),
        CheckItem(id: "c4", group: .pack, text: "轉接頭", status: "未核對", checked: "", source: "—"),
        CheckItem(id: "c9", group: .pack, text: "行動電源", status: "未核對", checked: "", source: "—"),
    ]

    func test還剩幾件_說明的不算_打勾的不算_過了那天的站不算() {
        var t: Trip = cTrip()
        cPut(&t, 1, cStop("u", "第一天的"))
        cPut(&t, 3, cStop("m", "第三天的"))
        // 12/7 到，K-ETA 在期限內只是說明，不算要辦的
        XCTAssertEqual(checkLeft(t, [:], dated, list: leftList), CheckLeft(stops: 2, todo: 2, pack: 2))
        let some: [String: Bool] = ["c1": true, "c4": true, "b_u": true]
        XCTAssertEqual(checkLeft(t, some, dated, list: leftList), CheckLeft(stops: 1, todo: 1, pack: 1))
        // 旅途中第 2 天：第 1 天那站過了，不算
        XCTAssertEqual(checkLeft(t, [:], today: "2026-12-08", dated, list: leftList).stops, 1)
        // 2027 年才到：K-ETA 要再查，算一件
        var late: Trip = t
        late.start = "2027-01-05"
        XCTAssertEqual(checkLeft(late, [:], dated, list: leftList).todo, 3)
        let all: [String: Bool] = ["c1": true, "c5": true, "c4": true, "c9": true, "b_u": true, "b_m": true]
        XCTAssertEqual(checkLeft(t, all, dated, list: leftList), CheckLeft(stops: 0, todo: 0, pack: 0))
    }
}
