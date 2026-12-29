// 最後一天幾點的飛機或車（TripDepart.swift）：估的出發時間、哪幾段排得了、改了哪些站放到下次再來、今日頁、提醒、送給 AI 的字。
// 沒填的時候一切要跟以前一樣。
import XCTest

@testable import RadishCore

final class TripDepartTests: XCTestCase {
    private func dep(_ at: String, _ from: String? = nil) -> TripDepart {
        return TripDepart(at: at, from: from)
    }

    /// 2026-12-04 出發五天，最後一天是 12/8（二）
    private func draft(_ leave: Part = .eve, _ depart: TripDepart? = nil) -> TripDraft {
        return TripDraft(
            city: "seoul", base: .D, start: "2026-12-04", days: 5, arrive: .pm, leave: leave, people: 2,
            depart: depart)
    }

    private func blank(_ leave: Part = .eve, _ depart: TripDepart? = nil) -> Trip {
        return blankTrip(draft(leave, depart))
    }

    private func openParts(_ t: Trip, _ day: Int) -> [Part] {
        return PARTS.filter { (p: Part) -> Bool in slotAt(t, day, p) != nil }
    }

    /* ---------- 幾點要出發 ---------- */

    func test仁川_金浦_沒寫地方_火車() {
        XCTAssertEqual(departBy(dep("20:00", "仁川機場"), leave: .eve, pack: true), 15 * 60 + 30)
        XCTAssertEqual(departBy(dep("20:00", "金浦機場"), leave: .eve, pack: true), 16 * 60)
        XCTAssertEqual(departBy(dep("20:00"), leave: .eve, pack: true), 15 * 60 + 30)
        XCTAssertEqual(departBy(dep("20:00", "首爾站"), leave: .eve, pack: true), 18 * 60 + 10, "車提早 1 小時、路上 45 分，往前取整十分")
        XCTAssertNil(departBy(dep("二十點"), leave: .eve, pack: true))
    }

    func test寫的地方認得出是哪一種() {
        let table: [(String?, DepartKind)] = [
            (nil, .air), ("ICN 第二航廈", .incheon), ("Gimpo", .gimpo), ("關西空港", .air), ("香港機場", .air),
            ("京都站", .road), ("高鐵左營", .road), ("釜山客運碼頭", .road), ("朋友家", .air),
        ]
        for x in table {
            XCTAssertEqual(departKind(dep("20:00", x.0)), x.1, x.0 ?? "沒寫")
        }
    }

    func test哪幾段排得了_來不及的不排() {
        XCTAssertEqual(leaveBy(.eve, dep("20:00", "仁川機場"), pack: true), .pm, "15:30 就要走，下午不排")
        XCTAssertEqual(leaveBy(.eve, dep("22:00", "仁川機場"), pack: true), .eve)
        XCTAssertEqual(leaveBy(.pm, dep("14:00", "仁川機場"), pack: true), .am, "9:30 就要走")
        XCTAssertEqual(leaveBy(.am, dep("20:00", "首爾站"), pack: true), .eve, "照時間算，不照選的")
    }

    func test凌晨的班次_沒說隔天就當最後一天凌晨() {
        let d: TripDepart = dep("1:30", "仁川機場")
        for leave in [Part.am, .pm] {
            XCTAssertEqual(departMinute(d, leave: leave), 90)
            XCTAssertEqual(departBy(d, leave: leave, pack: true), -180)
            XCTAssertEqual(leaveBy(leave, d, pack: true), .am)
        }
        XCTAssertEqual(departClock(-180), "前一晚 21:00")
        XCTAssertEqual(departMinute(d, leave: .eve), 1530)
        XCTAssertEqual(leaveBy(.eve, d, pack: true), .eve, "過了半夜才走，白天都有空")
        XCTAssertEqual(departNote(d, leave: .am, pack: true)?.contains("前一晚也別排太晚"), true)
    }

