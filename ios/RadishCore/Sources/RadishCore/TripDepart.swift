// 最後一天幾點的飛機或車、從哪裡走（2026-12-29 多米定，可以不填）。填了就照它推最後一天幾點前要出發，
// 哪幾段排得了、今日頁、回程頁、提醒、送給 AI 的習慣都看這裡。沒填一切照「最後一天幾點走」那一題。
// 推出來的都是估的：起飛前 3 小時到機場（車和船 1 小時），加上路上先抓的時間。純函式，不碰畫面。
import Foundation

/// 最後一天的飛機或車。時間和地方都是使用者自己填的
struct TripDepart: Codable, Hashable, Sendable {
    var at: String  // 幾點開，「20:00」
    var from: String?  // 從哪裡走，沒寫是 nil
}

/// 從哪裡走最多幾個字
let DEPART_FROM_MAX: Int = 20
/// 首爾可以直接點的兩個機場
let DEPART_INCHEON: String = "仁川機場"
let DEPART_GIMPO: String = "金浦機場"

/// 飛機提早幾分鐘到、車和船提早幾分鐘到
private let DEPART_LEAD_AIR: Int = 180
private let DEPART_LEAD_ROAD: Int = 60
/// 路上先抓幾分鐘：首爾兩個機場照機場線的班表往上抓；其他城市不知道多久，保守抓
private let DEPART_WAY_INCHEON: Int = 90
private let DEPART_WAY_GIMPO: Int = 60
private let DEPART_WAY_AIR: Int = 90
private let DEPART_WAY_ROAD: Int = 45
/// 幾點以後才出發，那一段才算有空
private let DEPART_AM_FREE: Int = 11 * 60
private let DEPART_PM_FREE: Int = 16 * 60
/// 中午前就要出發的，前一晚先講
private let DEPART_EVE_FROM: Int = 18 * 60
private let DEPART_EVE_BEFORE: Int = 12 * 60
/// 出發前幾分鐘提醒
private let DEPART_REMIND_LEAD: Int = 60

enum DepartKind: Equatable, Sendable {
    case incheon, gimpo
    /// 別的機場，或沒寫從哪裡走
    case air
    /// 火車、客運、船
    case road
}

/// 看他寫的地方是哪一種。有寫機場的先算機場（香港機場不是港口）
func departKind(_ d: TripDepart) -> DepartKind {
    let word: String = (d.from ?? "").lowercased()
    if word.isEmpty { return .air }
    func has(_ list: [String]) -> Bool {
        return list.contains { (x: String) -> Bool in word.contains(x) }
    }
    if has(["仁川", "incheon", "icn", "인천"]) { return .incheon }
    if has(["金浦", "gimpo", "gmp", "김포"]) { return .gimpo }
    if has(["機場", "空港", "航廈", "airport", "공항"]) { return .air }
    if word.hasSuffix("站") || word.hasSuffix("駅") || word.hasSuffix("역") { return .road }
    if has(["車站", "高鐵", "火車", "新幹線", "客運", "巴士", "碼頭", "渡輪", "station"]) { return .road }
    return .air
}

/// 存之前整理：時間寫得不對就整個不存；地方去頭尾空白、太長截斷，空的是 nil
func departClean(_ at: String?, _ from: String?) -> TripDepart? {
    guard let at, let minutes = bookMinutes(at) else { return nil }
    let text: String = String(oneLine(from ?? "").prefix(DEPART_FROM_MAX))
        .trimmingCharacters(in: .whitespacesAndNewlines)
    return TripDepart(at: bookClock(minutes), from: text.isEmpty ? nil : text)
}

/// 寫的是半夜（4 點前）的班次：可能是最後一天的凌晨，也可能是最後一天過了半夜，表單上要另外問
func departSmall(_ at: String) -> Bool {
    guard let minutes = bookMinutes(at) else { return false }
    return minutes < LAST_NIGHT_UNTIL * 60
}

/// 從最後一天 0 點起第幾分鐘開。半夜的班次，選了晚上走才算最後一天過了半夜；其他都當最後一天的凌晨，寧可早不要晚一天
func departMinute(_ d: TripDepart, leave: Part) -> Int? {
    guard let minutes = bookMinutes(d.at) else { return nil }
    return leave == .eve && departSmall(d.at) ? minutes + 1440 : minutes
}

/// 剛打開滾輪先停在幾點，照他原本選的那一段
func departStart(_ leave: Part?) -> String {
    switch leave {
    case .am?: return "10:00"
    case .pm?: return "15:00"
    case .eve?, nil: return "20:00"
    }
}

