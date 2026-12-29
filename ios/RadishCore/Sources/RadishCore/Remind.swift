// 「要先訂的還沒訂」的提醒：哪一天提醒、提醒什麼。這裡只算，真的排通知在 app 那邊。
// 原本照 mobile/src/domain/remind.ts，一趟一則。現在知道什麼時候開賣的一站一則，其他的併成一則。
import Foundation

private let AHEAD: Int = 7  // 出發前幾天提醒
private let AHEAD_FAR: Int = 30  // 標了要先訂、不知道哪天開放的，多提早提醒一次（人多的餐廳 7 天前才訂多半太晚）
private let LEAD_MINUTES: Int = 15  // 開賣前幾分鐘提醒
private let REMIND_HOUR: Int = 9  // 沒有幾點的，早上九點提醒
private let REMIND_MAX: Int = 40  // 最多排幾則。系統的上限是 64
let CARD_AHEAD: Int = 2  // 電子入境卡：抵達前幾天提醒。前 2 天早上九點，不管幾點到都在 72 小時內。SeoulFacts.swift 的 cardFillDay 用
let CARD_ID: String = "c1"  // 檢查表裡電子入境卡那一條

/// 要先訂、還沒在「行李箱」標訂好、也還沒去的站。
/// today（YYYY-MM-DD，跟 store.today 一樣）有給就不算排在今天之前那幾天的站（旅途中已經過了的日子）；沒給照舊全算
func unbookedOf(_ trip: Trip, _ checks: [String: Bool], today: String? = nil) -> [Stop] {
    var out: [Stop] = []
    for x in allItems(trip) {
        let it: Stop = x.it
        if let today, addDays(trip.start, x.s.day - 1) < today { continue }
        if needsBook(it) && it.status == .kept && checks["b_" + it.id] != true {
            out.append(it)
        }
    }
    return out
}

/// 還沒訂的站全都還沒開賣時，今日最上面那句：「還有 2 站要先訂，現在都還不能訂。最早 12/25（五）9:00（台灣時間）「昌德宮與後苑」開賣。」
/// 有一站已經開賣、不知道哪天開賣、今天開賣但不知道幾點，或沒有要訂的，都是 nil（照舊只寫還有幾站）
func notOnSaleLine(
    _ trip: Trip, _ checks: [String: Bool], _ today: String, now: Date? = nil,
    fact: (String) -> PlaceFact? = factOf
) -> String? {
    let left: [BookRow] = bookPlan(trip, checks, today, now: now, fact: fact).filter { (r: BookRow) -> Bool in
        return !r.checked && r.stop.status == StopStatus.kept && r.visit >= today
    }
    var best: (row: BookRow, on: String, at: Double)? = nil
    for r in left {
        guard r.stage == BookStage.notYet, let on = r.openOn else { return nil }
        if r.openSeconds == nil && on <= today { return nil }
        let at: Double = r.openSeconds ?? taiwanSeconds(on, 0)
        if let b = best, b.at <= at { continue }
        best = (row: r, on: on, at: at)
    }
    guard let first = best else { return nil }
    let many: Bool = left.count > 1
    let head: String = "還有 \(left.count) 站要先訂，現在\(many ? "都" : "")還不能訂。\(many ? "最早 " : "")"
    let date: String = first.on == today ? "今天" : fmtDayFar(first.on, today: today)
    let what: String = "「\(first.row.stop.n)」\(bookWords(first.row.stop.c).open)"
    guard let clock = first.row.openAt else { return "\(head)\(date)\(what)，幾點還不知道。" }
    let gap: String = first.on == today ? " " : ""
    return "\(head)\(date)\(gap)\(clock)（台灣時間）\(what)。"
}

/// 哪一天提醒：出發前七天；已經不到七天就明天；明天就出發或已經出發就不提醒
func remindOn(_ start: String, _ today: String) -> String? {
    let early: String = addDays(start, -AHEAD)
    let on: String = early > today ? early : addDays(today, 1)
    return on < start ? on : nil
}

