// 一站頁照這站排的那天講開放：那天開到幾點、最後入場。從核對資料（SeoulFacts.swift）有結構的欄位算，
// 只用 times、timesOn、season；只有一句整年規則（hours）的算不出來，是 nil，畫面退回整年寫法。
// 還有「怎麼訂」那張卡要的：現在開賣了沒、網路票賣到哪天那一句。時間都照資料寫的韓國時間。
// SwiftUI 版才有，mobile/ 沒有對應的檔。
import Foundation

/// 這站排的那天的開放，算好的
struct DayOpen: Hashable, Sendable {
    /// 「11/27（五）開放」
    var head: String
    /// 「9:00 開到 17:30」「12:00 到 15:00、18:00 到 22:00 有開」
    var hours: String
    /// 那天的最後入場、末場、最後點餐，一句一行。資料沒有就是空的
    var last: [String]
}

/// 那天落在哪一段季節。沒寫季節、那個月沒寫是 nil
func factSeason(_ f: PlaceFact, _ iso: String) -> SeasonTimes? {
    let month: Int = Int(iso.dropFirst(5).prefix(2)) ?? 0
    return (f.season ?? []).first { (s: SeasonTimes) -> Bool in s.months.contains(month) }
}

/// 那天的開放時段：國定假日、星期幾寫的優先，再來是那個月的，最後是平常的。都沒有是 nil
func dayTimes(_ f: PlaceFact, _ iso: String, _ c: SeoulChecked = SeoulChecked.shared) -> [String]? {
    if c.holidays.contains(iso), let hit = f.timesOn?["h"], !hit.isEmpty { return hit }
    if let hit = f.timesOn?[String(dowOf(iso))], !hit.isEmpty { return hit }
    if let s = factSeason(f, iso), !s.times.isEmpty { return s.times }
    guard let all = f.times, !all.isEmpty else { return nil }
    return all
}

/// "15:00" → 分鐘。過半夜的 25:00 也收
private func openClockMinutes(_ text: String) -> Int? {
    let bits: [String] = text.components(separatedBy: ":")
    guard bits.count == 2, let h = Int(bits[0]), let m = Int(bits[1]) else { return nil }
    guard h >= 0 && h <= 48 && m >= 0 && m < 60 else { return nil }
    return h * 60 + m
}

/// 分鐘 → "9:00"。過了 24:00 寫「隔天 1:00」，剛好 24:00 照寫
private func openClockText(_ minutes: Int) -> String {
    let day: Int = 24 * 60
    let m: Int = minutes % 60
    let tail: String = m < 10 ? "0\(m)" : "\(m)"
    if minutes > day { return "隔天 \((minutes - day) / 60):\(tail)" }
    return "\(minutes / 60):\(tail)"
}

/// 一段 "09:00-17:30" → (開, 關) 的分鐘。寫得不對是 nil
private func openSpan(_ span: String) -> (from: Int, to: Int)? {
    let ends: [String] = span.components(separatedBy: "-")
    guard ends.count == 2, let a = openClockMinutes(ends[0]), let b = openClockMinutes(ends[1]), b > a else {
        return nil
    }
    return (from: a, to: b)
}

/// 「9:00 開到 17:30」；好幾段：「12:00 到 15:00、18:00 到 22:00 有開」。有一段寫得不對就是 nil
func openHoursText(_ spans: [String]) -> String? {
    var out: [(from: Int, to: Int)] = []
    for span in spans {
        guard let x = openSpan(span) else { return nil }
        out.append(x)
    }
    if out.count == 1, let one = out.first {
        let to: String = openClockText(one.to)
        // 數字前面空一格，「隔天」是中文就不空：「12:00 開到隔天 5:00」
        return "\(openClockText(one.from)) 開到\(to.hasPrefix("隔天") ? "" : " ")\(to)"
    }
    if out.isEmpty { return nil }
    let list: [String] = out.map { (x: (from: Int, to: Int)) -> String in
        "\(openClockText(x.from)) 到 \(openClockText(x.to))"
    }
    return list.joined(separator: "、") + " 有開"
}

/// 這站 iso 那天的開放。那天不開、歇業、算不出開到幾點的是 nil（畫面照整年的寫）
func dayOpen(_ f: PlaceFact, _ iso: String, _ c: SeoulChecked = SeoulChecked.shared) -> DayOpen? {
    if f.gone != nil || closedWhy(f, iso, c) != nil { return nil }
    guard let spans = dayTimes(f, iso, c), let hours = openHoursText(spans) else { return nil }
    var last: [String] = []
    if let s = factSeason(f, iso), let lines = s.last {
        last = lines.filter { (x: String) -> Bool in !x.isEmpty }
    } else if let raw = f.last, !raw.isEmpty {
        // 沒有照月份分的就照資料原本那句寫，不自己算
        last = [raw]
    }
    return DayOpen(head: "\(fmtDay(iso))開放", hours: hours, last: last)
}

func dayOpen(_ id: String, _ iso: String) -> DayOpen? {
    guard let f = factOf(id) else { return nil }
    return dayOpen(f, iso)
}

/* ---------- 怎麼訂那張卡 ---------- */

/// 去 visit 那天的票現在開賣了沒。網路已經停賣、去的那天到了或過了、不知道哪天開賣的都是 false。
/// 沒寫幾點開賣的，過了那天才算
func bookOnSale(_ b: BookInfo, _ visit: String, _ today: String, _ now: Date?) -> Bool {
    if let until = bookOnlineUntil(b, visit), until < today { return false }
    if today >= visit { return false }
    guard let open = bookOpen(b, visit) else { return false }
    if let at = open.at, let minutes = bookMinutes(at) {
        return koreaSeconds(open.on, minutes) <= bookNow(today, now)
    }
    return open.on < today
}

/// 網路票那一句：「網路票賣到今天」「網路票賣到 11/26（四）」「網路票已經停賣」，
/// 有現場票再接「；明天當地 9:00 也有現場票」。資料沒分網路和現場的是 nil。
/// at 是今天的第幾分鐘：去的那天過了起賣時間，改寫「現場票 9:00 起賣，還有沒有要到現場問」。沒給就不看幾點。
/// last 是那天的最後入場那幾句（DayOpen.last）：寫的末場已經過了，就不叫人去問現場票
func bookOnlineSay(
    _ b: BookInfo, _ visit: String, _ today: String, at: Int? = nil, last: [String] = []
) -> String? {
    guard let until = bookOnlineUntil(b, visit) else { return nil }
    let line: String
    if until == today {
        line = "網路票賣到今天"
    } else if until > today {
        line = "網路票賣到 \(fmtDayFar(until, today: today))"
    } else {
        line = "網路票已經不賣"
    }
    guard today <= visit, let text = b.onsiteAt, let minutes = bookMinutes(text) else { return line }
    if visit == today, let clock = at, clock >= minutes {
        if last.contains(where: { (x: String) -> Bool in lastShowPassed(x, clock) }) { return line }
        return "\(line)；售票口 \(bookClock(minutes)) 開始賣票，還有沒有票要到售票口問"
    }
    let when: String
    if visit == today {
        when = "今天"
    } else if visit == addDays(today, 1) {
        when = "明天"
    } else {
        when = "去的那天"
    }
    return "\(line)；\(when)當地 \(bookClock(minutes)) 售票口也賣票"
}