/// 改了幾點之後，「最後一天幾點走」那一題跟著是哪一段。
/// 剛轉到半夜的先當最後一天的凌晨（上午）；本來就在半夜、已經選過哪一天的照他選的
func departLeave(_ at: String, was: TripDepart?, leave: Part?) -> Part {
    guard let minutes = bookMinutes(at) else { return leave ?? .pm }
    if departSmall(at) {
        guard let was, departSmall(was.at) else { return .am }
        return leave == .eve ? .eve : .am
    }
    if minutes < 12 * 60 { return .am }
    return minutes < 18 * 60 ? .pm : .eve
}

private func departLead(_ d: TripDepart) -> Int {
    return departKind(d) == .road ? DEPART_LEAD_ROAD : DEPART_LEAD_AIR
}

/// 路上先抓幾分鐘。pack 是這趟在首爾：只有首爾知道仁川、金浦大概多久
private func departWay(_ d: TripDepart, pack: Bool) -> Int {
    switch departKind(d) {
    case .incheon: return pack ? DEPART_WAY_INCHEON : DEPART_WAY_AIR
    case .gimpo: return pack ? DEPART_WAY_GIMPO : DEPART_WAY_AIR
    case .air: return DEPART_WAY_AIR
    case .road: return DEPART_WAY_ROAD
    }
}

/// 最晚幾點要出發（估）：從最後一天 0 點起第幾分鐘，往前取整十分。比 0 小是前一晚，超過 1440 是最後一天過了半夜
func departBy(_ d: TripDepart, leave: Part, pack: Bool) -> Int? {
    guard let at = departMinute(d, leave: leave) else { return nil }
    let raw: Int = at - departLead(d) - departWay(d, pack: pack)
    return Int((Double(raw) / 10).rounded(.down)) * 10
}

/// 排站用的「最後一天幾點走」：沒填飛機就是他選的那個；有填就看幾點前要出發，上午、下午各夠不夠用
func leaveBy(_ leave: Part, _ d: TripDepart?, pack: Bool) -> Part {
    guard let d, let by = departBy(d, leave: leave, pack: pack) else { return leave }
    if by >= DEPART_PM_FREE { return .eve }
    return by >= DEPART_AM_FREE ? .pm : .am
}

extension Trip {
    /// 最後一天哪幾段排得了看這個，不要直接看 leave
    var leaveNow: Part { return leaveBy(leave, depart, pack: hasPack) }
}

extension TripDraft {
    var leaveNow: Part { return leaveBy(leave, depart, pack: cityHasPack(city)) }
}

/* ---------- 給人看的字 ---------- */

/// 去哪裡搭：他寫的，沒寫就是機場
func departPlace(_ d: TripDepart) -> String {
    return d.from ?? "機場"
}

/// 「20:00 的飛機」「9:30 的車」
func departWhat(_ d: TripDepart) -> String {
    let word: String = d.from ?? ""
    if departKind(d) != .road { return "\(d.at) 的飛機" }
    return word.contains("碼頭") || word.contains("渡輪") ? "\(d.at) 的船" : "\(d.at) 的車"
}

private func departSpan(_ minutes: Int) -> String {
    if minutes == 90 { return "1 個半小時" }
    return minutes % 60 == 0 ? "\(minutes / 60) 小時" : "\(minutes) 分鐘"
}

/// 「15:30」；比 0 小是「前一晚 21:30」，4 點前和過了半夜都接「半夜」
func departClock(_ by: Int) -> String {
    if by < 0 { return "前一晚 " + bookClock(by + 1440) }
    if by >= 1440 { return "半夜 " + bookClock(by - 1440) }
    return by < LAST_NIGHT_UNTIL * 60 ? "半夜 " + bookClock(by) : bookClock(by)
}

/// 「20:00 的飛機，從仁川機場走。起飛前 3 小時到、路上先抓 1 個半小時，大概 15:30 前要出發（估）。」沒填是 nil
func departLine(_ d: TripDepart?, leave: Part, pack: Bool) -> String? {
    guard let d, let by = departBy(d, leave: leave, pack: pack) else { return nil }
    let road: Bool = departKind(d) == .road
    var out: String = departWhat(d) + (d.from.map { (x: String) -> String in "，從\(x)走" } ?? "") + "。"
    out += "\(road ? "開車前" : "起飛前") \(departSpan(departLead(d)))到、路上先抓 \(departSpan(departWay(d, pack: pack)))，"
    return out + "大概 \(departClock(by)) 前要出發（估）。"
}

func departLine(_ t: Trip) -> String? {
    return departLine(t.depart, leave: t.leave, pack: t.hasPack)
}

/// 表單上那一題下面的字：什麼時候要出發，最後一天哪幾段排得了
func departNote(_ d: TripDepart, leave: Part, pack: Bool) -> String? {
    guard let line = departLine(d, leave: leave, pack: pack) else { return nil }
    switch leaveBy(leave, d, pack: pack) {
    case .am:
        let early: Bool = (departBy(d, leave: leave, pack: pack) ?? 0) < 0
        return line + (early ? "最後一天不排站，前一晚也別排太晚。" : "最後一天不排站。")
    case .pm: return line + "最後一天只排上午。"
    case .eve: return line + "最後一天上午、下午都會排。"
    }
}

