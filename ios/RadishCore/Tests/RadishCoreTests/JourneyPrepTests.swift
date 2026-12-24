// 出發前先辦哪幾件、辦好的在旅途中哪天用得到（JourneyPrep.swift），和檢查表的勾每趟各自記。
// 核對資料用自己編的，日期寫死，不跟著真的資料變。
// 入境卡官網停用（2026-12-14 到 2027-01-06）在這裡拿掉，測平常的樣子；停用期間在 CardPauseTests。
import XCTest

@testable import RadishCore

private func jStop(_ id: String, _ name: String, _ c: Cat = .sight, book: Bool = true) -> Stop {
    var it: Stop = Stop(
        id: id, n: name, kr: "", a: nil, s: .S, c: c, lat: nil, lng: nil, status: .kept, swaps: 0, why: "測試")
    it.b = book
    return it
}

/// 三天，一天一站，都排上午
private func jTrip(_ stops: [Stop], _ start: String = "2026-12-22") -> Trip {
    var slots: [Slot] = []
    for day in 1...3 {
        slots.append(Slot(day: day, part: .am, items: day <= stops.count ? [stops[day - 1]] : []))
    }
    return Trip(start: start, days: 3, arrive: .am, leave: .eve, people: 2, slots: slots)
}

private func jFact(_ id: String) -> PlaceFact? {
    let book: BookInfo
    switch id {
    case "sale": book = BookInfo(how: "官網", opensDays: 6, opensAt: "10:00")
    case "online": book = BookInfo(how: "官網", opensDays: 30, onlineUntilDays: 1)
    case "cancel": book = BookInfo(how: "官網", decideDays: 8)
    case "open": book = BookInfo(how: "官網", opensDays: 60)
    default: return nil
    }
    return PlaceFact(status: .official, checked: "2026-11-25", src: [], book: book)
}

/// 真的核對資料，拿掉入境卡官網停用那一段
private func jNoPause() -> SeoulChecked {
    var c: SeoulChecked = SeoulChecked.shared
    for i in c.dated.indices { c.dated[i].pause = nil }
    return c
}

final class JourneyPrepTests: XCTestCase {
    private let calm: SeoulChecked = jNoPause()
    private let today: String = "2026-12-11"

    private func steps(_ trip: Trip, _ checks: [String: Bool], _ day: String) -> [PrepStep] {
        return prepSteps(trip, checks, day, calm, fact: jFact)
    }

    private func ids(_ list: [PrepStep]) -> [String] {
        return list.map { (x: PrepStep) -> String in x.id }
    }

    private func step(_ list: [PrepStep], _ id: String) throws -> PrepStep {
        return try XCTUnwrap(list.first { (x: PrepStep) -> Bool in x.id == id }, "沒有 \(id)")
    }

    private func phase(_ trip: Trip, _ day: Int?, today: String = "2026-12-11") -> Phase {
        return phaseOf(trip.start, trip.days, today, day)
    }

    /* ---------- 出發前：先辦哪幾件 ---------- */

    /// sale 12/22 去，12/16 開賣；online 12/23 去，已經開賣、網路賣到 12/22；cancel 12/24 去，不知道哪天開賣、免費取消到 12/16；
    /// 入境卡 12/20 才能填
    func test現在能訂的排前面_還沒開賣的在後面_入境卡還不能填排最後() throws {
        let t: Trip = jTrip([jStop("sale", "昌德宮（後苑）"), jStop("online", "展望台"), jStop("cancel", "韓服")])
        let list: [PrepStep] = steps(t, [:], today)
        XCTAssertEqual(Array(ids(list).prefix(4)), ["b_online", "b_sale", "b_cancel", "c3"])
        XCTAssertEqual(list[0].when, "網路賣到 12/22（二）")
        XCTAssertEqual(list[1].title, "訂「昌德宮」")
        XCTAssertEqual(list[1].when, "12/16（三）9:00 開始賣票（台灣時間）")
        XCTAssertEqual(list[2], PrepStep(id: "b_cancel", title: "訂「韓服」", when: "出發前", on: nil), "取消的期限不寫成訂的期限")
        XCTAssertEqual(list[3], PrepStep(id: "c3", title: "看護照哪天到期", when: "出發前", on: nil))
        let last: PrepStep = try XCTUnwrap(list.last)
        XCTAssertEqual(last, PrepStep(id: "c1", title: "填電子入境卡", when: "12/20（日）填就來得及", on: "2026-12-20"))
        XCTAssertTrue(list.dropFirst(3).dropLast().allSatisfy { (x: PrepStep) -> Bool in x.on == nil })
    }

