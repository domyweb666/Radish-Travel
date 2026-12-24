// 要先訂的：開賣日、台灣時間、一站一則的提醒、最晚決定日、再查一次的橫幅、跟著日期走的字。
// 核對資料一律用自己編的，不靠 seoul-checked.json 裡有什麼。iOS 版才有。
import XCTest

@testable import RadishCore

private func bStop(_ id: String, _ name: String, book: Bool = true, tip: String? = nil) -> Stop {
    var it: Stop = Stop(
        id: id, n: name, kr: "", a: nil, s: .S, c: .sight, lat: nil, lng: nil,
        status: .kept, swaps: 0, why: "測試"
    )
    if book { it.b = true }
    it.tip = tip
    return it
}

/// 空的五天，12/7（一）到。後苑排第 2 天就是 12/8（二）
private func bTrip(_ start: String = "2026-12-07", _ days: Int = 5) -> Trip {
    var slots: [Slot] = []
    for day in 1...days {
        for part in PARTS {
            slots.append(Slot(day: day, part: part, items: []))
        }
    }
    return Trip(start: start, days: days, arrive: .am, leave: .eve, people: 2, slots: slots)
}

private func bPut(_ t: inout Trip, _ day: Int, _ part: Part, _ it: Stop) {
    guard let si = slotAt(t, day, part) else {
        XCTFail("第 \(day) 天沒有這個時段")
        return
    }
    t.slots[si].items.append(it)
}

private func bFact(_ b: BookInfo?, status: FactStatus = .official) -> PlaceFact {
    return PlaceFact(status: status, checked: "2026-11-25", src: [], book: b)
}

/// 照後苑的規則：去的那天前 6 天，韓國 10 點開賣
private let GARDEN: BookInfo = BookInfo(how: "官網", url: "https://www.royal.example.kr/ko", opensDays: 6, opensAt: "10:00")

private func gardenFact(_ id: String) -> PlaceFact? {
    return id == "g" ? bFact(GARDEN) : nil
}

private func noFact(_ id: String) -> PlaceFact? {
    return nil
}

private func oneTrip(_ day: Int, _ it: Stop) -> AppState {
    var t: Trip = bTrip()
    bPut(&t, day, .am, it)
    var d: AppState = AppState()
    d.trip = t
    return d
}

private func garden(_ day: Int) -> AppState {
    return oneTrip(day, bStop("g", "昌德宮與後苑"))
}

/// 台灣時間的那一刻
private func tw(_ on: String, _ at: String) -> Date {
    return Date(timeIntervalSince1970: taiwanSeconds(on, bookMinutes(at) ?? 0))
}

/// 手機在台灣。CI 的機器是別的時區
private let TAIPEI: TimeZone = TimeZone(secondsFromGMT: 8 * 3600) ?? TimeZone.current

final class BookTests: XCTestCase {
    /* ---------- 開賣日 ---------- */

    func test前幾天開賣_跨月_跨年() {
        let b: BookInfo = BookInfo(how: "官網", opensDays: 6, opensAt: "10:00")
        XCTAssertEqual(bookOpen(b, "2026-12-08")?.on, "2026-12-02")
        XCTAssertEqual(bookOpen(b, "2026-12-08")?.at, "10:00")
        XCTAssertEqual(bookOpen(b, "2026-12-03")?.on, "2026-11-27")
        XCTAssertEqual(bookOpen(b, "2027-01-03")?.on, "2026-12-28")
        XCTAssertEqual(bookOpen(b, "2028-03-02")?.on, "2028-02-25", "閏年")
        let same: BookInfo = BookInfo(how: "現場", opensDays: 0)
        XCTAssertEqual(bookOpen(same, "2026-12-08")?.on, "2026-12-08")
        XCTAssertNil(bookOpen(same, "2026-12-08")?.at, "沒寫幾點")
    }

    func test前幾個月的幾號開賣_跨年_那個月沒有那一號就取最後一天() {
        let b: BookInfo = BookInfo(how: "官網", opensMonths: 1, opensDay: 15)
        XCTAssertEqual(bookOpen(b, "2026-12-08")?.on, "2026-11-15")
        XCTAssertEqual(bookOpen(b, "2027-01-08")?.on, "2026-12-15")
        let end: BookInfo = BookInfo(how: "官網", opensMonths: 1, opensDay: 31)
        XCTAssertEqual(bookOpen(end, "2026-12-08")?.on, "2026-11-30")
        XCTAssertEqual(bookOpen(end, "2027-03-08")?.on, "2027-02-28")
        XCTAssertEqual(bookOpen(end, "2028-03-08")?.on, "2028-02-29")
        XCTAssertEqual(bookOpen(end, "2027-01-08")?.on, "2026-12-31")
        let far: BookInfo = BookInfo(how: "官網", opensMonths: 14, opensDay: 1)
        XCTAssertEqual(bookOpen(far, "2027-01-08")?.on, "2025-11-01")
        let now: BookInfo = BookInfo(how: "官網", opensMonths: 0, opensDay: 1)
        XCTAssertEqual(bookOpen(now, "2027-01-08")?.on, "2027-01-01")
    }

    func test開賣日不知道或寫得不對_就是不知道() {
        XCTAssertNil(bookOpen(BookInfo(how: "官網"), "2026-12-08"))
        XCTAssertNil(bookOpen(BookInfo(how: "官網", opensAt: "10:00"), "2026-12-08"), "只知道幾點不算")
        XCTAssertNil(bookOpen(BookInfo(how: "官網", opensMonths: 1), "2026-12-08"), "不知道幾號不猜")
        XCTAssertNil(bookOpen(BookInfo(how: "官網", opensDay: 1), "2026-12-08"))
        XCTAssertNil(bookOpen(BookInfo(how: "官網", opensDays: -1), "2026-12-08"))
        XCTAssertNil(bookOpen(BookInfo(how: "官網", opensMonths: 1, opensDay: 0), "2026-12-08"))
        let odd: BookInfo = BookInfo(how: "官網", opensDays: 6, opensAt: "上午十點")
        XCTAssertEqual(bookOpen(odd, "2026-12-08")?.on, "2026-12-02")
        XCTAssertNil(bookOpen(odd, "2026-12-08")?.at, "時間看不懂就當沒寫")
    }

    func test最晚要決定的那天() {
        XCTAssertEqual(bookDecide(BookInfo(how: "官網", decideDays: 3), "2026-12-02"), "2026-11-29")
        XCTAssertEqual(bookDecide(BookInfo(how: "官網", decideDays: 0), "2026-12-02"), "2026-12-02")
        XCTAssertNil(bookDecide(BookInfo(how: "官網"), "2026-12-02"))
        XCTAssertNil(bookDecide(BookInfo(how: "官網", decideDays: -2), "2026-12-02"))
    }

    /* ---------- 韓國時間換台灣時間 ---------- */

