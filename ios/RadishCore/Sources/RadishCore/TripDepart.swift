// 最後一天幾點的飛機或車、從哪裡走（2026-12-29 多米定，可以不填）。填了就照它推最後一天幾點前要出發，
// 哪幾段排得了、今日頁、回程頁、提醒、送給 AI 的習慣都看這裡。沒填一切照「最後一天幾點走」那一題。
// 推出來的都是估的：起飛前 3 小時到機場（車和船 1 小時），加上路上的時間。純函式，不碰畫面。
// 路上的時間（2026-12-30，客群模擬第三輪）：首爾兩個機場照表；其他的，畫面查到「從哪裡走」在哪之後，
// 從住的地方照估站跟站的同一套算法估，存在 Trip.departWay；沒查到、不知道住哪才用固定值，字要寫明是照一般情況抓的。
// 只有一天的行程：到的那天就是走的那天，哪幾段排得了的線放寬（leaveBy 的 oneDay）。
import Foundation

/// 最後一天的飛機或車。時間和地方都是使用者自己填的
struct TripDepart: Codable, Hashable, Sendable {
    var at: String  // 幾點開，「20:00」
    var from: String?  // 從哪裡走，沒寫是 nil
}

/// 去機場或車站路上多久：查過一次就存著，不用每次開畫面重查。
/// key 對不上現在的「從哪裡走」和住處就是舊的，不能用（Trip.departWayNow）
struct DepartWay: Codable, Hashable, Sendable {
    var key: String  // 照哪個「從哪裡走」、哪個住處查的（departWayKey）
    var lat: Double?  // 「從哪裡走」查到的位置。查了沒有這個地方是 nil
    var lng: Double?
    var min: Int?  // 從住的地方過去大概幾分鐘（估）。不知道住哪、沒查到位置是 nil，照固定值
}

/// 從哪裡走最多幾個字
let DEPART_FROM_MAX: Int = 20
/// 首爾可以直接點的兩個機場
let DEPART_INCHEON: String = "仁川機場"
let DEPART_GIMPO: String = "金浦機場"

/// 飛機提早幾分鐘到、車和船提早幾分鐘到
private let DEPART_LEAD_AIR: Int = 180
private let DEPART_LEAD_ROAD: Int = 60
/// 路上先抓幾分鐘：首爾兩個機場照機場線的班表往上抓；其他的沒估出來才用，保守抓
private let DEPART_WAY_INCHEON: Int = 90
private let DEPART_WAY_GIMPO: Int = 60
private let DEPART_WAY_AIR: Int = 90
private let DEPART_WAY_ROAD: Int = 45
/// 估出來的路上時間最少算幾分鐘
private let DEPART_WAY_LEAST: Int = 10
/// 幾點以後才出發，那一段才算有空
private let DEPART_AM_FREE: Int = 11 * 60
private let DEPART_PM_FREE: Int = 16 * 60
/// 只有一天的行程：到的那天就要走，線放寬，不然整天都排不了
private let DEPART_ONE_AM_FREE: Int = 9 * 60
private let DEPART_ONE_PM_FREE: Int = 14 * 60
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

/// 寫明是搭船的字
private let DEPART_BOAT_WORDS: [String] = ["碼頭", "渡輪", "渡船", "船", "フェリー", "ferry", "pier", "harbor", "harbour"]

private func departHas(_ word: String, _ list: [String]) -> Bool {
    return list.contains { (x: String) -> Bool in word.contains(x) }
}

private func departStation(_ word: String) -> Bool {
    if word.hasSuffix("站") || word.hasSuffix("駅") || word.hasSuffix("역") { return true }
    return departHas(word, ["車站", "高鐵", "火車", "新幹線", "客運", "巴士", "station"])
}

/// 寫的是港口、碼頭、渡輪、船。香港的港不算；寫了車站的（南港站）算車，除非明講碼頭、渡輪、船
private func departBoatWord(_ word: String) -> Bool {
    if departHas(word, DEPART_BOAT_WORDS) { return true }
    if departStation(word) { return false }
    return word.replacingOccurrences(of: "香港", with: "").contains("港")
}

/// 看他寫的地方是哪一種。有寫機場的先算機場（香港機場、關西空港不是港口）
func departKind(_ d: TripDepart) -> DepartKind {
    let word: String = (d.from ?? "").lowercased()
    if word.isEmpty { return .air }
    if departHas(word, ["仁川", "incheon", "icn", "인천"]) { return .incheon }
    if departHas(word, ["金浦", "gimpo", "gmp", "김포"]) { return .gimpo }
    if departHas(word, ["機場", "空港", "航廈", "airport", "공항"]) { return .air }
    if departStation(word) || departBoatWord(word) { return .road }
    return .air
}