    func test轉滾輪_幾點走那一題跟著換() {
        XCTAssertEqual(departLeave("9:00", was: nil, leave: .eve), .am)
        XCTAssertEqual(departLeave("15:00", was: nil, leave: .eve), .pm)
        XCTAssertEqual(departLeave("20:00", was: nil, leave: .am), .eve)
        XCTAssertEqual(departLeave("1:30", was: dep("20:00"), leave: .eve), .am, "剛轉到半夜，先當最後一天凌晨")
        XCTAssertEqual(departLeave("1:40", was: dep("1:30"), leave: .eve), .eve, "選過隔天的留著")
        XCTAssertEqual(departLeave("1:40", was: dep("1:30"), leave: .am), .am)
    }

    func test存之前整理() {
        XCTAssertEqual(departClean("8:05", "  仁川機場 "), dep("8:05", "仁川機場"))
        XCTAssertEqual(departClean("20:00", "   "), dep("20:00"))
        XCTAssertNil(departClean(nil, "仁川機場"))
        XCTAssertNil(departClean("25:00", nil))
        XCTAssertEqual(departClean("20:00", String(repeating: "長", count: 50))?.from?.count, DEPART_FROM_MAX)
    }

    /* ---------- 沒填照舊、存檔 ---------- */

    func test沒填_跟以前一樣() {
        for leave in PARTS {
            let t: Trip = blank(leave)
            XCTAssertEqual(t.leaveNow, leave)
            XCTAssertEqual(openParts(t, 5), endsOpenParts(5, .pm, leave, 5))
            XCTAssertNil(departLine(t))
            XCTAssertNil(departToday(t, 5, minute: 600))
            XCTAssertNil(departRemindAt(t))
            XCTAssertEqual(departHabit(t), "")
            XCTAssertFalse(tripHabitText(t, defaultSettings(), whole: true).contains("估的"))
        }
        XCTAssertTrue(tripHabitText(blank(.eve), defaultSettings(), whole: true).contains("最後一天晚上才走"))
        XCTAssertNil(departCheckLine(blank(), start: "2026-12-10", days: 3, depart: nil))
    }

    func test舊檔沒有這一欄_讀得進來() throws {
        let old: String = """
            {"trip":{"start":"2026-12-04","days":3,"arrive":"pm","leave":"eve","people":2,"flight":0,"slots":[]}}
            """
        let t: Trip = try XCTUnwrap(JSONDecoder().decode(AppState.self, from: Data(old.utf8)).trip)
        XCTAssertNil(t.depart)
        XCTAssertEqual(t.leaveNow, .eve)
    }