    /// 要先訂的那幾件，跟同一頁「這趟要先訂的」同一個順序
    func test要先訂的跟下面那一段同一個順序() {
        let t: Trip = jTrip([jStop("sale", "昌德宮"), jStop("cancel", "韓服"), jStop("open", "樂園")])
        let rows: [BookRow] = bookUrgent(bookPlan(t, [:], today, fact: jFact), today)
        let want: [String] = rows.map { (r: BookRow) -> String in bookKey(r.stop.id) }
        XCTAssertEqual(want, ["b_open", "b_sale", "b_cancel"])
        XCTAssertEqual(Array(ids(steps(t, [:], today)).prefix(3)), want)
    }

    /// 檢查表每一條都配了短句，接得進「接下來：…，出發前弄好就行。」
    func test檢查表每一條的短句() throws {
        var checks: [String: Bool] = [:]
        for r in CHECKLIST { checks[r.id] = false }
        let list: [PrepStep] = steps(jTrip([]), checks, today)
        XCTAssertEqual(try step(list, "c12").title, "帶常用藥")
        XCTAssertEqual(try step(list, "c13").title, "看天氣決定衣服")
        XCTAssertEqual(try step(list, "c7").title, "換一點韓元")
        XCTAssertEqual(try step(list, "c8").title, "準備交通卡")
        XCTAssertEqual(try step(list, "c14").title, "在台灣先註冊 Kakao T")
        for x in list {
            let cut: Bool = ["：", "，", "。", "（", "、"].contains { (m: String) -> Bool in x.title.contains(m) }
            XCTAssertFalse(cut, "\(x.id)：\(x.title)")
        }
        let pills: PrepStep = try step(list, "c12")
        XCTAssertEqual(prepTodayLine(jTrip([]), pills), "接下來：帶常用藥，出發前弄好就行。")
    }

    func test算不出日期的不編() throws {
        let t: Trip = jTrip([jStop("nofact", "沒查到的餐廳", .eat)])
        let x: PrepStep = try step(steps(t, [:], today), "b_nofact")
        XCTAssertNil(x.on)
        XCTAssertEqual(x.when, "出發前")
    }

    func test已經開賣又沒有期限的_寫哪天去() throws {
        let t: Trip = jTrip([jStop("open", "樂園")])
        let x: PrepStep = try step(steps(t, [:], today), "b_open")
        XCTAssertEqual(x.when, "開始賣了，12/22（二）要去")
        XCTAssertEqual(x.on, "2026-12-22")
    }

    func test辦好的_去過的_只是說明的不列() {
        var done: Stop = jStop("open", "樂園")
        done.status = .pulled
        let t: Trip = jTrip([jStop("sale", "昌德宮"), done, jStop("walk", "不用訂的", book: false)])
        let list: [String] = ids(steps(t, ["b_sale": true, "c1": true, "c3": true], today))
        XCTAssertFalse(list.contains("b_sale"))
        XCTAssertFalse(list.contains("b_open"))
        XCTAssertFalse(list.contains("b_walk"))
        XCTAssertFalse(list.contains("c1"))
        XCTAssertFalse(list.contains("c3"))
        XCTAssertFalse(list.contains("c2"), "期限內的 K-ETA 不用辦")
        XCTAssertEqual(list.first, "c5")
    }

    func test過了期限要再查的不重複列() {
        let t: Trip = jTrip([], "2028-01-10")
        XCTAssertEqual(lateChecks(t.start, [:]).count, 1)
        XCTAssertFalse(ids(steps(t, [:], "2027-12-30")).contains("c2"))
    }

    func test全部打勾就沒有() {
        var checks: [String: Bool] = [:]
        for r in CHECKLIST { checks[r.id] = true }
        XCTAssertEqual(steps(jTrip([]), checks, today), [])
    }