struct Reminder: Hashable, Sendable {
    /// 同名同一天的也分得開：第幾趟、哪一種、哪一站
    var id: String
    /// 哪一天。有 at 的是台灣的日期
    var on: String
    /// 絕對的那一刻，1970 起算第幾秒。nil 是那天手機當地的早上九點
    var at: Double?
    var title: String
    var body: String
    /// 手機當地幾點，從 0 點起第幾分鐘。沒寫是早上九點。有 at 的不看這個
    var minutes: Int? = nil
}

/// 這一天早上九點，給系統排通知用。寫明是西元：不寫的話，系統會拿手機設的行事曆（佛曆、民國曆）去解讀年份。
/// 日期拆不出來就是 nil
func reminderTime(_ on: String) -> DateComponents? {
    let parts: [Int] = on.components(separatedBy: "-").compactMap { (x: String) -> Int? in Int(x) }
    guard parts.count == 3 else { return nil }
    var when: DateComponents = DateComponents()
    when.calendar = Calendar(identifier: .gregorian)
    when.year = parts[0]
    when.month = parts[1]
    when.day = parts[2]
    when.hour = REMIND_HOUR
    return when
}

/// 一則提醒的時間，給系統排通知用。開賣的那種寫明韓國時區，手機在哪裡都是同一刻
func reminderTime(_ r: Reminder) -> DateComponents? {
    guard let at = r.at else {
        var when: DateComponents? = reminderTime(r.on)
        if let minutes = r.minutes {
            when?.hour = minutes / 60
            when?.minute = minutes % 60
        }
        return when
    }
    let korea: (on: String, minutes: Int) = koreaLocal(at)
    guard let day: DateComponents = reminderTime(korea.on) else { return nil }
    guard let zone = TimeZone(identifier: "Asia/Seoul") else { return nil }
    var cal: Calendar = Calendar(identifier: .gregorian)
    cal.timeZone = zone
    var when: DateComponents = day
    when.calendar = cal
    when.timeZone = zone
    when.hour = korea.minutes / 60
    when.minute = korea.minutes % 60
    return when
}

/// 排先後、算過了沒用的那一刻。沒有 at 的是手機當地的時間
func remindSeconds(_ r: Reminder, _ zone: TimeZone = TimeZone.current) -> Double {
    return r.at ?? zoneSeconds(r.on, r.minutes ?? REMIND_HOUR * 60, zone)
}

/// 今日頁把這一則排在哪一天：當地凌晨 4 點前的算前一晚，跟那時候的今日頁同一天。通知照樣在原本那一刻響
func remindDay(_ r: Reminder) -> String {
    guard r.at == nil, let minutes = r.minutes else { return r.on }
    return nightDay(r.on, hour: minutes / 60)
}

/// 給人看的時間：「12/2（三）早上 8:45（台灣時間）」「12/2（三）早上 9 點」。離今天太遠的帶年份（fmtDayFar）
func remindWhen(_ r: Reminder, _ today: String = todayISO()) -> String {
    guard let at = r.at else {
        let date: String = fmtDayFar(r.on, today: today)
        guard let minutes = r.minutes else { return "\(date)早上 9 點" }
        return "\(date)\(remindClock(minutes))（當地時間）"
    }
    let tw: (on: String, minutes: Int) = taiwanLocal(at)
    return "\(fmtDayFar(tw.on, today: today))\(remindClock(tw.minutes))（台灣時間）"
}

/// 「早上 8:45」「下午 2:30」
private func remindClock(_ minutes: Int) -> String {
    let half: Int = minutes >= 13 * 60 ? minutes - 12 * 60 : minutes
    return "\(remindPart(minutes)) \(bookClock(half))"
}

private func remindPart(_ minutes: Int) -> String {
    let h: Int = minutes / 60
    if h < 5 { return "凌晨" }
    if h < 12 { return "早上" }
    if h < 13 { return "中午" }
    return h < 18 ? "下午" : "晚上"
}