/// 改了日期或天數、飛機時間沒跟著改：叫他對一下。沒填、沒改日期、飛機已經改了是 nil
func departCheckLine(_ t: Trip, start: String?, days: Int?, depart: TripDepart?) -> String? {
    guard let d = depart, d == t.depart, let start, let days, days > 0 else { return nil }
    if start == t.start && days == t.days { return nil }
    return "最後一天換成 \(fmtDay(addDays(start, days - 1)))了，寫的還是 \(departWhat(d))，記得對一下時間。"
}

/// 今日頁去搭飛機那一張
struct DepartToday: Hashable, Sendable {
    var title: String
    var text: String
    /// 已經到了該出發的時間
    var due: Bool
}

/// 旅途中第 day 天、那天第 minute 分（過了半夜會超過 1440），要不要講什麼時候出發。
/// 最後一天整天都講；中午前就要出發的，前一晚六點起先講，過了半夜接著講。沒填、已經開走了是 nil
func departToday(_ t: Trip, _ day: Int, minute: Int) -> DepartToday? {
    guard let d = t.depart, let by = departBy(d, leave: t.leave, pack: t.hasPack),
        let fly = departMinute(d, leave: t.leave), let text = departLine(t)
    else { return nil }
    let now: Int = (day - t.days) * 1440 + minute
    let eve: Bool = day == t.days - 1 && minute >= DEPART_EVE_FROM && by < DEPART_EVE_BEFORE
    if (day != t.days && !eve) || now >= fly { return nil }
    let place: String = departPlace(d)
    if now >= by { return DepartToday(title: "該出發去\(place)了", text: text, due: true) }
    let clock: String
    if day == t.days {
        clock = departClock(by)
    } else if by < 0 {
        clock = "今晚 " + bookClock(by + 1440)
    } else {
        // 過了半夜，手機上已經是那一天，寫「明天」會看成再晚一天
        clock = by < LAST_NIGHT_UNTIL * 60 || minute >= 1440 ? departClock(by) : "明天 " + bookClock(by)
    }
    return DepartToday(title: "\(clock) 前要出發去\(place)（估）", text: text, due: false)
}

/// 晚上了，這趟是不是還在等著走：沒填飛機看他選的是不是晚上走，有填看開了沒
func departAhead(_ t: Trip, minute: Int) -> Bool {
    guard let d = t.depart, let fly = departMinute(d, leave: t.leave) else { return t.leave == .eve }
    return fly > minute
}

/// 提醒的那一刻：出發前一小時，當地時間。沒填、還沒選日期是 nil
func departRemindAt(_ t: Trip) -> (on: String, minutes: Int)? {
    guard let d = t.depart, !t.start.isEmpty, let by = departBy(d, leave: t.leave, pack: t.hasPack) else { return nil }
    let last: String = addDays(t.start, t.days - 1)
    let at: Int = by - DEPART_REMIND_LEAD
    if at < 0 { return (on: addDays(last, -1), minutes: at + 1440) }
    if at >= 1440 { return (on: addDays(last, 1), minutes: at - 1440) }
    return (on: last, minutes: at)
}

/// 講給 AI 聽的那一段。後端沒有這一欄，靠習慣那段字講清楚。沒填是空字串
func departHabit(_ t: Trip) -> String {
    guard let d = t.depart, let by = departBy(d, leave: t.leave, pack: t.hasPack) else { return "" }
    let from: String = d.from.map { (x: String) -> String in "，從\(textHidingStay(oneLine(x), t))走" } ?? ""
    let head: String = "最後一天（第 \(t.days) 天）\(departWhatPlain(d))\(from)，大概 \(departClock(by)) 前就要出發（估的）"
    switch t.leaveNow {
    case .am: return head + (by < 0 ? "，那天不要排站，前一晚也要早點收尾" : "，那天不要排站")
    case .pm: return head + "，那天中午以後不要排站，上午排市區或順路的"
    case .eve: return head + "，那天的站要在 \(departClock(by)) 前收尾，之後不要排站"
    }
}

/// 不帶他寫的地方，只講幾點、搭什麼
private func departWhatPlain(_ d: TripDepart) -> String {
    return "\(d.at) 的\(departKind(d) == .road ? "車或船" : "飛機")"
}

/// 首爾的末班資料講的是仁川機場：沒填飛機、寫仁川，或沒寫從哪裡走的才用
func departIncheon(_ d: TripDepart?) -> Bool {
    guard let d else { return true }
    let kind: DepartKind = departKind(d)
    return kind == .incheon || (kind == .air && d.from == nil)
}