    func test跨年_日期和順序都對() throws {
        let t: Trip = jTrip([jStop("online", "展望台"), jStop("sale", "昌德宮")], "2027-01-02")
        let list: [PrepStep] = steps(t, [:], "2026-12-20")
        XCTAssertEqual(Array(ids(list).prefix(2)), ["b_online", "b_sale"], "已經開賣的先，12/28 才開賣的在後")
        XCTAssertEqual(list[0].when, "網路賣到 1/1（五）")
        XCTAssertEqual(list[1].when, "12/28（一）9:00 開始賣票（台灣時間）")
        XCTAssertEqual(list.last?.id, "c1")
        XCTAssertEqual(list.last?.when, "12/31（四）填就來得及")
        // 一年多以後的帶年份
        let far: Trip = jTrip([], "2028-03-05")
        XCTAssertEqual(try step(steps(far, [:], today), "c1").when, "2028/3/3（五）填就來得及")
    }

    func test入境卡_到了可以填的那天才排最前面() throws {
        let t: Trip = jTrip([])
        let early: [PrepStep] = steps(t, [:], "2026-12-19")
        XCTAssertEqual(early.last?.id, "c1", "還不能填，排最後")
        XCTAssertEqual(early.last?.when, "12/20（日）填就來得及")
        XCTAssertEqual(early.first?.id, "c3")
        let open: [PrepStep] = steps(t, [:], "2026-12-20")
        XCTAssertEqual(open.first, PrepStep(id: "c1", title: "填電子入境卡", when: "現在可以填，到韓國之前填好", on: "2026-12-20"))
        XCTAssertEqual(steps(t, [:], "2026-12-21").first?.id, "c1")
    }

    func test今日那一句_沒有要先訂的就不說都訂好了() {
        let x: PrepStep = PrepStep(id: "c3", title: "看護照哪天到期", when: "出發前", on: nil)
        let booked: Trip = jTrip([jStop("sale", "昌德宮")])
        XCTAssertEqual(prepTodayLine(booked, x), "要先訂的都訂好了。接下來：看護照哪天到期，出發前弄好就行。")
        XCTAssertEqual(prepTodayLine(jTrip([]), x), "接下來：看護照哪天到期，出發前弄好就行。")
        XCTAssertEqual(prepTodayIdle(booked), "要先訂的都訂好了，今天沒有要做的。")
        XCTAssertEqual(prepTodayIdle(jTrip([])), "今天沒有要做的。")
    }

    /// 今日挑今天辦得了的第一件：還不能填的入境卡不算，可以填了就是它
    func test今日挑的那一件_入境卡可以填了才算() throws {
        let t: Trip = jTrip([])
        var rest: [String: Bool] = [:]
        for r in CHECKLIST where r.id != CARD_ID { rest[r.id] = true }
        // 只剩入境卡
        XCTAssertNil(prepTodayStep(steps(t, rest, "2026-12-19"), "2026-12-19"), "還不能填，今天沒有要做的")
        let card: PrepStep = try XCTUnwrap(prepTodayStep(steps(t, rest, "2026-12-20"), "2026-12-20"))
        XCTAssertEqual(card.id, "c1")
        XCTAssertEqual(prepTodayLine(t, card), "接下來：填電子入境卡，現在可以填，到韓國之前填好。")
        // 還有別的：可以填之前挑沒有日期的第一件，可以填了入境卡排前面
        XCTAssertEqual(prepTodayStep(steps(t, [:], "2026-12-19"), "2026-12-19")?.id, "c3")
        XCTAssertEqual(prepTodayStep(steps(t, [:], "2026-12-20"), "2026-12-20")?.id, "c1")
    }

    func test前一天才提入境卡_打勾了就不提() {
        let t: Trip = jTrip([])
        XCTAssertNil(cardDueLine(t, [:], "2026-12-20", calm), "這天是提醒在講")
        XCTAssertEqual(cardDueLine(t, [:], "2026-12-21", calm), "電子入境卡還沒打勾，到韓國之前要上網填好。")
        XCTAssertNil(cardDueLine(t, ["c1": true], "2026-12-21", calm))
        XCTAssertNil(cardDueLine(t, [:], "2026-12-22", calm), "到了就不提")
    }

    /* ---------- 旅途中 ---------- */