/// 現在這趟和其他排好的，要排的提醒，照時間先後，最多 40 則。
/// now 是現在時刻，沒給就當成今天剛開始。fact 是查核對資料的那一個，zone 是手機的時區。
/// checkItems 是要不要算檢查表的兩種（電子入境卡可以填了、過了公告期限要再查的），平常都算；
/// 只測要先訂那幾種的測試傳 false。c 是核對資料，測試可以換掉
func remindersOf(
    _ s: AppState, _ today: String, now: Date? = nil, fact: (String) -> PlaceFact? = factOf,
    zone: TimeZone = TimeZone.current, checkItems: Bool = true, _ c: SeoulChecked = SeoulChecked.shared
) -> [Reminder] {
    var all: [(trip: Trip, checks: [String: Bool])] = []
    if let trip = s.trip {
        all.append((trip: trip, checks: s.checks))
    }
    for x in s.shelf {
        all.append((trip: x.trip, checks: x.checks))
    }
    var list: [Reminder] = []
    var n: Int = 0
    for pair in all {
        list += tripReminders(pair.trip, pair.checks, "\(n)", today, now, fact, zone)
        if checkItems {
            list += checkReminders(pair.trip, pair.checks, "\(n)", today, now, zone, c)
        }
        if let go = departReminder(pair.trip, "\(n)"), remindSeconds(go, zone) > bookNow(today, now) {
            list.append(go)
        }
        n += 1
    }
    return firstReminders(list, zone)
}

/// 照時間先後留前面的。同一刻的照原本的順序
private func firstReminders(_ list: [Reminder], _ zone: TimeZone) -> [Reminder] {
    let order: [Int] = Array(list.indices).sorted { (a: Int, b: Int) -> Bool in
        let x: Double = remindSeconds(list[a], zone)
        let y: Double = remindSeconds(list[b], zone)
        return x == y ? a < b : x < y
    }
    let kept: [Reminder] = order.map { (i: Int) -> Reminder in list[i] }
    return Array(kept.prefix(REMIND_MAX))
}

/// 最後一天去搭飛機或車：估的出發時間前一小時一則，手機當地的時間。沒填幾點的沒有
private func departReminder(_ trip: Trip, _ key: String) -> Reminder? {
    guard let d = trip.depart, let at = departRemindAt(trip), let line = departLine(trip) else { return nil }
    return Reminder(
        id: "\(key)-depart",
        on: at.on,
        at: nil,
        title: "\(tripTitle(trip))・再一小時左右要出發去\(departPlace(d))",
        body: line,
        minutes: at.minutes
    )
}

/// 一趟的提醒。知道什麼時候開賣的一站一則，其他還沒訂的併成一則；最晚要決定的那天再一則
private func tripReminders(
    _ trip: Trip, _ checks: [String: Bool], _ key: String, _ today: String, _ now: Date?,
    _ fact: (String) -> PlaceFact?, _ zone: TimeZone
) -> [Reminder] {
    // 整趟走完的不排。旅途中只剩開賣和最後決定日這兩種（合併那則 remindOn 出發後就沒有）
    if today >= addDays(trip.start, trip.days) { return [] }
    let clock: Double = bookNow(today, now)
    var out: [Reminder] = []
    var left: [String] = []
    var early: [String] = []
    let rows: [BookRow] = bookPlan(trip, checks, today, now: now, fact: fact)
    for r in rows {
        if r.checked || r.stop.status != StopStatus.kept { continue }
        var openDay: String? = nil
        if let open = openReminder(r, key, today), remindSeconds(open, zone) > clock {
            out.append(open)
            openDay = open.on
        } else {
            left.append(r.stop.n)
            if r.stage == BookStage.unknown { early.append(r.stop.n) }
        }
        // 同一天已經有開賣那則，就只留那則
        if let decide = decideReminder(r, key, today), remindSeconds(decide, zone) > clock, decide.on != openDay {
            out.append(decide)
        }
    }
    // 標題不寫幾站：自己有開賣提醒的站不算在這則裡，寫了會跟今日最上面的「還有 2 站要先訂」對不起來
    // 不知道哪天開始訂的，30 天前先講一次。剩不到 30 天就只有後面 7 天前那則
    let far: String = addDays(trip.start, -AHEAD_FAR)
    if !early.isEmpty && far > today {
        out.append(
            Reminder(
                id: "\(key)-far",
                on: far,
                at: nil,
                title: "\(tripTitle(trip))・還有 \(AHEAD_FAR) 天，有要先訂的站",
                body: "還沒標訂好：\(early.joined(separator: "、"))。哪天開始可以訂沒有資料，現在先問。"
            ))
    }
    if !left.isEmpty, let on = remindOn(trip.start, today) {
        out.append(
            Reminder(
                id: "\(key)-all",
                on: on,
                at: nil,
                title: "\(tripTitle(trip))・\(fmtDayFar(trip.start, today: today))到，有要先訂的站",
                body: "還沒標訂好：\(left.joined(separator: "、"))。"
            ))
    }
    return out
}