    func test存了再讀一樣() throws {
        var d: AppState = AppState()
        d.trip = blank(.eve, dep("20:00", "金浦機場"))
        let back: AppState = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.trip, d.trip)
        XCTAssertEqual(back.trip?.depart, dep("20:00", "金浦機場"))
    }

    /* ---------- 排、重排、改時間 ---------- */

    func test排和重排都帶著_走了以後不排() {
        let t: Trip = generate(draft(.eve, dep("20:00", "仁川機場")), defaultSettings())
        XCTAssertEqual(openParts(t, 5), [.am])
        let again: Trip = replanTrip(t, draftOf(t), defaultSettings(), true)
        XCTAssertEqual(again.depart, dep("20:00", "仁川機場"))
        XCTAssertEqual(openParts(again, 5), [.am])
    }

    func test改成早班機_下午的站放到下次再來_不會不見() throws {
        var t: Trip = blank(.eve)
        let am: Int = try XCTUnwrap(slotAt(t, 5, .am))
        let pm: Int = try XCTUnwrap(slotAt(t, 5, .pm))
        t.slots[am].items = [placedStop("早餐店", kr: "", lat: 37.56, lng: 126.98, c: .eat)]
        t.slots[pm].items = [placedStop("下午那家", kr: "", lat: 37.56, lng: 126.98, c: .cafe)]
        t.depart = dep("20:00", "仁川機場")
        var seeds: [Seed] = []
        XCTAssertEqual(reslotEnds(&t, &seeds, arrive: .pm, leave: .eve), ["下午那家"])
        XCTAssertEqual(seeds.map { (x: Seed) -> String in x.n }, ["下午那家"])
        XCTAssertEqual(openParts(t, 5), [.am])
        XCTAssertEqual(dayStops(t, 5).map { (x: Found) -> String in x.it.n }, ["早餐店"], "上午的不動")

        // 拿掉飛機：下午打開
        t.depart = nil
        XCTAssertEqual(reslotEnds(&t, &seeds, arrive: .pm, leave: .eve), [])
        XCTAssertEqual(openParts(t, 5), [.am, .pm])
    }

    func test加天數_新的最後一天照飛機關() throws {
        var t: Trip = blank(.eve, dep("20:00", "仁川機場"))
        var seeds: [Seed] = []
        XCTAssertNotNil(resizeDays(&t, &seeds, days: 6, arrive: .pm, leave: .eve))
        XCTAssertEqual(openParts(t, 5), PARTS)
        XCTAssertEqual(openParts(t, 6), [.am])
    }

    func test改了日期_叫他對一下飛機() throws {
        let d: TripDepart = dep("20:00", "仁川機場")
        let t: Trip = blank(.eve, d)
        let line: String = try XCTUnwrap(departCheckLine(t, start: "2026-12-05", days: 5, depart: d))
        XCTAssertTrue(line.contains("12/9"), line)
        XCTAssertTrue(line.contains("20:00 的飛機"), line)
        XCTAssertNotNil(departCheckLine(t, start: "2026-12-04", days: 6, depart: d))
        XCTAssertNil(departCheckLine(t, start: "2026-12-04", days: 5, depart: d), "日期沒改")
        XCTAssertNil(departCheckLine(t, start: "2026-12-05", days: 5, depart: dep("21:00")), "飛機已經改了")
    }

    /* ---------- 畫面上的字 ---------- */

    func test推出來的時間都寫估() throws {
        let line: String = try XCTUnwrap(departLine(blank(.eve, dep("20:00", "仁川機場"))))
        XCTAssertEqual(line, "20:00 的飛機，從仁川機場走。起飛前 3 小時到、路上先抓 1 個半小時，大概 15:30 前要出發（估）。")
        let road: String = try XCTUnwrap(departLine(dep("9:30", "首爾站"), leave: .am, pack: true))
        XCTAssertTrue(road.hasPrefix("9:30 的車，從首爾站走。開車前 1 小時到"), road)
        XCTAssertTrue(road.hasSuffix("（估）。"), road)
    }

    func test今日頁_最後一天講_到了該走和開走了() throws {
        let t: Trip = blank(.eve, dep("20:00", "仁川機場"))
        let early: DepartToday = try XCTUnwrap(departToday(t, 5, minute: 9 * 60))
        XCTAssertEqual(early.title, "15:30 前要出發去仁川機場（估）")
        XCTAssertFalse(early.due)
        XCTAssertEqual(departToday(t, 5, minute: 15 * 60 + 30)?.due, true)
        XCTAssertNil(departToday(t, 5, minute: 20 * 60), "開走了")
        XCTAssertNil(departToday(t, 4, minute: 21 * 60), "下午才走，前一晚不用講")
    }

    func test今日頁_一早就走的前一晚先講() throws {
        let morning: Trip = blank(.am, dep("9:00", "仁川機場"))
        XCTAssertNil(departToday(morning, 4, minute: 17 * 60 + 59))
        XCTAssertEqual(departToday(morning, 4, minute: 18 * 60)?.title, "明天 4:30 前要出發去仁川機場（估）")
        let night: Trip = blank(.am, dep("1:30"))
        XCTAssertEqual(departToday(night, 4, minute: 18 * 60)?.title, "今晚 21:00 前要出發去機場（估）")
        XCTAssertEqual(departToday(night, 4, minute: 21 * 60)?.due, true)
    }

    /// 手機日期 today 的 hour 點半，今日頁算第幾天、第幾分鐘，拿去問要不要講出發
    private func seen(_ t: Trip, _ today: String, _ hour: Int) -> DepartToday? {
        PINNED_HOUR = hour
        defer { PINNED_HOUR = nil }
        let phase: Phase = phaseNow(t.start, t.days, today, nil, hour: nowHour())
        guard case .trip(let day) = phase else { return nil }
        let c: ChatClock = chatClock(phase)
        return departToday(t, day, minute: c.hour * 60 + 30)
    }

    /// 最後一天 12/8 過了半夜、凌晨兩點飛：21:30 前要出發，飛走以前都在，也不會跑到 12/9 白天
    func test今日頁_最後一天過了半夜的班次_過了午夜還在() {
        let t: Trip = blank(.eve, dep("2:00", "仁川機場"))
        XCTAssertEqual(departToday(t, 5, minute: 20 * 60)?.title, "21:30 前要出發去仁川機場（估）")
        XCTAssertEqual(departToday(t, 5, minute: 21 * 60 + 30)?.due, true)
        XCTAssertNil(departToday(t, 4, minute: 25 * 60), "前一晚還不用講")
        XCTAssertEqual(seen(t, "2026-12-08", 23)?.due, true)
        XCTAssertEqual(seen(t, "2026-12-09", 0)?.due, true, "過了午夜不能消失")
        XCTAssertEqual(seen(t, "2026-12-09", 1)?.title, "該出發去仁川機場了")
        XCTAssertNil(seen(t, "2026-12-09", 2), "開走了")
        XCTAssertNil(seen(t, "2026-12-09", LAST_NIGHT_UNTIL), "回來了")
    }

    /// 最後一天 12/8 早上飛：前一晚先講，過了午夜還算前一晚也要在，而且不能說成明天
    func test今日頁_早班飛機_過了午夜還在_不寫明天() {
        let t: Trip = blank(.am, dep("9:00", "仁川機場"))
        XCTAssertEqual(seen(t, "2026-12-07", 23)?.title, "明天 4:30 前要出發去仁川機場（估）")
        XCTAssertEqual(seen(t, "2026-12-08", 1)?.title, "4:30 前要出發去仁川機場（估）")
        XCTAssertEqual(seen(t, "2026-12-08", 3)?.due, false)
        XCTAssertEqual(seen(t, "2026-12-08", LAST_NIGHT_UNTIL)?.due, true, "4 點換天，接著講")
        XCTAssertNil(seen(t, "2026-12-08", 9), "開走了")
        // 半夜就要出發的，還算前一晚的時候就要變成該走了
        let early: Trip = blank(.am, dep("6:30", "仁川機場"))
        XCTAssertEqual(seen(early, "2026-12-07", 20)?.title, "半夜 2:00 前要出發去仁川機場（估）")
        XCTAssertEqual(seen(early, "2026-12-08", 1)?.due, false)
        XCTAssertEqual(seen(early, "2026-12-08", 2)?.due, true)
        XCTAssertEqual(seen(early, "2026-12-08", LAST_NIGHT_UNTIL)?.due, true)
    }

    func test今日頁_只有一天的行程_半夜飛() {
        var d: TripDraft = draft(.eve, dep("2:00", "仁川機場"))
        d.days = 1
        let t: Trip = blankTrip(d)
        XCTAssertEqual(seen(t, "2026-12-04", 9)?.title, "21:30 前要出發去仁川機場（估）")
        XCTAssertEqual(seen(t, "2026-12-05", 1)?.due, true)
        XCTAssertNil(seen(t, "2026-12-05", 2), "開走了")
    }

    /* ---------- 提醒 ---------- */

    private func reminders(_ t: Trip, _ today: String, _ zone: TimeZone, now: Date? = nil) -> [Reminder] {
        var d: AppState = AppState()
        d.trip = t
        return remindersOf(d, today, now: now, zone: zone, checkItems: false)
    }

    func test提醒_出發前一小時_當地時間() throws {
        let zone: TimeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Seoul"))
        let t: Trip = blank(.eve, dep("20:00", "仁川機場"))
        let r: Reminder = try XCTUnwrap(reminders(t, "2026-12-01", zone).first)
        XCTAssertEqual(r.id, "0-depart")
        XCTAssertEqual(remindWhen(r, "2026-12-01"), "12/8（二）下午 2:30（當地時間）")
        let when: DateComponents = try XCTUnwrap(reminderTime(r))
        XCTAssertEqual([when.month, when.day, when.hour, when.minute], [12, 8, 14, 30])
        XCTAssertNil(when.timeZone, "照手機在哪裡")
        let late: Date = Date(timeIntervalSince1970: zoneSeconds("2026-12-08", 14 * 60 + 31, zone))
        XCTAssertEqual(reminders(t, "2026-12-08", zone, now: late), [], "過了就不提醒")
        XCTAssertEqual(reminders(blank(.eve), "2026-12-01", zone), [], "沒填")
    }

    func test提醒_半夜的班次落在前一晚() throws {
        let at: (on: String, minutes: Int) = try XCTUnwrap(departRemindAt(blank(.am, dep("1:30", "仁川機場"))))
        XCTAssertEqual(at.on, "2026-12-07")
        XCTAssertEqual(at.minutes, 20 * 60)
    }

    /// 通知照真的日期響；今日頁把凌晨那一則放在前一晚
    func test提醒_凌晨響的_今日頁算前一晚() throws {
        let zone: TimeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Seoul"))
        let r: Reminder = try XCTUnwrap(reminders(blank(.am, dep("6:30", "仁川機場")), "2026-12-01", zone).first)
        XCTAssertEqual(r.on, "2026-12-08")
        XCTAssertEqual(r.minutes, 60)
        XCTAssertEqual(remindDay(r), "2026-12-07")
        let day: Reminder = try XCTUnwrap(reminders(blank(.eve, dep("20:00", "仁川機場")), "2026-12-01", zone).first)
        XCTAssertEqual(remindDay(day), "2026-12-08")
        XCTAssertEqual(remindDay(Reminder(id: "a", on: "2026-12-08", at: nil, title: "", body: "")), "2026-12-08", "早上九點")
        XCTAssertEqual(remindDay(Reminder(id: "b", on: "2026-12-08", at: 0, title: "", body: "", minutes: 60)), "2026-12-08")
    }

    /* ---------- 去機場那一行 ---------- */

    func test不是仁川的_不講仁川的班次() {
        let st: Settings = defaultSettings()
        XCTAssertNotNil(departHint(blank(.eve), st, 5, hour: 10), "沒填照舊")
        XCTAssertNotNil(departHint(blank(.eve, dep("20:00")), st, 5, hour: 10))
        XCTAssertNil(departHint(blank(.eve, dep("20:00", "首爾站")), st, 5, hour: 10))
        XCTAssertNil(departHint(blank(.pm, dep("12:00", "仁川機場")), st, 5, hour: 13), "開走了")
        for line in departHint(blank(.eve, dep("20:00", "金浦機場")), st, 5, hour: 10)?.tops ?? [] {
            XCTAssertFalse(line.contains("仁川"), line)
        }

        XCTAssertNotNil(nightHint(blank(.eve), st, 5, hour: 19), "沒填照舊")
        XCTAssertNotNil(nightHint(blank(.eve, dep("23:00", "仁川機場")), st, 5, hour: 19))
        XCTAssertNil(nightHint(blank(.eve, dep("22:00", "金浦機場")), st, 5, hour: 19))
        XCTAssertNil(nightHint(blank(.eve, dep("18:30", "仁川機場")), st, 5, hour: 19), "開走了")
    }

    /* ---------- 送給 AI 的 ---------- */

    func test習慣那段字講清楚幾點走() {
        let t: Trip = blank(.eve, dep("20:00", "仁川機場"))
        let text: String = tripHabitText(t, defaultSettings(), whole: true)
        for word in ["第 5 天", "20:00 的飛機", "從仁川機場走", "15:30 前就要出發（估的）", "中午以後不要排站"] {
            XCTAssertTrue(text.contains(word), "\(word)：\(text)")
        }
        XCTAssertFalse(text.contains("最後一天晚上才走"), text)
        XCTAssertTrue(departHabit(blank(.eve, dep("23:00", "仁川機場"))).contains("18:30 前收尾"))
        XCTAssertTrue(departHabit(blank(.am, dep("1:30"))).contains("前一晚也要早點收尾"))
    }

    func test自己金鑰的提示詞也有_沒填就沒有() {
        let words: String = "15:30 前就要出發"
        XCTAssertTrue(wholePlanPrompt(blank(.eve, dep("20:00", "仁川機場")), defaultSettings()).contains(words))
        XCTAssertFalse(wholePlanPrompt(blank(.eve), defaultSettings()).contains("前就要出發"))
    }

    func test從哪裡走寫了住處的名字_不送出去() {
        var t: Trip = blank(.eve, dep("20:00", "測試大旅館"))
        t.stayName = "測試大旅館"
        XCTAssertFalse(departHabit(t).contains("測試大旅館"), departHabit(t))
        XCTAssertTrue(departHabit(t).contains("20:00 的飛機"))
    }
}