    private let ready: [String: Bool] = [
        "c1": true, "c4": true, "c5": true, "c7": true, "c8": true, "c9": true, "c12": true, "c13": true,
    ]

    func test抵達那天_只列打了勾的() {
        let t: Trip = jTrip([jStop("sale", "昌德宮")])
        let all: [ReadyItem] = arrivalReady(t, ready, phase(t, 1), hour: 9, calm)
        XCTAssertEqual(all.map { (x: ReadyItem) -> String in x.id }, ["c1", "c5", "c7", "c8"])
        XCTAssertEqual(all.first, ReadyItem(id: "c1", name: "電子入境卡", kind: .card, use: "入境時要用"))
        let one: [ReadyItem] = arrivalReady(t, ["c8": true, "c1": false], phase(t, 1), hour: 9, calm)
        XCTAssertEqual(one.map { (x: ReadyItem) -> String in x.name }, ["交通卡"])
        XCTAssertEqual(arrivalReady(t, [:], phase(t, 1), hour: 9, calm), [], "沒有任何勾，整張不出現")
    }

    func test抵達那天_去過一站就收掉() {
        var first: Stop = jStop("sale", "昌德宮")
        first.status = .pulled
        let t: Trip = jTrip([first])
        XCTAssertEqual(arrivalReady(t, ready, phase(t, 1), hour: 9, calm), [])
    }

    /// 上午就到、第一站排在晚上：一整天沒有站可以按去過了，到晚上自己收掉
    func test抵達那天_上午到的晚上收掉_下午晚上到的不收() {
        var t: Trip = jTrip([])
        t.slots.append(Slot(day: 1, part: .eve, items: [jStop("sale", "烤肉", .eat)]))
        let at: (Int) -> Bool = { (hour: Int) -> Bool in
            return !arrivalReady(t, self.ready, Phase.trip(day: 1), hour: hour, self.calm).isEmpty
        }
        XCTAssertTrue(at(9))
        XCTAssertTrue(at(13), "中午前落地，這時可能還在過海關")
        XCTAssertFalse(at(18))
        t.arrive = .pm
        XCTAssertTrue(at(18))
        t.arrive = .eve
        XCTAssertTrue(at(21))
    }

    /// 每個時刻：出發前、抵達、中間、最後一天、回來後。真的日期和假裝第幾天都照同一套
    func test各時刻() {
        let t: Trip = jTrip([jStop("sale", "昌德宮")])
        let days: [(phase: Phase, arrive: Bool, home: Bool)] = [
            (phase: phase(t, nil, today: "2026-12-21"), arrive: false, home: false),
            (phase: phase(t, nil, today: "2026-12-22"), arrive: true, home: false),
            (phase: phase(t, nil, today: "2026-12-23"), arrive: false, home: false),
            (phase: phase(t, nil, today: "2026-12-24"), arrive: false, home: true),
            (phase: phase(t, nil, today: "2026-12-25"), arrive: false, home: false),
            (phase: phase(t, 1), arrive: true, home: false),
            (phase: phase(t, 2), arrive: false, home: false),
            (phase: phase(t, 3), arrive: false, home: true),
            (phase: phase(t, 4), arrive: false, home: false),
        ]
        for x in days {
            XCTAssertEqual(!arrivalReady(t, ready, x.phase, hour: 9, calm).isEmpty, x.arrive, "\(x.phase)")
            XCTAssertEqual(homeBagLine(t, ready, x.phase) != nil, x.home, "\(x.phase)")
        }
        XCTAssertEqual(arrivalReady(t, ready, nil, hour: 9, calm), [])
        XCTAssertNil(homeBagLine(t, ready, nil))
    }

    func test最後一天的行李_只講帶來的() {
        let t: Trip = jTrip([])
        XCTAssertEqual(homeBagLine(t, ready, phase(t, 3)), "收行李時看一眼：轉接頭、常用藥。行動電源要自己帶上飛機，不能放進交給航空公司的行李。")
        XCTAssertEqual(homeBagLine(t, ["c9": true], phase(t, 3)), "行動電源要自己帶上飛機，不能放進交給航空公司的行李。")
        XCTAssertEqual(homeBagLine(t, ["c4": true], phase(t, 3)), "收行李時看一眼：轉接頭。")
        XCTAssertNil(homeBagLine(t, ["c4": false, "c1": true], phase(t, 3)))
    }