/// 檢查表的提醒，還沒出發才有：
/// 電子入境卡還沒打勾，抵達前 2 天早上九點一則（那時候一定在可以填的 72 小時內）。
/// 官網停用、要填紙本的不發；停用剛結束那幾天到的，等結束隔天才發，抵達當天早上九點也可以（cardFillDay）；
/// 過了公告期限、還沒打勾的（K-ETA 要再查），出發前七天一則，不到七天就明天。
/// 內文用資料的原句，有官方頁就接在後面
private func checkReminders(
    _ trip: Trip, _ checks: [String: Bool], _ key: String, _ today: String, _ now: Date?,
    _ zone: TimeZone, _ c: SeoulChecked
) -> [Reminder] {
    // 入境卡、K-ETA 是韓國的
    if today > trip.start || !trip.hasPack { return [] }
    let clock: Double = bookNow(today, now)
    let head: String = "\(tripTitle(trip))・\(fmtDayFar(trip.start, today: today))到"
    var out: [Reminder] = []
    let card: String = datedText(CARD_ID, "", trip.start, c)
    let mode: CardMode = cardMode(trip.start, c)
    if checks[CARD_ID] != true && !card.isEmpty && mode != .paper {
        let what: String = mode == .retry ? "電子入境卡再試一次線上填" : "電子入境卡可以填了"
        let r: Reminder = Reminder(
            id: "\(key)-check-\(CARD_ID)", on: cardFillDay(trip.start, c), at: nil,
            title: "\(head)，\(what)", body: card + "。" + siteTail(datedURL(CARD_ID, trip.start, c)))
        if remindSeconds(r, zone) > clock { out.append(r) }
    }
    // 出發當天 remindOn 是 nil，過期要再查的到這裡就停
    guard let on = remindOn(trip.start, today) else { return out }
    for late in lateChecks(trip.start, checks, c) {
        out.append(
            Reminder(
                id: "\(key)-late-\(late.id)", on: on, at: nil,
                title: "\(head)，有一件事要再查", body: late.text + "。" + siteTail(late.url)))
    }
    return out
}

/// 接在提醒內文後面的官方頁：「官網 k-eta.go.kr。」。沒有網址就是空的
private func siteTail(_ url: String?) -> String {
    guard let host = bookHost(url) else { return "" }
    return "官網 \(host)。"
}

/// 開賣前 15 分鐘；只知道哪天開賣的，那天早上九點。不知道或已經開賣就是 nil。吃的講開放訂位
private func openReminder(_ r: BookRow, _ key: String, _ today: String) -> Reminder? {
    guard r.stage == BookStage.notYet, let on = r.openOn else { return nil }
    let open: String = bookWords(r.stop.c).open
    let id: String = "\(key)-open-\(r.id)"
    let body: String = "\(bookWhen(r, today))要去。" + bookHowText(r)
    if let seconds = r.openSeconds, let at = r.openAt {
        let early: Double = seconds - Double(LEAD_MINUTES * 60)
        return Reminder(
            id: id,
            on: taiwanLocal(early).on,
            at: early,
            title: "\(r.stop.n) \(at)（台灣時間）\(open)",
            body: body
        )
    }
    return Reminder(
        id: id,
        on: on,
        at: nil,
        title: "\(r.stop.n)今天\(open)",
        body: "幾點\(open)還不知道。" + body
    )
}

/// 最晚要決定的那天早上九點。期限照資料寫，不保證
private func decideReminder(_ r: BookRow, _ key: String, _ today: String) -> Reminder? {
    guard let on = r.decideOn else { return nil }
    let from: String = r.status == FactStatus.official ? "官方頁寫" : "查到的資料寫"
    let when: String = "\(bookWhen(r, today))要去，還沒標訂好。"
    return Reminder(
        id: "\(key)-decide-\(r.id)",
        on: on,
        at: nil,
        title: "\(r.stop.n)今天要決定",
        body: "\(from)今天是免費取消的最後一天，以訂的那邊為準。" + when
    )
}