    func test韓國時間換台灣時間_早一小時_過半夜是前一天() {
        XCTAssertEqual(koreaToTaiwan("2026-12-02", "10:00")?.on, "2026-12-02")
        XCTAssertEqual(koreaToTaiwan("2026-12-02", "10:00")?.at, "9:00")
        XCTAssertEqual(koreaToTaiwan("2026-12-02", "01:00")?.on, "2026-12-02")
        XCTAssertEqual(koreaToTaiwan("2026-12-02", "01:00")?.at, "0:00")
        XCTAssertEqual(koreaToTaiwan("2026-12-01", "00:30")?.on, "2026-11-30")
        XCTAssertEqual(koreaToTaiwan("2026-12-01", "00:30")?.at, "23:30")
        XCTAssertEqual(koreaToTaiwan("2027-01-01", "00:00")?.on, "2026-12-31")
        XCTAssertEqual(koreaToTaiwan("2027-01-01", "00:00")?.at, "23:00")
        XCTAssertNil(koreaToTaiwan("2026-12-01", "24:00"))
        XCTAssertNil(koreaToTaiwan("2026-12-01", "10:60"))
        XCTAssertNil(koreaToTaiwan("2026-12-01", "10"))
    }

    func test秒數對得上_台灣和韓國是同一刻() {
        XCTAssertEqual(taiwanSeconds("2026-12-02", 8 * 60 + 45), 1_796_172_300)
        XCTAssertEqual(koreaSeconds("2026-12-02", 9 * 60 + 45), 1_796_172_300)
        XCTAssertEqual(koreaLocal(1_796_172_300).on, "2026-12-02")
        XCTAssertEqual(koreaLocal(1_796_172_300).minutes, 9 * 60 + 45)
    }

    /* ---------- 這趟要先訂的 ---------- */

    func test要先訂的_還沒開賣_已經開賣_不知道() throws {
        var t: Trip = bTrip()
        bPut(&t, 2, .am, bStop("g", "昌德宮與後苑"))
        bPut(&t, 3, .pm, bStop("x", "公演"))
        bPut(&t, 4, .pm, bStop("n", "景福宮", book: false))
        let rows: [BookRow] = bookPlan(t, ["b_x": true], "2026-11-25", fact: gardenFact)
        XCTAssertEqual(rows.count, 2, "只有要先訂的")
        let g: BookRow = try XCTUnwrap(rows.first)
        XCTAssertEqual(g.visit, "2026-12-08")
        XCTAssertEqual(g.stage, BookStage.notYet)
        XCTAssertEqual(g.openOn, "2026-12-02")
        XCTAssertEqual(g.openAt, "9:00")
        XCTAssertFalse(g.checked)
        let x: BookRow = try XCTUnwrap(rows.last)
        XCTAssertEqual(x.stage, BookStage.unknown)
        XCTAssertTrue(x.checked)

        let before: BookRow? = bookPlan(t, [:], "2026-12-02", now: tw("2026-12-02", "8:59"), fact: gardenFact).first
        XCTAssertEqual(before?.stage, BookStage.notYet)
        let after: BookRow? = bookPlan(t, [:], "2026-12-02", now: tw("2026-12-02", "9:00"), fact: gardenFact).first
        XCTAssertEqual(after?.stage, BookStage.open)
    }

    func test沒標要先訂的_有訂位資料也不管() {
        var t: Trip = bTrip()
        bPut(&t, 2, .am, bStop("g", "昌德宮與後苑", book: false))
        XCTAssertEqual(bookPlan(t, [:], "2026-11-25", fact: gardenFact), [])
        var d: AppState = AppState()
        d.trip = t
        XCTAssertEqual(remindersOf(d, "2026-11-25", fact: gardenFact, checkItems: false), [])
    }