    /// 託運那句不是自己編的：回程須知本來就有
    func test託運那句跟回程須知對得上() {
        XCTAssertTrue(
            GIFT_RULES.contains { (r: String) -> Bool in
                r.contains("行動電源") && r.contains("不能放進交給航空公司的行李") && r.contains("自己帶上飛機")
            })
    }

    func test標訂好的站() {
        XCTAssertTrue(stopBooked(jStop("sale", "昌德宮"), ["b_sale": true]))
        XCTAssertFalse(stopBooked(jStop("sale", "昌德宮"), ["b_sale": false]))
        XCTAssertFalse(stopBooked(jStop("sale", "昌德宮"), [:]))
        XCTAssertFalse(stopBooked(jStop("sale", "昌德宮", book: false), ["b_sale": true]), "不用先訂的不寫")
    }

    /* ---------- 檢查表的勾每趟各自記 ---------- */

    private func plan(_ name: String, _ start: String) -> Trip {
        let d: TripDraft = TripDraft(
            city: "seoul", name: name, start: start, days: 3, arrive: .am, leave: .eve, people: 2)
        return generate(d, defaultSettings())
    }

    func test檢查表每一條和要先訂的都跟著一趟走() {
        for r in CHECKLIST { XCTAssertTrue(checkFollowsTrip(r.id), r.id) }
        XCTAssertTrue(checkFollowsTrip("b_p6"))
    }

    /// 舊存檔：勾不分趟，放在最外面；架上那趟只有要先訂的。讀回來之後留在現在這趟，切過去不帶、切回來還在
    func test舊存檔的勾留在現在這趟() throws {
        var old: AppState = AppState()
        old.trip = plan("A", "2026-12-22")
        old.checks = ["c1": true, "c5": true, "c12": true, "b_a": true]
        old.shelf = [Shelved(id: "t-b", trip: plan("B", "2027-03-10"), checks: ["b_b": true])]
        let data: Data = try JSONEncoder().encode(old)
        var d: AppState = try XCTUnwrap(AppState.hydrate(data))
        syncAIUsed(&d)
        XCTAssertEqual(d.checks, old.checks)
        XCTAssertNotNil(openShelved(&d, "t-b"))
        XCTAssertEqual(d.checks, ["b_b": true], "A 的勾沒有帶到 B")
        XCTAssertEqual(d.shelf.first?.checks, old.checks, "A 的勾跟著 A")
        d.checks["c7"] = true
        let a: String = try XCTUnwrap(d.shelf.first?.id)
        openShelved(&d, a)
        XCTAssertEqual(d.checks, old.checks, "切回來一個都沒掉")
        XCTAssertEqual(d.shelf.first?.checks, ["b_b": true, "c7": true])
    }

    func test重排_換一版_勾不掉() {
        var d: AppState = AppState()
        d.trip = plan("A", "2026-12-22")
        d.checks = ["c1": true, "c5": true]
        _ = replanCurrent(&d)
        XCTAssertEqual(d.checks, ["c1": true, "c5": true])
        _ = reshuffleCurrent(&d)
        XCTAssertEqual(d.checks, ["c1": true, "c5": true])
    }

    func test切趟再復原_兩趟的勾都在_後來打的也在() throws {
        var d: AppState = AppState()
        d.trip = plan("B", "2027-03-10")
        d.checks = ["c6": true]
        shelveCurrent(&d)
        XCTAssertEqual(d.checks, [:], "開新的一趟是空的")
        d.trip = plan("A", "2026-12-22")
        d.checks = ["c5": true]
        syncAIUsed(&d)
        let snap: UndoSnap = undoSnap(d, swap: true)
        let b: String = try XCTUnwrap(d.shelf.first?.id)
        openShelved(&d, b)
        d.checks["c7"] = true
        applyUndo(&d, snap)
        XCTAssertEqual(d.trip?.name, "A")
        XCTAssertEqual(d.checks, ["c5": true])
        XCTAssertEqual(d.shelf.first?.checks, ["c6": true, "c7": true])
    }