/// 從港口、碼頭走的：搭的是船，不是飛機也不是車
func departBoat(_ d: TripDepart) -> Bool {
    return departKind(d) == .road && departBoatWord((d.from ?? "").lowercased())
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

/// 首爾那兩個機場路上多久照表，不用查。pack 是這趟在首爾：只有首爾知道仁川、金浦大概多久
private func departWayTable(_ d: TripDepart, pack: Bool) -> Int? {
    if !pack { return nil }
    switch departKind(d) {
    case .incheon: return DEPART_WAY_INCHEON
    case .gimpo: return DEPART_WAY_GIMPO
    case .air, .road: return nil
    }
}

/// 路上幾分鐘。首爾兩個機場照表；way 是從住的地方估出來的（Trip.departWayMin），有就用；都沒有才用固定值
private func departWayFor(_ d: TripDepart, pack: Bool, way: Int? = nil) -> Int {
    if let table = departWayTable(d, pack: pack) { return table }
    if let way { return max(way, DEPART_WAY_LEAST) }
    return departKind(d) == .road ? DEPART_WAY_ROAD : DEPART_WAY_AIR
}

/// 最晚幾點要出發（估）：從最後一天 0 點起第幾分鐘，往前取整十分。比 0 小是前一晚，超過 1440 是最後一天過了半夜。
/// way 是估出來的路上幾分鐘，沒有就照固定值
func departBy(_ d: TripDepart, leave: Part, pack: Bool, way: Int? = nil) -> Int? {
    guard let at = departMinute(d, leave: leave) else { return nil }
    let raw: Int = at - departLead(d) - departWayFor(d, pack: pack, way: way)
    return Int((Double(raw) / 10).rounded(.down)) * 10
}

/// 排站用的「最後一天幾點走」：沒填飛機就是他選的那個；有填就看幾點前要出發，上午、下午各夠不夠用。
/// oneDay 是只有一天的行程：到的那天就要走，照「幾點到」到「幾點前要出發」中間排，線放寬
func leaveBy(_ leave: Part, _ d: TripDepart?, pack: Bool, way: Int? = nil, oneDay: Bool = false) -> Part {
    guard let d, let by = departBy(d, leave: leave, pack: pack, way: way) else { return leave }
    if by >= (oneDay ? DEPART_ONE_PM_FREE : DEPART_PM_FREE) { return .eve }
    return by >= (oneDay ? DEPART_ONE_AM_FREE : DEPART_AM_FREE) ? .pm : .am
}

/* ---------- 路上多久：查過的存在行程裡 ---------- */

/// 最後一天早上住的那一間查到的位置：換過住處的照最後換的那一間。沒查到位置是 nil
func departHomeSpot(staySpot: StaySpot?, stays: [TripStay]?, days: Int) -> StaySpot? {
    if let last = staysClean(stays, days: days)?.last { return last.spot }
    return staySpot
}

/// 這一組「從哪裡走」和住處的記號。對得上才算查過；不用查的（沒寫從哪裡走、首爾兩個機場照表）是 nil
func departWayKey(
    _ d: TripDepart?, pack: Bool, staySpot: StaySpot?, stays: [TripStay]?, days: Int, drive: Bool?
) -> String? {
    guard let d, let from = d.from, departWayTable(d, pack: pack) == nil else { return nil }
    let home: StaySpot? = departHomeSpot(staySpot: staySpot, stays: stays, days: days)
    let at: String = home.map { (s: StaySpot) -> String in
        return String(format: "%.4f,%.4f", s.lat, s.lng)
    } ?? "-"
    return "\(from)|\(at)|\(drive == true ? "drive" : "-")"
}

/// 查到「從哪裡走」在 (lat, lng)：從住的地方過去大概幾分鐘（估），照估站跟站的同一套直線算法（legRough），往上取整十分。
/// 不知道住哪是 nil
func departWayMinutes(home: StaySpot?, lat: Double, lng: Double, _ st: Settings, drive: Bool) -> Int? {
    guard let home else { return nil }
    let a: GeoPt = GeoPt(lat: home.lat, lng: home.lng)
    guard let l = legRough(a, GeoPt(lat: lat, lng: lng), st, drive: drive) else { return nil }
    return max(DEPART_WAY_LEAST, Int((Double(l.min) / 10).rounded(.up)) * 10)
}

/// 查完要存的那一份。lat、lng 是 nil 就是查了沒有這個地方：照樣存，不用再查
func departWayOf(
    key: String, home: StaySpot?, lat: Double?, lng: Double?, _ st: Settings, drive: Bool
) -> DepartWay {
    guard let lat, let lng else { return DepartWay(key: key, lat: nil, lng: nil, min: nil) }
    let min: Int? = departWayMinutes(home: home, lat: lat, lng: lng, st, drive: drive)
    return DepartWay(key: key, lat: lat, lng: lng, min: min)
}

extension Trip {
    /// 現在這一組「從哪裡走」和住處的記號。不用查是 nil
    var departWayKeyNow: String? {
        return departWayKey(depart, pack: hasPack, staySpot: staySpot, stays: stays, days: days, drive: drive)
    }

    /// 存著、而且還對得上的那一份。改過從哪裡走或住處的是 nil
    var departWayNow: DepartWay? {
        guard let way = departWay, let key = departWayKeyNow, way.key == key else { return nil }
        return way
    }

    /// 估出來的路上幾分鐘。沒有就照固定值
    var departWayMin: Int? { return departWayNow?.min }

    /// 最後一天哪幾段排得了看這個，不要直接看 leave
    var leaveNow: Part {
        return leaveBy(leave, depart, pack: hasPack, way: departWayMin, oneDay: days == 1)
    }

    /// 最後一天早上住的那一間查到的位置
    var departHome: StaySpot? {
        return departHomeSpot(staySpot: staySpot, stays: stays, days: days)
    }
}

extension TripDraft {
    var departWayKeyNow: String? {
        return departWayKey(depart, pack: hasPack, staySpot: staySpot, stays: stays, days: days, drive: drive)
    }

    var departWayMin: Int? {
        guard let way = departWay, let key = departWayKeyNow, way.key == key else { return nil }
        return way.min
    }

    var leaveNow: Part {
        return leaveBy(leave, depart, pack: cityHasPack(city), way: departWayMin, oneDay: days == 1)
    }
}

/// 查到路上多久之後存進行程。最後一天因此多出來能排的時段打開、先空著；
/// 變成來不及的時段不關、裡面的站不動（背景查到的不能自己搬站），卡片和提醒照新的時間講。
/// 這趟已經不是那一組（改過從哪裡走、住處）就不存，回 false
@discardableResult
func setDepartWay(_ t: inout Trip, _ way: DepartWay) -> Bool {
    guard t.departWayKeyNow == way.key else { return false }
    t.departWay = way
    let open: [Part] = endsOpenParts(t.days, t.arrive, t.leaveNow, t.days, early: t.early == true)
    for si in t.slots.indices where t.slots[si].day == t.days && t.slots[si].off == true {
        if !open.contains(t.slots[si].part) { continue }
        t.slots[si].off = nil
        t.slots[si].clearRest()
        t.slots[si].items = []
        // 沒有資料的城市先空著，不寫留白（跟 reslotEnds 打開時段同一個做法）
        if t.hasPack { t.slots[si].leftEmpty() }
    }
    return true
}

/* ---------- 給人看的字 ---------- */

/// 去哪裡搭：他寫的，沒寫就是機場
func departPlace(_ d: TripDepart) -> String {
    return d.from ?? "機場"
}

/// 「20:00 的飛機」「9:30 的車」「18:00 的船」
func departWhat(_ d: TripDepart) -> String {
    if departKind(d) != .road { return "\(d.at) 的飛機" }
    return departBoat(d) ? "\(d.at) 的船" : "\(d.at) 的車"
}

/// 「45 分鐘」「1 小時」「1 個半小時」「2 小時 40 分」
private func departSpan(_ minutes: Int) -> String {
    let hours: Int = minutes / 60
    let rest: Int = minutes % 60
    if hours == 0 { return "\(rest) 分鐘" }
    if rest == 0 { return "\(hours) 小時" }
    if rest == 30 { return "\(hours) 個半小時" }
    return "\(hours) 小時 \(rest) 分"
}

/// 「15:30」；比 0 小是「前一晚 21:30」，4 點前和過了半夜都接「半夜」
func departClock(_ by: Int) -> String {
    if by < 0 { return "前一晚 " + bookClock(by + 1440) }
    if by >= 1440 { return "半夜 " + bookClock(by - 1440) }
    return by < LAST_NIGHT_UNTIL * 60 ? "半夜 " + bookClock(by) : bookClock(by)
}

/// 「20:00 的飛機，從仁川機場走。起飛前 3 小時到、路上先抓 1 個半小時，大概 15:30 前要出發（估）。」沒填是 nil。
/// 路上那一段三種寫法：首爾兩個機場照表（上面那句）；從住的地方估出來的寫「從住的地方過去估」；
/// 都沒有的寫明多久不知道、是照一般情況抓的
func departLine(_ d: TripDepart?, leave: Part, pack: Bool, way: Int? = nil) -> String? {
    guard let d, let by = departBy(d, leave: leave, pack: pack, way: way) else { return nil }
    let road: Bool = departKind(d) == .road
    let before: String = road ? (departBoat(d) ? "開船前" : "開車前") : "起飛前"
    let span: String = departSpan(departWayFor(d, pack: pack, way: way))
    var out: String = departWhat(d) + (d.from.map { (x: String) -> String in "，從\(x)走" } ?? "") + "。"
    out += "\(before) \(departSpan(departLead(d)))到"
    if departWayTable(d, pack: pack) != nil {
        out += "、路上先抓 \(span)，"
    } else if way != nil {
        out += "、從住的地方過去估 \(span)，"
    } else {
        out += "，路上多久不知道、先照一般情況抓 \(span)（請自己確認），"
    }
    return out + "大概 \(departClock(by)) 前要出發（估）。"
}

func departLine(_ t: Trip) -> String? {
    return departLine(t.depart, leave: t.leave, pack: t.hasPack, way: t.departWayMin)
}

/// 表單上那一題下面的字：什麼時候要出發，最後一天哪幾段排得了。oneDay 是只有一天的行程
func departNote(_ d: TripDepart, leave: Part, pack: Bool, way: Int? = nil, oneDay: Bool = false) -> String? {
    guard let line = departLine(d, leave: leave, pack: pack, way: way) else { return nil }
    let day: String = oneDay ? "那天" : "最後一天"
    switch leaveBy(leave, d, pack: pack, way: way, oneDay: oneDay) {
    case .am:
        let early: Bool = (departBy(d, leave: leave, pack: pack, way: way) ?? 0) < 0
        if oneDay { return line + "來不及排站。" }
        return line + (early ? "最後一天不排站，前一晚也別排太晚。" : "最後一天不排站。")
    case .pm: return line + (oneDay ? "那天只排到上午。" : "最後一天只排上午。")
    case .eve: return line + "\(day)上午、下午都會排。"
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
/// 最後一天整天都講（只有一天的行程就是當天整天）；中午前就要出發的，前一晚六點起先講，過了半夜接著講。沒填、已經開走了是 nil
func departToday(_ t: Trip, _ day: Int, minute: Int) -> DepartToday? {
    guard let d = t.depart, let by = departBy(d, leave: t.leave, pack: t.hasPack, way: t.departWayMin),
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
    guard let d = t.depart, !t.start.isEmpty,
        let by = departBy(d, leave: t.leave, pack: t.hasPack, way: t.departWayMin)
    else { return nil }
    let last: String = addDays(t.start, t.days - 1)
    let at: Int = by - DEPART_REMIND_LEAD
    if at < 0 { return (on: addDays(last, -1), minutes: at + 1440) }
    if at >= 1440 { return (on: addDays(last, 1), minutes: at - 1440) }
    return (on: last, minutes: at)
}

/// 講給 AI 聽的那一段。後端沒有這一欄，靠習慣那段字講清楚。沒填是空字串。
/// 只有一天的行程：講明到的那天就要走、站要在幾點前收尾，不然 AI 會把下午、晚上排滿
func departHabit(_ t: Trip) -> String {
    guard let d = t.depart, let by = departBy(d, leave: t.leave, pack: t.hasPack, way: t.departWayMin)
    else { return "" }
    let from: String = d.from.map { (x: String) -> String in "，從\(textHidingStay(oneLine(x), t))走" } ?? ""
    let one: Bool = t.days == 1
    let day: String = one ? "這趟只有一天，當天" : "最後一天（第 \(t.days) 天）"
    let head: String = "\(day)\(departWhatPlain(d))\(from)，大概 \(departClock(by)) 前就要出發（估的）"
    switch t.leaveNow {
    case .am: return head + (by < 0 && !one ? "，那天不要排站，前一晚也要早點收尾" : "，那天不要排站")
    case .pm:
        if one { return head + "，那天的站要在 \(departClock(by)) 前收尾，之後不要排站" }
        return head + "，那天中午以後不要排站，上午排市區或順路的"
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