    func test那一列的字_一律寫台灣時間_最多兩行() throws {
        let b: BookInfo = BookInfo(how: "官網", opensDays: 6, opensAt: "10:00", decideDays: 3)
        let fact: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in bFact(b) }
        var t: Trip = bTrip()
        bPut(&t, 2, .am, bStop("g", "昌德宮與後苑"))
        func note(_ today: String, _ checks: [String: Bool]) -> String {
            let rows: [BookRow] = bookPlan(t, checks, today, fact: fact)
            guard let r = rows.first else { return "" }
            return bookNote(r, today)
        }
        XCTAssertEqual(note("2026-11-25", [:]), "第 2 天 12/8（二）上午・免費取消到 12/5\n12/2（三）9:00 開始賣票（台灣時間）")
        XCTAssertEqual(note("2026-12-02", [:]), "第 2 天 12/8（二）上午・免費取消到 12/5\n今天 9:00 開始賣票（台灣時間）")
        XCTAssertEqual(note("2026-12-05", [:]), "第 2 天 12/8（二）上午・免費取消到 12/5\n開始賣了")
        XCTAssertEqual(note("2026-12-06", [:]), "第 2 天 12/8（二）上午・不能免費取消了\n開始賣了")
        XCTAssertEqual(note("2026-11-25", ["b_g": true]), "第 2 天 12/8（二）上午・免費取消到 12/5")
        XCTAssertEqual(
            note("2025-12-25", ["b_g": true]), "第 2 天 2026/12/8（二）上午・免費取消到 2026/12/5", "離今天太遠，兩個日期都帶年份")
    }

    func test那一列的字_不知道的照實講() throws {
        var t: Trip = bTrip()
        bPut(&t, 2, .am, bStop("g", "昌德宮與後苑"))
        let r: BookRow = try XCTUnwrap(bookPlan(t, [:], "2026-11-25", fact: noFact).first)
        XCTAssertEqual(bookNote(r, "2026-11-25"), "第 2 天 12/8（二）上午\n哪天賣票還不知道")
        let day: BookInfo = BookInfo(how: "官網", opensDays: 6)
        let s: BookRow = try XCTUnwrap(
            bookPlan(t, [:], "2026-11-25", fact: { (_: String) -> PlaceFact? in bFact(day) }).first)
        XCTAssertEqual(bookOpenText(s, "2026-11-25"), "12/2（三）開始賣票，幾點還不知道")
        XCTAssertEqual(bookOpenText(s, "2026-12-02"), "今天開始賣票，幾點還不知道")
    }

    func test下面那句_有資料和沒資料講的不一樣() {
        var t: Trip = bTrip()
        bPut(&t, 2, .am, bStop("g", "昌德宮與後苑"))
        // 2026-12-15：有查到怎麼訂才有那一行，而且只有一行；一站都沒查到就不寫
        let known: String? = bookFooter(bookPlan(t, [:], "2026-11-25", fact: gardenFact))
        let none: String? = bookFooter(bookPlan(t, [:], "2026-11-25", fact: noFact))
        XCTAssertEqual(known, "規則會變，訂票頁寫的才準。")
        XCTAssertNil(none)
    }

    func test訂票頁_只收網址() {
        XCTAssertEqual(bookHost("https://www.klook.com/a?b=1"), "klook.com")
        XCTAssertEqual(bookHost("http://royal.example.kr"), "royal.example.kr")
        XCTAssertNil(bookHost("royal.example.kr"))
        XCTAssertNil(bookHost("tel:119"))
        XCTAssertNil(bookHost("javascript:alert(1)"))
        XCTAssertNil(bookHost(""))
        XCTAssertNil(bookHost(nil))
    }

    /* ---------- 提醒 ---------- */

    func test後苑第1天和第5天_都在開賣前15分鐘提醒() throws {
        let days: [(day: Int, on: String)] = [(day: 1, on: "2026-12-01"), (day: 5, on: "2026-12-05")]
        for x in days {
            let list: [Reminder] = remindersOf(garden(x.day), "2026-11-25", fact: gardenFact, checkItems: false)
            XCTAssertEqual(list.count, 1, "第 \(x.day) 天")
            let r: Reminder = try XCTUnwrap(list.first)
            XCTAssertEqual(r.on, x.on)
            XCTAssertEqual(r.at, taiwanSeconds(x.on, 8 * 60 + 45))
        }
    }

    func test開賣提醒的字() throws {
        let r: Reminder = try XCTUnwrap(remindersOf(garden(2), "2026-11-25", fact: gardenFact, checkItems: false).first)
        XCTAssertEqual(r.title, "昌德宮與後苑 9:00（台灣時間）開始賣票")
        XCTAssertEqual(r.body, "第 2 天 12/8（二）上午要去。到官網訂。")
        XCTAssertEqual(remindWhen(r, "2026-11-25"), "12/2（三）早上 8:45（台灣時間）")
    }

    func test吃的講訂位_不講開賣和訂票頁() throws {
        var food: Stop = bStop("g", "Jungsik")
        food.c = .eat
        let r: Reminder = try XCTUnwrap(remindersOf(oneTrip(2, food), "2026-11-25", fact: gardenFact, checkItems: false).first)
        XCTAssertEqual(r.title, "Jungsik 9:00（台灣時間）開始訂位")
        let day: BookInfo = BookInfo(how: "官網", opensDays: 6)
        let dayFact: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in bFact(day) }
        let plain: Reminder = try XCTUnwrap(remindersOf(oneTrip(2, food), "2026-11-25", fact: dayFact, checkItems: false).first)
        XCTAssertEqual(plain.title, "Jungsik今天開始訂位")
        XCTAssertTrue(plain.body.hasPrefix("幾點開始訂位還不知道。"), plain.body)

        var t: Trip = bTrip()
        bPut(&t, 2, .am, food)
        let before: BookRow = try XCTUnwrap(bookPlan(t, [:], "2026-11-25", fact: gardenFact).first)
        XCTAssertEqual(bookOpenText(before, "2026-11-25"), "12/2（三）9:00 開始訂位（台灣時間）")
        let after: BookRow = try XCTUnwrap(bookPlan(t, [:], "2026-12-05", fact: gardenFact).first)
        XCTAssertEqual(bookOpenText(after, "2026-12-05"), "可以訂位了")
        let none: BookRow = try XCTUnwrap(bookPlan(t, [:], "2026-11-25", fact: noFact).first)
        XCTAssertEqual(bookOpenText(none, "2026-11-25"), "哪天能訂還不知道")
        let foodOnly: String = bookFooter(bookPlan(t, [:], "2026-11-25", fact: gardenFact)) ?? ""
        XCTAssertTrue(foodOnly.contains("訂位頁") && !foodOnly.contains("訂票頁"), foodOnly)

        // 有票也有吃的：兩個都講。看的照舊講開賣、訂票頁
        bPut(&t, 3, .am, bStop("h", "昌德宮與後苑"))
        // 頁尾只看查得到怎麼訂的站，所以兩站都給資料
        let allFact: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in bFact(GARDEN) }
        let both: String = bookFooter(bookPlan(t, [:], "2026-11-25", fact: allFact)) ?? ""
        XCTAssertTrue(both.contains("訂票頁、訂位頁"), both)
        XCTAssertEqual(bookWords(.sight).opened, "開始賣了")
        XCTAssertEqual(bookWords(.cafe).page, "訂位頁")
    }

    func test怎麼訂_已經是一句就照寫_沒寫就用網站名() throws {
        func body(_ b: BookInfo) -> String {
            let fact: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in bFact(b) }
            return remindersOf(garden(2), "2026-11-25", fact: fact, checkItems: false).first?.body ?? ""
        }
        let full: BookInfo = BookInfo(how: "官網預約，每人 10 張。", opensDays: 6, opensAt: "10:00")
        XCTAssertTrue(body(full).hasSuffix("要去。官網預約，每人 10 張。"), body(full))
        let host: BookInfo = BookInfo(how: "", url: "https://www.klook.com/x", opensDays: 6, opensAt: "10:00")
        XCTAssertTrue(body(host).hasSuffix("要去。到 klook.com 訂。"), body(host))
        let empty: BookInfo = BookInfo(how: "", opensDays: 6, opensAt: "10:00")
        XCTAssertTrue(body(empty).hasSuffix("要去。"), body(empty))
    }

    func test提醒的時間給人看_早上中午下午晚上凌晨() {
        func text(_ on: String, _ minutes: Int) -> String {
            return remindWhen(Reminder(id: "t", on: on, at: taiwanSeconds(on, minutes), title: "", body: ""), "2026-11-25")
        }
        XCTAssertEqual(text("2026-12-02", 15), "12/2（三）凌晨 0:15（台灣時間）")
        XCTAssertEqual(text("2026-12-02", 12 * 60 + 45), "12/2（三）中午 12:45（台灣時間）")
        XCTAssertEqual(text("2026-12-02", 14 * 60 + 45), "12/2（三）下午 2:45（台灣時間）")
        XCTAssertEqual(text("2026-12-02", 23 * 60 + 15), "12/2（三）晚上 11:15（台灣時間）")
        let plain: Reminder = Reminder(id: "t", on: "2026-12-02", at: nil, title: "", body: "")
        XCTAssertEqual(remindWhen(plain, "2026-11-25"), "12/2（三）早上 9 點")
        // 離今天超過 300 天：帶年份
        XCTAssertEqual(remindWhen(plain, "2025-11-25"), "2026/12/2（三）早上 9 點")
        let timed: Reminder = Reminder(
            id: "t", on: "2028-01-05", at: taiwanSeconds("2028-01-05", 8 * 60 + 45), title: "", body: "")
        XCTAssertEqual(remindWhen(timed, "2026-12-20"), "2028/1/5（三）早上 8:45（台灣時間）")
    }

    func test韓國半夜開賣_提醒落在台灣前一天晚上() throws {
        let b: BookInfo = BookInfo(how: "官網", opensDays: 7, opensAt: "00:10")
        let fact: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in bFact(b) }
        let r: Reminder = try XCTUnwrap(remindersOf(garden(2), "2026-11-25", fact: fact, checkItems: false).first)
        // 韓國 12/1 00:10＝台灣 11/30 23:10，前 15 分鐘是 22:55
        XCTAssertEqual(r.on, "2026-11-30")
        XCTAssertEqual(r.at, taiwanSeconds("2026-11-30", 22 * 60 + 55))
        XCTAssertTrue(r.title.contains("23:10"), r.title)
        let when: DateComponents = try XCTUnwrap(reminderTime(r))
        XCTAssertEqual(when.month, 11)
        XCTAssertEqual(when.day, 30)
        XCTAssertEqual(when.hour, 23)
        XCTAssertEqual(when.minute, 55)
    }

    func test有開賣日沒有幾點_那天早上九點() throws {
        let b: BookInfo = BookInfo(how: "官網", opensDays: 6)
        let fact: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in bFact(b) }
        let list: [Reminder] = remindersOf(garden(2), "2026-11-25", fact: fact, checkItems: false)
        XCTAssertEqual(list.count, 1)
        XCTAssertEqual(list.first?.on, "2026-12-02")
        XCTAssertNil(list.first?.at)
        // 那天早上九點過了：併進明天那一則
        let late: [Reminder] = remindersOf(garden(2), "2026-12-02", now: tw("2026-12-02", "9:01"), fact: fact, zone: TAIPEI, checkItems: false)
        XCTAssertEqual(late.count, 1)
        XCTAssertEqual(late.first?.on, "2026-12-03")
        XCTAssertEqual(late.first?.id, "0-all")
    }

    func test開賣過了還沒勾_併進合併那一則_提醒過的那一刻不再排() throws {
        // 8:45 過了、9:00 還沒到：開賣前那則不排了，也不會變成沒有提醒
        let edges: [String] = ["8:45", "8:50", "9:00", "20:00"]
        for at in edges {
            let list: [Reminder] = remindersOf(garden(2), "2026-12-02", now: tw("2026-12-02", at), fact: gardenFact, checkItems: false)
            XCTAssertEqual(list.count, 1, at)
            XCTAssertNil(list.first?.at, at)
            XCTAssertEqual(list.first?.on, "2026-12-03", at)
            XCTAssertTrue(list.first?.body.contains("昌德宮與後苑") ?? false, at)
        }
        let early: [Reminder] = remindersOf(garden(2), "2026-12-02", now: tw("2026-12-02", "8:44"), fact: gardenFact, checkItems: false)
        XCTAssertEqual(early.first?.at, taiwanSeconds("2026-12-02", 8 * 60 + 45))
    }

    func test不知道的和開賣過了的_同一趟只有一則_還沒開賣的不在裡面() throws {
        var t: Trip = bTrip()
        bPut(&t, 1, .am, bStop("x", "公演"))
        bPut(&t, 2, .am, bStop("g", "昌德宮與後苑"))
        bPut(&t, 3, .am, bStop("y", "韓定食"))
        var d: AppState = AppState()
        d.trip = t
        let list: [Reminder] = remindersOf(d, "2026-11-16", fact: gardenFact, checkItems: false)
        XCTAssertEqual(list.count, 2)
        let all: Reminder = try XCTUnwrap(list.first)
        XCTAssertEqual(all.on, "2026-11-30")
        XCTAssertEqual(all.title, "首爾 5 天・12/7（一）出發，有要先訂的站")
        XCTAssertEqual(all.body, "還沒標成訂好：公演、韓定食。", "標題講過的不再講一次")
        XCTAssertFalse(all.body.contains("後苑"), all.body)
    }

    func test勾了_拔了_已經出發_都不排() {
        var checked: AppState = garden(2)
        checked.checks["b_g"] = true
        XCTAssertEqual(remindersOf(checked, "2026-11-25", fact: gardenFact, checkItems: false), [])
        var pulled: AppState = garden(2)
        if var t = pulled.trip, let x = findItem(t, "g") {
            t.slots[x.si].items[x.ii].status = .pulled
            pulled.trip = t
        } else {
            XCTFail("找不到那一站")
        }
        XCTAssertEqual(remindersOf(pulled, "2026-11-25", fact: gardenFact, checkItems: false), [])
        XCTAssertEqual(remindersOf(garden(5), "2026-12-07", fact: gardenFact, checkItems: false), [], "出發那天")
        XCTAssertEqual(remindersOf(garden(5), "2027-01-01", fact: gardenFact, checkItems: false), [], "早就回來了")
        XCTAssertEqual(remindersOf(AppState(), "2026-11-25", fact: gardenFact, checkItems: false), [], "沒有這趟")
    }

    func test明天就出發_開賣過了的沒有提醒() {
        XCTAssertEqual(remindersOf(garden(1), "2026-12-06", fact: gardenFact, checkItems: false), [])
    }

    func test其他排好的也提醒_收起來的不提醒_同名同日分得開() throws {
        var d: AppState = garden(2)
        let trip: Trip = try XCTUnwrap(d.trip)
        d.shelf = [Shelved(id: "s1", trip: trip), Shelved(id: "s2", trip: trip, shut: true)]
        let list: [Reminder] = remindersOf(remindState(d), "2026-11-25", fact: gardenFact, checkItems: false)
        XCTAssertEqual(list.count, 2, "收起來的那趟不算")
        XCTAssertEqual(list.first?.title, list.last?.title)
        XCTAssertEqual(list.first?.on, list.last?.on)
        XCTAssertNotEqual(list.first?.id, list.last?.id)
        // 架上那趟的勾選跟著自己那一趟
        d.shelf[0].checks["b_g"] = true
        XCTAssertEqual(remindersOf(remindState(d), "2026-11-25", fact: gardenFact, checkItems: false).count, 1)
    }

    func test同一趟同一站排兩次_提醒分得開() {
        var t: Trip = bTrip()
        bPut(&t, 2, .am, bStop("g", "昌德宮與後苑"))
        bPut(&t, 2, .pm, bStop("g", "昌德宮與後苑"))
        var d: AppState = AppState()
        d.trip = t
        let ids: [String] = remindersOf(d, "2026-11-25", fact: gardenFact, checkItems: false).map { (r: Reminder) -> String in r.id }
        XCTAssertEqual(ids.count, 2)
        XCTAssertEqual(Set(ids).count, 2)
    }

    func test最多40則_照時間先後留前面的() throws {
        // 第 n 站在出發前 n 天開賣
        var t: Trip = bTrip()
        for n in 1...50 {
            bPut(&t, 1, .am, bStop("s\(n)", "站\(n)"))
        }
        var d: AppState = AppState()
        d.trip = t
        let fact: (String) -> PlaceFact? = { (id: String) -> PlaceFact? in
            let n: Int = Int(id.dropFirst()) ?? 0
            return bFact(BookInfo(how: "官網", opensDays: n, opensAt: "10:00"))
        }
        let list: [Reminder] = remindersOf(d, "2026-10-01", fact: fact, checkItems: false)
        XCTAssertEqual(list.count, 40)
        XCTAssertTrue(list.first?.title.hasPrefix("站50 ") ?? false)
        XCTAssertTrue(list.last?.title.hasPrefix("站11 ") ?? false)
        for i in 1..<list.count {
            XCTAssertLessThan(remindSeconds(list[i - 1]), remindSeconds(list[i]))
        }
    }

    /* ---------- 最晚要決定的那天 ---------- */

    private func decideFact(_ days: Int, _ opens: Int) -> (String) -> PlaceFact? {
        let b: BookInfo = BookInfo(how: "官網", opensDays: opens, opensAt: "10:00", decideDays: days)
        return { (_: String) -> PlaceFact? in bFact(b) }
    }

    func test最晚決定日_那天早上九點提醒_不保證() throws {
        let list: [Reminder] = remindersOf(garden(2), "2026-11-25", fact: decideFact(3, 6), checkItems: false)
        XCTAssertEqual(list.count, 2)
        let r: Reminder = try XCTUnwrap(list.last)
        XCTAssertEqual(r.on, "2026-12-05")
        XCTAssertNil(r.at)
        XCTAssertTrue(r.body.contains("官網寫今天是免費取消的最後一天"), r.body)
        XCTAssertTrue(r.body.contains("要看訂的那邊怎麼寫"), r.body)
    }

    func test最晚決定日_二手資料不說是官方頁() throws {
        let b: BookInfo = BookInfo(how: "官網", decideDays: 3)
        let fact: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in bFact(b, status: .second) }
        let list: [Reminder] = remindersOf(garden(2), "2026-11-25", fact: fact, checkItems: false)
        let r: Reminder = try XCTUnwrap(list.last)
        XCTAssertEqual(r.on, "2026-12-05")
        XCTAssertFalse(r.body.contains("官網"), r.body)
    }

    func test最晚決定日跟開賣同一天_只留開賣那則() {
        let list: [Reminder] = remindersOf(garden(2), "2026-11-25", fact: decideFact(6, 6), checkItems: false)
        XCTAssertEqual(list.count, 1)
        XCTAssertNotNil(list.first?.at)
    }

    func test最晚決定日過了或勾了_不提醒() {
        func decides(_ d: AppState, _ today: String, _ at: String) -> Int {
            let list: [Reminder] = remindersOf(d, today, now: tw(today, at), fact: decideFact(3, 6), zone: TAIPEI, checkItems: false)
            return list.filter { (r: Reminder) -> Bool in r.id.contains("decide") }.count
        }
        XCTAssertEqual(decides(garden(2), "2026-12-04", "20:00"), 1)
        XCTAssertEqual(decides(garden(2), "2026-12-05", "8:00"), 1, "那天九點前還排得到")
        XCTAssertEqual(decides(garden(2), "2026-12-05", "9:00"), 0)
        XCTAssertEqual(decides(garden(2), "2026-12-06", "8:00"), 0)
        var checked: AppState = garden(2)
        checked.checks["b_g"] = true
        XCTAssertEqual(decides(checked, "2026-11-25", "8:00"), 0)
    }

    func test旅途中_開賣和最後決定日還沒到的提醒還在_整趟走完就沒有() throws {
        // 12/7 到 12/11。第 5 天 12/11 要去：12/9 開賣、12/10 最後決定
        let fact: (String) -> PlaceFact? = decideFact(1, 2)
        let list: [Reminder] = remindersOf(garden(5), "2026-12-08", fact: fact, checkItems: false)
        XCTAssertEqual(list.count, 2, "旅途第 2 天，兩則都還在")
        XCTAssertEqual(list.first?.at, taiwanSeconds("2026-12-09", 8 * 60 + 45))
        let decide: Reminder = try XCTUnwrap(list.last)
        XCTAssertEqual(decide.on, "2026-12-10")
        XCTAssertNil(decide.at)
        XCTAssertEqual(remindersOf(garden(5), "2026-12-07", fact: fact, checkItems: false).count, 2, "出發那天")
        // 開賣過了只剩最後決定日，不會多出合併那一則
        let later: [Reminder] = remindersOf(garden(5), "2026-12-09", now: tw("2026-12-09", "20:00"), fact: fact, checkItems: false)
        XCTAssertEqual(later, [decide])
        // 勾了就沒有
        var checked: AppState = garden(5)
        checked.checks["b_g"] = true
        XCTAssertEqual(remindersOf(checked, "2026-12-08", fact: fact, checkItems: false), [])
        // 最後一天還算在旅途中，隔天才是走完
        let last: (String) -> PlaceFact? = decideFact(0, 2)
        XCTAssertEqual(remindersOf(garden(5), "2026-12-11", now: tw("2026-12-11", "8:00"), fact: last, checkItems: false).count, 1)
        XCTAssertEqual(remindersOf(garden(5), "2026-12-12", fact: last, checkItems: false), [])
        // 走完了：就算資料寫的日子還沒到也不提醒（去的那天排在行程外面）
        var odd: AppState = garden(5)
        odd.trip?.days = 1
        XCTAssertEqual(remindersOf(odd, "2026-12-07", fact: fact, checkItems: false).count, 2)
        XCTAssertEqual(remindersOf(odd, "2026-12-08", fact: fact, checkItems: false), [])
    }

    /* ---------- 出發前再查一次 ---------- */

    private let calm: SeoulChecked = SeoulChecked(
        checked: "2026-11-25", facts: [:], drop: [], add: [], lunar: [:], holidays: [], dated: [])

    func test核對過的站_休館就明講_沒休就不提_沒核對的照舊列出() {
        var t: Trip = bTrip()
        bPut(&t, 2, .am, bStop("k", "景福宮", book: false, tip: "週二休館"))
        bPut(&t, 3, .am, bStop("m", "博物館", book: false, tip: "有休館日"))
        bPut(&t, 4, .am, bStop("u", "美術館", book: false, tip: "有休館日"))
        bPut(&t, 4, .pm, bStop("z", "咖啡廳", book: false))
        let fact: (String) -> PlaceFact? = { (id: String) -> PlaceFact? in
            if id != "k" && id != "m" { return nil }
            return PlaceFact(status: .official, checked: "2026-11-25", src: [], closed: [2])
        }
        XCTAssertEqual(closedLines(t, fact: fact, calm), ["第 2 天景福宮那天不開（每週二休）"])
        let left: [String] = recheckStops(t, fact: fact).map { (x: Stop) -> String in x.id }
        XCTAssertEqual(left, ["u"])
        XCTAssertEqual(
            recheckText(t, 3, fact: fact, calm),
            "還有 3 天出發。第 2 天景福宮那天不開（每週二休）。這 1 站的訂位、休息日或班次，再查一次：美術館。")
    }

    func test沒查到的不當成核對過_休館照closedWhy_都沒有就沒有橫幅() {
        var t: Trip = bTrip()
        bPut(&t, 2, .am, bStop("k", "景福宮", book: false, tip: "週二休館"))
        let none: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in
            PlaceFact(status: .none, checked: "2026-11-25", src: [], closed: [2])
        }
        XCTAssertEqual(closedLines(t, fact: none, calm), ["第 2 天景福宮那天不開（每週二休）"], "不看核對狀態")
        XCTAssertEqual(recheckStops(t, fact: none).count, 1)
        // 核對過但沒查到哪天休，須知又寫了休館：還是要他再查
        let blank: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in
            PlaceFact(status: .official, checked: "2026-11-25", src: [])
        }
        XCTAssertEqual(recheckStops(t, fact: blank).count, 1)
        let open: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in
            PlaceFact(status: .second, checked: "2026-11-25", src: [], closed: [])
        }
        XCTAssertNil(recheckText(t, 3, fact: open, calm))
        XCTAssertNil(recheckText(bTrip(), 3, fact: noFact, calm))
    }

    func test去過的不再說休館_歇業的講去不了() {
        var t: Trip = bTrip()
        bPut(&t, 2, .am, bStop("k", "老店", book: false))
        let gone: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in
            PlaceFact(status: .second, checked: "2026-11-25", src: [], gone: "已歇業")
        }
        XCTAssertEqual(closedLines(t, fact: gone, calm), ["第 2 天老店去不了（已歇業）"])
        if let x = findItem(t, "k") {
            t.slots[x.si].items[x.ii].status = .pulled
        }
        XCTAssertEqual(closedLines(t, fact: gone, calm), [])
    }

    /* ---------- 改完才出現的提醒 ---------- */

    /// 景福宮週二休
    private func tuesday(_ id: String, _ iso: String) -> String? {
        return id == "k" && dowOf(iso) == 2 ? "每週二休" : nil
    }

    private func palace(_ day: Int) -> Trip {
        var t: Trip = bTrip()
        bPut(&t, day, .am, bStop("k", "景福宮", book: false))
        return t
    }

    func test這一輪才出現的才講_原本就有的不重複() {
        let shut: Trip = palace(2)
        let open: Trip = palace(3)
        XCTAssertEqual(newWarnings(open, shut, closed: tuesday), closedNotes(shut, closed: tuesday))
        XCTAssertEqual(newWarnings(open, shut, closed: tuesday).count, 1)
        XCTAssertEqual(newWarnings(shut, shut, closed: tuesday), [], "沒有改動")
        XCTAssertEqual(newWarnings(shut, open, closed: tuesday), [], "移走了就不講")
        var more: Trip = shut
        bPut(&more, 4, .pm, bStop("z", "咖啡廳", book: false))
        XCTAssertEqual(newWarnings(shut, more, closed: tuesday), [], "改的是別站，休館那站不重複講")
        XCTAssertEqual(newClosedNotes(shut, more, closed: tuesday), [])
    }

    func test太滿的也只講這一輪才出現的() {
        func big(_ n: Int) -> Trip {
            var t: Trip = bTrip()
            for i in 0..<n {
                var it: Stop = bStop("L\(i)", "大站\(i)", book: false)
                it.s = .L
                bPut(&t, 1, .pm, it)
            }
            return t
        }
        XCTAssertEqual(newWarnings(big(2), big(3), closed: tuesday).count, 1)
        XCTAssertEqual(newWarnings(big(3), big(4), closed: tuesday).count, 1, "變得更滿要講")
        XCTAssertEqual(newWarnings(big(3), big(3), closed: tuesday), [])
        XCTAssertEqual(newWarnings(big(3), big(2), closed: tuesday), [])
        XCTAssertEqual(newClosedNotes(big(2), big(3), closed: tuesday), [], "太滿不是休館")
    }

    func test只改出發日_星期幾變了才講休館() {
        let open: Trip = palace(3)
        var moved: Trip = open
        moved.start = "2026-12-06"
        XCTAssertEqual(newClosedNotes(open, moved, closed: tuesday).count, 1, "第 3 天變成週二")
        var named: Trip = moved
        named.name = "跟媽媽"
        XCTAssertEqual(newClosedNotes(moved, named, closed: tuesday), [], "只改名字")
    }

    func test休館接在後面_兩條以內照寫_超過就列站名() {
        let shut: ClosedCheck = { (_: String, iso: String) -> String? in dowOf(iso) == 2 ? "每週二休" : nil }
        func tail(_ names: [String]) -> String {
            var t: Trip = bTrip()
            for n in names { bPut(&t, 3, .am, bStop("k" + n, n, book: false)) }
            var moved: Trip = t
            moved.start = "2026-12-06"
            return closedTail(t, moved, closed: shut)
        }
        XCTAssertEqual(tail([]), "")
        XCTAssertEqual(
            tail(["甲", "乙"]), "第 3 天 12/8（二）「甲」不開：每週二休。第 3 天 12/8（二）「乙」不開：每週二休。")
        XCTAssertEqual(tail(["甲", "乙", "丙"]), "有 3 站的開門時間要注意，點開那一站看：甲、乙、丙。")
    }

    /* ---------- 跟著日期走的字 ---------- */

    private let dated: SeoulChecked = SeoulChecked(
        checked: "2026-11-25", facts: [:], drop: [], add: [], lunar: [:], holidays: [],
        dated: [
            DatedText(id: "c1", until: "9999-12-31", before: "{start} 到，{minus3} 起可以填", after: ""),
            DatedText(id: "c2", until: "2026-12-31", before: "不用辦，你 {start} 到", after: "要再查，你 {start} 到"),
        ])

    func test跟著日期走的字_期限當天還是前一種_隔天換() {
        XCTAssertEqual(datedText("c2", "原本", "2026-12-07", dated), "不用辦，你 12/7（一） 到")
        XCTAssertEqual(datedText("c2", "原本", "2026-12-31", dated), "不用辦，你 12/31（四） 到")
        XCTAssertEqual(datedText("c2", "原本", "2027-01-01", dated), "要再查，你 2027/1/1（五） 到", "跟期限不同年，帶年份")
        XCTAssertEqual(datedText("c1", "原本", "2027-01-01", dated), "1/1（五） 到，12/29（二） 起可以填")
        XCTAssertEqual(datedText("c2", "原本", nil, dated), "原本", "沒有這趟")
        XCTAssertEqual(datedText("c3", "原本", "2027-01-01", dated), "原本", "沒有跟日期走的版本")
    }

    func test過了期限才比較急() {
        XCTAssertFalse(datedLate("c2", "2026-12-31", dated))
        XCTAssertTrue(datedLate("c2", "2027-01-01", dated))
        XCTAssertFalse(datedLate("c2", nil, dated))
        XCTAssertFalse(datedLate("c1", "2027-01-01", dated))
        XCTAssertFalse(datedLate("c9", "2027-01-01", dated))
    }

    /* ---------- 還沒標訂好的：給了今天就不算過了的日子 ---------- */

    func test還沒標訂好的_給了今天就不算過了那天的站() {
        var t: Trip = bTrip()
        bPut(&t, 1, .am, bStop("a", "第一天的"))
        bPut(&t, 3, .am, bStop("b", "第三天的"))
        func ids(_ today: String?) -> [String] {
            return unbookedOf(t, [:], today: today).map { (x: Stop) -> String in x.id }
        }
        XCTAssertEqual(ids(nil), ["a", "b"], "沒給今天，跟原本一樣全算")
        XCTAssertEqual(ids("2026-11-25"), ["a", "b"], "還沒出發")
        XCTAssertEqual(ids("2026-12-07"), ["a", "b"], "第 1 天當天還算")
        XCTAssertEqual(ids("2026-12-09"), ["b"], "第 1 天過了；第 3 天當天還算")
        XCTAssertEqual(ids("2026-12-10"), [])
        XCTAssertEqual(unbookedOf(t, ["b_b": true], today: "2026-12-08").count, 0, "標訂好了的本來就不算")
    }

    /* ---------- 檢查表的提醒：電子入境卡、過了公告期限要再查的 ---------- */

    private let cardData: SeoulChecked = SeoulChecked(
        checked: "2026-12-16", facts: [:], drop: [], add: [], lunar: [:], holidays: [],
        dated: [
            DatedText(
                id: "c1", until: "9999-12-31", before: "你 {start}到，抵達前 72 小時內可以線上填", after: "",
                url: "https://www.e-arrivalcard.go.kr"),
            DatedText(
                id: "c2", until: "2026-12-31", before: "K-ETA 不用辦", after: "K-ETA 再查一次，你 {start}到",
                url: "https://www.k-eta.go.kr"),
        ])

    private func plainState(_ start: String) -> AppState {
        var d: AppState = AppState()
        d.trip = bTrip(start)
        return d
    }

    func test入境卡_抵達前2天早上九點提醒_內文用資料原句加官網() throws {
        let list: [Reminder] = remindersOf(plainState("2026-12-07"), "2026-11-25", fact: noFact, zone: TAIPEI, cardData)
        XCTAssertEqual(list.count, 1)
        let r: Reminder = try XCTUnwrap(list.first)
        XCTAssertEqual(r.id, "0-check-c1")
        XCTAssertEqual(r.on, "2026-12-05", "12/7 到，前 2 天")
        XCTAssertNil(r.at, "手機當地早上九點")
        XCTAssertEqual(r.title, "首爾 5 天・12/7（一）出發，電子入境卡可以填了")
        XCTAssertEqual(r.body, "你 12/7（一）到，抵達前 72 小時內可以線上填。官網 e-arrivalcard.go.kr。")
        XCTAssertEqual(remindWhen(r, "2026-11-25"), "12/5（六）早上 9 點")
    }

    func test入境卡_打勾了_過了九點_出發了_都不提醒() {
        var done: AppState = plainState("2026-12-07")
        done.checks["c1"] = true
        XCTAssertEqual(remindersOf(done, "2026-11-25", fact: noFact, zone: TAIPEI, cardData), [])
        let d: AppState = plainState("2026-12-07")
        let early: [Reminder] = remindersOf(
            d, "2026-12-05", now: tw("2026-12-05", "8:59"), fact: noFact, zone: TAIPEI, cardData)
        XCTAssertEqual(early.count, 1)
        let late: [Reminder] = remindersOf(
            d, "2026-12-05", now: tw("2026-12-05", "9:01"), fact: noFact, zone: TAIPEI, cardData)
        XCTAssertEqual(late, [])
        XCTAssertEqual(remindersOf(d, "2026-12-07", fact: noFact, zone: TAIPEI, cardData), [], "出發那天")
        XCTAssertEqual(remindersOf(d, "2026-11-25", fact: noFact, zone: TAIPEI, checkItems: false, cardData), [])
    }

    func test過了公告期限的KETA_出發前七天一則_打勾了就沒有() throws {
        let d: AppState = plainState("2027-01-10")
        let list: [Reminder] = remindersOf(d, "2026-12-20", fact: noFact, zone: TAIPEI, cardData)
        XCTAssertEqual(list.map { (r: Reminder) -> String in r.id }, ["0-late-c2", "0-check-c1"], "照時間先後")
        let late: Reminder = try XCTUnwrap(list.first)
        XCTAssertEqual(late.on, "2027-01-03")
        XCTAssertEqual(late.body, "K-ETA 再查一次，你 2027/1/10（日）到。官網 k-eta.go.kr。")
        // 不到七天：明天
        let soon: [Reminder] = remindersOf(d, "2027-01-06", fact: noFact, zone: TAIPEI, cardData)
        XCTAssertEqual(soon.first?.id, "0-late-c2")
        XCTAssertEqual(soon.first?.on, "2027-01-07")
        var done: AppState = d
        done.checks["c2"] = true
        let ids: [String] = remindersOf(done, "2026-12-20", fact: noFact, zone: TAIPEI, cardData).map { (r: Reminder) -> String in r.id }
        XCTAssertEqual(ids, ["0-check-c1"])
        // 期限內到的不用再查
        let inTime: [Reminder] = remindersOf(plainState("2026-12-30"), "2026-12-10", fact: noFact, zone: TAIPEI, cardData)
        XCTAssertEqual(inTime.map { (r: Reminder) -> String in r.id }, ["0-check-c1"])
    }

    func test出發在後年的提醒_標題帶年份_兩則看得出差別() throws {
        var d: AppState = plainState("2028-01-10")
        if var t = d.trip {
            bPut(&t, 2, .am, bStop("x", "公演"))
            d.trip = t
        }
        let list: [Reminder] = remindersOf(d, "2026-12-20", fact: noFact, zone: TAIPEI, cardData)
        let titles: [String] = list.map { (r: Reminder) -> String in r.title }
        XCTAssertTrue(titles.contains("首爾 5 天・2028/1/10（一）出發，有要先訂的站"), titles.joined(separator: "、"))
        XCTAssertTrue(titles.contains("首爾 5 天・2028/1/10（一）出發，有一件事要再查"), titles.joined(separator: "、"))
        XCTAssertEqual(Set(titles).count, titles.count)
    }

    func test今日的提醒清單_收起來的趟不列_現在這趟還在() throws {
        var d: AppState = garden(2)
        var gone: Trip = try XCTUnwrap(d.trip)
        gone.name = "不去了的那趟"
        d.shelf = [Shelved(id: "s1", trip: gone, shut: true)]
        let all: [Reminder] = remindersOf(d, "2026-11-25", fact: gardenFact, zone: TAIPEI, cardData)
        XCTAssertTrue(all.contains { (r: Reminder) -> Bool in r.title.contains("不去了的那趟") }, "沒濾掉的話會列進來")
        let shown: [Reminder] = remindersOf(remindState(d), "2026-11-25", fact: gardenFact, zone: TAIPEI, cardData)
        XCTAssertFalse(shown.isEmpty)
        // 今日看編號 0 開頭的知道是現在這趟
        XCTAssertTrue(shown.allSatisfy { (r: Reminder) -> Bool in r.id.hasPrefix("0-") })
        XCTAssertEqual(remindState(d).trip, d.trip)
    }

    func test要先訂的那一列_離今天太遠的帶年份() throws {
        var t: Trip = bTrip("2028-01-10")
        bPut(&t, 2, .am, bStop("g", "昌德宮與後苑"))
        let r: BookRow = try XCTUnwrap(bookPlan(t, [:], "2026-12-20", fact: gardenFact).first)
        XCTAssertEqual(bookWhen(r, "2026-12-20"), "第 2 天 2028/1/11（二）上午")
        XCTAssertEqual(bookWhen(r, "2027-12-20"), "第 2 天 1/11（二）上午")
        XCTAssertEqual(bookOpenText(r, "2026-12-20"), "2028/1/5（三）9:00 開始賣票（台灣時間）")
        XCTAssertEqual(bookOpenText(r, "2027-12-20"), "1/5（三）9:00 開始賣票（台灣時間）")
    }

    /* ---------- 今日那句：要先訂的都還沒開賣 ---------- */

    func test都還沒開賣_寫最早哪天開賣_有一站能訂或不知道就不寫() throws {
        let trip: Trip = try XCTUnwrap(garden(2).trip)
        XCTAssertEqual(
            notOnSaleLine(trip, [:], "2026-11-25", fact: gardenFact),
            "還有 1 站要先訂，現在還不能訂。12/2（三）9:00（台灣時間）「昌德宮與後苑」開始賣票。")
        XCTAssertEqual(
            notOnSaleLine(trip, [:], "2026-12-02", now: tw("2026-12-02", "8:00"), fact: gardenFact),
            "還有 1 站要先訂，現在還不能訂。今天 9:00（台灣時間）「昌德宮與後苑」開始賣票。")
        XCTAssertNil(
            notOnSaleLine(trip, [:], "2026-12-02", now: tw("2026-12-02", "9:00"), fact: gardenFact), "開賣了")
        XCTAssertNil(notOnSaleLine(trip, ["b_g": true], "2026-11-25", fact: gardenFact), "標訂好了，沒有要訂的")

        // 兩站都還沒開賣：寫最早那一站
        var two: Trip = trip
        bPut(&two, 4, .am, bStop("h", "韓定食"))
        let both: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in bFact(GARDEN) }
        XCTAssertEqual(
            notOnSaleLine(two, [:], "2026-11-25", fact: both),
            "還有 2 站要先訂，現在都還不能訂。最早 12/2（三）9:00（台灣時間）「昌德宮與後苑」開始賣票。")
        // 另一站不知道哪天開賣：說不定現在就能訂
        XCTAssertNil(notOnSaleLine(two, [:], "2026-11-25", fact: gardenFact))
        // 後苑已經開賣，另一站還沒
        XCTAssertNil(notOnSaleLine(two, [:], "2026-12-03", fact: both))
    }

    func test都還沒開賣_不知道幾點的照實講() throws {
        let trip: Trip = try XCTUnwrap(garden(2).trip)
        let fact: (String) -> PlaceFact? = { (_: String) -> PlaceFact? in bFact(BookInfo(how: "官網", opensDays: 6)) }
        XCTAssertEqual(
            notOnSaleLine(trip, [:], "2026-11-25", fact: fact),
            "還有 1 站要先訂，現在還不能訂。12/2（三）「昌德宮與後苑」開始賣票，幾點還不知道。")
        XCTAssertNil(notOnSaleLine(trip, [:], "2026-12-02", fact: fact), "今天開賣、不知道幾點，可能已經能訂")
    }

    /* ---------- 手機答的句子：講白話、一站一行 ---------- */

    func test手機答接下來去哪_講白話() {
        var first: Stop = bStop("x", "仁寺洞街", book: false)
        first.a = .B
        var t: Trip = bTrip()
        bPut(&t, 2, .am, first)
        bPut(&t, 2, .pm, bStop("y", "自己加的店", book: false))
        var d: AppState = AppState()
        d.trip = t
        let am: TripNow = TripNow(day: 2, part: .am, clock: "09:00")
        XCTAssertEqual(phoneAnswer("接下來去哪", d, 2, nil, am), "上午去仁寺洞街，在仁寺洞、益善洞附近。")
        let pm: TripNow = TripNow(day: 2, part: .pm, clock: "14:00")
        XCTAssertEqual(phoneAnswer("接下來去哪", d, 2, nil, pm), "下午去自己加的店。", "不知道在哪一帶就不寫")
    }

    func test手機答要注意什麼_一站一行_日期不疊括號() {
        var t: Trip = bTrip()
        bPut(&t, 2, .am, bStop("x", "公演", book: false, tip: "要脫鞋"))
        bPut(&t, 2, .pm, bStop("y", "韓定食", book: false, tip: "只收現金"))
        var d: AppState = AppState()
        d.trip = t
        XCTAssertEqual(
            phoneAnswer("第 2 天要注意什麼", d, 2, nil, nil),
            "第 2 天・12/8（二）要注意的：\n公演：要脫鞋\n韓定食：只收現金\n"
                + "這些是資料裡寫的，還沒查過對不對。幾點開、門票多少錢，去之前查一下。")
        XCTAssertEqual(phoneAnswer("第 3 天要注意什麼", d, 2, nil, nil), "第 3 天・12/9（三）沒有排站。")
    }

    /* ---------- 匯率：沒填先用估的 ---------- */

    func test沒填匯率用估的_填了用自己的() {
        XCTAssertEqual(rateInUse(nil).rate, EST_RATE)
        XCTAssertFalse(rateInUse(nil).own)
        XCTAssertFalse(rateInUse(0).own, "0 當成沒填")
        XCTAssertEqual(rateInUse(25.5).rate, 25.5)
        XCTAssertTrue(rateInUse(25.5).own)
        XCTAssertEqual(rateDayText("2026-11-14"), "2026/11/14")
        XCTAssertEqual(rateFromText(false), "照估的匯率算")
        var t: Trip = bTrip()
        addSpend(&t, 12000, "煎餅")
        let est: SpendSum = spendSum(t.spend ?? [], rateInUse(t.rate).rate)
        XCTAssertEqual(spendSumText(est, own: false), "1 筆，一共 ₩ 12,000，約 NT$ 276（照估的匯率算）")
        XCTAssertEqual(spendSumText(est), "1 筆，一共 ₩ 12,000，約 NT$ 276（照你填的匯率算）", "沒說就是自己填的，跟原本一樣")
    }
}