    /// 收起來的趟（架上、收進去過的地方）：現在沒有這趟。復原收起來，勾跟著回來
    func test收起來的趟_復原回來勾還在_排下一趟不帶() throws {
        var d: AppState = AppState()
        var t: Trip = plan("A", "2026-12-22")
        let first: Found = try XCTUnwrap(allItems(t).first)
        t.slots[first.si].items[first.ii].status = .pulled
        d.trip = t
        d.checks = ["c5": true]
        d.shelf = [Shelved(id: "t-b", trip: plan("B", "2027-03-10"))]
        syncAIUsed(&d)
        let snap: UndoSnap = undoSnap(d, swap: true)
        _ = archiveTrip(&d)
        XCTAssertNil(d.trip)
        var other: AppState = d
        openShelved(&other, "t-b")
        XCTAssertEqual(other.checks, [:], "收起來那趟的勾沒有帶到 B")
        applyUndo(&d, snap)
        XCTAssertEqual(d.trip?.name, "A")
        XCTAssertEqual(d.checks, ["c5": true])
        // 一站都沒去過就收起來：整趟放一邊，勾跟著它
        var e: AppState = AppState()
        e.trip = plan("C", "2026-12-22")
        e.checks = ["c5": true]
        _ = archiveTrip(&e)
        XCTAssertEqual(e.shelf.first?.checks, ["c5": true])
        XCTAssertEqual(e.checks, [:])
    }

    /* ---------- 回去改條件、舊存檔沒有現在這趟 ---------- */

    /// 跟 AppStore 的 act、開一趟的 go() 一樣的順序
    private func begin(_ d: inout AppState, _ trip: Trip, from: String?, visits: [String: String] = [:]) {
        giveChecks(&d, to: trip, from: from, visits: visits)
        d.trip = trip
        d.chat = []
        d.debugDay = nil
        syncAIUsed(&d)
    }

    func test回去改條件再排_勾帶過來_沒有的站不帶_復原兩步都回得去() throws {
        var d: AppState = AppState()
        d.trip = jTrip([jStop("g", "昌德宮"), jStop("m", "烤肉", .eat)])
        d.checks = ["c1": true, "c5": true, "b_g": true, "b_m": true]
        syncAIUsed(&d)
        let a: Trip = try XCTUnwrap(d.trip)
        let drop: UndoSnap = undoSnap(d, swap: true)
        dropPlan(&d, kept: true)
        syncAIUsed(&d)
        XCTAssertEqual(d.checksOf, a.id)
        let start: UndoSnap = undoSnap(d, swap: true)
        begin(&d, jTrip([jStop("g", "昌德宮")]), from: a.id, visits: bookVisits(a))
        XCTAssertEqual(d.checks, ["c1": true, "c5": true, "b_g": true], "新的一版沒有烤肉；昌德宮還是同一天去")
        XCTAssertNil(d.checksOf)

        applyUndo(&d, start)
        XCTAssertNil(d.trip)
        XCTAssertEqual(d.checksOf, a.id)
        XCTAssertEqual(d.shelf.first?.checks, ["c1": true, "c5": true, "b_g": true], "新的一版放到其他排好的，勾跟著它")
        applyUndo(&d, drop)
        XCTAssertEqual(d.trip, a)
        XCTAssertEqual(d.checks, ["c1": true, "c5": true, "b_g": true, "b_m": true])
    }

    /// 票和訂位是綁日期的：那一站換了一天去，「訂好了」不帶；檢查表的勾照帶
    func test回去改條件再排_去的日期變了_訂好了不帶() throws {
        var d: AppState = AppState()
        d.trip = jTrip([jStop("g", "昌德宮"), jStop("m", "烤肉", .eat)])
        d.checks = ["c1": true, "c5": true, "b_g": true, "b_m": true]
        syncAIUsed(&d)
        let a: Trip = try XCTUnwrap(d.trip)
        dropPlan(&d, kept: true)
        syncAIUsed(&d)
        // 出發日往後三天：兩站都換了日期
        let was: [String: String] = bookVisits(a)
        XCTAssertEqual(was, ["b_g": "2026-12-22", "b_m": "2026-12-23"])
        var moved: AppState = d
        let later: Trip = jTrip([jStop("g", "昌德宮"), jStop("m", "烤肉", .eat)], "2026-12-25")
        begin(&moved, later, from: a.id, visits: was)
        XCTAssertEqual(moved.checks, ["c1": true, "c5": true])
        // 同一天出發，兩站對調：烤肉變第 1 天、昌德宮變第 2 天，都不帶
        var swapped: AppState = d
        let turned: Trip = jTrip([jStop("m", "烤肉", .eat), jStop("g", "昌德宮")])
        begin(&swapped, turned, from: a.id, visits: was)
        XCTAssertEqual(swapped.checks, ["c1": true, "c5": true])
        // 沒記到原本哪天去：不帶，寧可再標一次
        var blank: AppState = d
        begin(&blank, jTrip([jStop("g", "昌德宮")]), from: a.id)
        XCTAssertEqual(blank.checks, ["c1": true, "c5": true])
    }

    /// 只有從那一趟回去改的才帶。沒有帶回來的條件、中間收起過別趟，都是開新的一趟
    func test真的開新的一趟是空的() {
        var d: AppState = AppState()
        d.trip = jTrip([jStop("g", "昌德宮")])
        d.checks = ["c5": true, "b_g": true]
        syncAIUsed(&d)
        dropPlan(&d, kept: true)
        var fresh: AppState = d
        begin(&fresh, jTrip([jStop("g", "昌德宮")]), from: nil)
        XCTAssertEqual(fresh.checks, [:])
        var other: AppState = d
        begin(&other, jTrip([jStop("g", "昌德宮")]), from: "別趟")
        XCTAssertEqual(other.checks, [:])
    }

    /// 2026-12-21 以前的檔，存的時候沒有現在這趟：沒有 checksOf 這一欄，檢查表的勾在外面
    private func orphanFile() throws -> AppState {
        var old: AppState = AppState()
        old.checks = ["c1": true, "c5": true, "c12": true, "b_g": true]
        old.shelf = [
            Shelved(id: "t-b", trip: plan("B", "2027-03-10"), checks: ["b_b": true, "c12": false]),
            Shelved(id: "t-c", trip: plan("C", "2027-05-10")),
        ]
        let data: Data = try JSONEncoder().encode(old)
        XCTAssertFalse((String(data: data, encoding: .utf8) ?? "").contains("checksOf"), "nil 不寫進檔，跟舊檔一樣")
        var d: AppState = try XCTUnwrap(AppState.hydrate(data))
        syncAIUsed(&d)
        return d
    }

    func test舊存檔沒有現在這趟_第一個打開的那一趟接手_之後各自記() throws {
        var d: AppState = try orphanFile()
        let snap: UndoSnap = undoSnap(d, swap: true)
        openShelved(&d, "t-b")
        XCTAssertEqual(d.checks, ["c5": true, "c12": false, "b_b": true], "那一趟自己記過的優先；要先訂的、入境卡不接")
        var next: AppState = d
        openShelved(&next, "t-c")
        XCTAssertEqual(next.checks, [:], "第二趟不再接")
        applyUndo(&d, snap)
        XCTAssertNil(d.trip)
        XCTAssertEqual(d.checks["c5"], true, "復原回到沒有這趟，勾還在")
    }

    func test舊存檔沒有現在這趟_直接開一趟也接手() throws {
        var d: AppState = try orphanFile()
        begin(&d, plan("D", "2027-06-01"), from: nil)
        XCTAssertEqual(d.checks, ["c5": true, "c12": true], "入境卡每次入境都要重填，不接")
        shelveCurrent(&d)
        begin(&d, plan("E", "2027-07-01"), from: nil)
        XCTAssertEqual(d.checks, [:], "下一趟是空的")
    }

    /// 新版收起來的趟有記是誰的，重開 app 之後也不會被當成沒有主人
    func test收起來之後重開app_下一趟不接手() throws {
        var d: AppState = AppState()
        d.trip = plan("A", "2026-12-22")
        d.checks = ["c5": true]
        syncAIUsed(&d)
        dropPlan(&d)
        let data: Data = try JSONEncoder().encode(d)
        var back: AppState = try XCTUnwrap(AppState.hydrate(data))
        begin(&back, plan("B", "2027-03-10"), from: nil)
        XCTAssertEqual(back.checks, [:])
    }
}
