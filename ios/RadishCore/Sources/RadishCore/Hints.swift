// 小提醒什麼時候出現（2026-12-23，docs/競品研究-2026-12-22/07-實作分工.md 第 8 節）：
// 一站頁的從哪出來、電梯、取號；今日的末班（時間照 StopWay.swift 的 dayLasts）；這趟清單的春節中秋。內容在 seoul-checked.json，沒查到的是 nil，就不出現。
// 純函式，不碰畫面。SwiftUI 版才有，mobile/ 沒有對應的 TS。
import Foundation

/* ---------- 一站頁 ---------- */

/// 一站頁的一列小提醒
struct StopHint: Hashable, Sendable {
    var id: String  // exit、lift、queue
    var label: String
    var text: String
}

/// 這一站要不要講電梯和計程車：這趟要少走路或避開階梯（有長輩那項調整也算），或那天是第一天、最後一天，身上有行李
func liftWanted(_ d: AppState, _ it: Stop) -> Bool {
    let st: Settings = tripSettings(tripOwnSettings(d), d.trip?.tweaks)
    if st.walk == .less || st.body.contains(.stairs) { return true }
    guard let trip = d.trip, let x = findItem(trip, it.id) else { return false }
    return x.s.day == 1 || x.s.day == trip.days
}

/// 一站頁的小提醒，照順序。從哪出來一直在，除了路線在別的站下車；電梯看 liftWanted；取號、電梯去過了就不講
func stopHints(_ d: AppState, _ it: Stop, fact: (String) -> PlaceFact? = factOf) -> [StopHint] {
    guard let f = fact(it.id) else { return [] }
    let kept: Bool = it.status == .kept
    // 路線在別的站下車：講這一站出口的句子都不寫，同一頁才不會有兩個下車站。去過的站沒有寫路線，照留
    let named: String? = exitStation(f.exit ?? "") ?? exitStation(f.lift ?? "")
    var other: Bool = false
    if kept, let name = named, let t = d.trip, let end = arriveStation(t, d.settings, it.id) {
        other = !subwayNamed(end, name)
    }
    let exit: String? = other ? withoutExits(f.exit) : f.exit
    let lift: String? = other ? withoutExits(f.lift) : f.lift
    var out: [StopHint] = []
    if let text = exit, !text.isEmpty {
        out.append(StopHint(id: "exit", label: other ? "先知道" : "從哪出來", text: text))
    }
    if let text = lift, !text.isEmpty, kept, liftWanted(d, it) {
        out.append(StopHint(id: "lift", label: "少走一點", text: text))
    }
    if let text = f.queue, !text.isEmpty, kept {
        out.append(StopHint(id: "queue", label: "現場怎麼排", text: text))
    }
    return out
}

/// 拿掉講出口、講從車站怎麼走的句子，剩下的照留（「別叫計程車直接上塔」）
private func withoutExits(_ text: String?) -> String? {
    let kept: [String] = (text ?? "").components(separatedBy: "。").filter { (x: String) -> Bool in
        return !x.isEmpty && !x.contains("出口") && !x.contains("從車站")
    }
    return kept.isEmpty ? nil : kept.joined(separator: "。")
}

/* ---------- 末班 ---------- */

/// 晚上幾點起講末班
private let NIGHT_FROM: Int = 18
/// 講到凌晨幾點：地鐵收班之後再留一下，那時候算前一天的晚上
private let NIGHT_UNTIL: Int = 3
/// 算出來的末班已經過了，接在後面的那一句
let NIGHT_GONE: String = "這班應該已經開走了，點開看深夜怎麼回去。"
/// 平常晚上的那一句
let NIGHT_TEXT: String = "地鐵末班多半在午夜前後，每站不同，回程先查 Naver。"
/// 名字裡有這個字的是機場線、機場巴士，晚上到、晚上走的那天才講
private let NIGHT_AIR: String = "機場"
private let NIGHT_AIR_IN: String = "進市區"

/// 查到位置的住處，離那一帶多近才算住那裡（公里，km() 算的）。跟地鐵走到站的上限一樣
private let NIGHT_HOME_KM: Double = 2

/// 「蠶室、江南回弘大」這種講回哪一帶的，要跟這趟住的地方對得上才列。名字沒有「回」的是大家都用得到的，照列。
/// 住處沒填（沒選哪一帶、也沒查到位置）就不知道對不對得上，不列
private func nightFitsHome(_ x: NightLine, _ t: Trip) -> Bool {
    guard let cut = x.name.range(of: "回", options: .backwards) else { return true }
    let to: String = String(x.name[cut.upperBound...])
    if let spot = t.staySpot {
        guard let area = HOTEL.values.first(where: { (h: HotelPt) -> Bool in h.n == to }) else { return false }
        guard let far = km(GeoPt(lat: spot.lat, lng: spot.lng), GeoPt(area)) else { return false }
        return far <= NIGHT_HOME_KM
    }
    guard let base = t.base, let home = HOTEL[base] else { return false }
    return home.n == to
}

/// 今日頁的末班：tops 是直接看得到的那幾行，lines 是點開看的全部
struct NightHint: Hashable, Sendable {
    var tops: [String]
    var lines: [NightLine]
}

/// 旅途中第 today 天、現在 hour 點 minute 分，要不要講末班。18 點起，到凌晨 3 點前（算前一天的晚上）。
/// 今晚有排站才講，寫最後一站回住處那段算出來的末班，跟一站頁同一句；算不出來才寫 NIGHT_TEXT。
/// 晚上才到、晚上才走的那天多講機場線，放最前面，算出來的回住處末班不會蓋掉它
func nightHint(
    _ t: Trip, _ base: Settings, _ today: Int, hour: Int, minute: Int = 0, _ c: SeoulChecked = SeoulChecked.shared
) -> NightHint? {
    if !t.hasPack { return nil }  // 末班是首爾地鐵的
    let late: Bool = hour < NIGHT_UNTIL
    if !late && hour < NIGHT_FROM { return nil }
    let day: Int = late ? today - 1 : today
    if day < 1 { return nil }
    let now: Int = (late ? hour + 24 : hour) * 60 + minute
    let all: [NightLine] = c.night ?? []
    var lines: [NightLine] = all.filter { (x: NightLine) -> Bool in
        return !x.name.contains(NIGHT_AIR) && nightFitsHome(x, tripAt(t, day, .end))
    }
    let landing: Bool = day == 1 && t.arrive == .eve
    let leaving: Bool = day == t.days && departAhead(t, minute: now)
    let out: Bool = dayStops(t, day).contains { (x: Found) -> Bool in x.s.part == .eve }
    if !landing && !leaving && !out { return nil }

    let lasts: [DayLast] = dayLasts(t, base, day)
    var tops: [String] = []
    var gone: Int? = nil  // 最後寫的那一班幾點開
    if landing || leaving {
        // 核對過的只有仁川機場的，從別的地方走就不講
        let known: Bool = landing || departIncheon(t.depart)
        let air: [NightLine] = all.filter { (x: NightLine) -> Bool in
            return known && x.name.contains(NIGHT_AIR) && x.name.contains(NIGHT_AIR_IN) == landing
        }
        // 機場排成一站的，寫那一段算出來的，跟一站頁同一句
        let own: DayLast? = lasts.first { (x: DayLast) -> Bool in
            return landing ? x.fromAir : known && x.toAir
        }
        if let x = own {
            tops.append(x.text)
            gone = x.minute
        } else if let x = air.first {
            let mark: String = x.status == FactStatus.official ? "" : "（\(bookStatusWord(x.status))）"
            tops.append("\(x.name)：\(x.text)\(mark)。")
        }
        lines = air + lines
    }
    if out && !leaving, let home = lasts.last, home.home, !tops.contains(home.text) {
        tops.append(home.text)
        gone = home.minute
    }
    if tops.isEmpty && out { tops.append(NIGHT_TEXT) }
    if tops.isEmpty || lines.isEmpty { return nil }
    if let x = gone, now >= x { tops.append(NIGHT_GONE) }
    return NightHint(tops: tops, lines: lines)
}

/* ---------- 第一天：從機場、車站到住的地方 ---------- */

/// 今日頁第一站之前那張卡。tops 是直接看得到的，lines 是點開看的全部（只有首爾有核對過的）
struct LandingHint: Hashable, Sendable {
    var tops: [String]
    var lines: [NightLine]
}

/// 深夜：機場線收了或還沒開，先講機場巴士
private let LANDING_LATE: Int = 22
private let LANDING_EARLY: Int = 5
/// 機場巴士那一筆的名字裡有這兩個字
private let LANDING_BUS: String = "巴士"
/// 仁川機場第一航廈的機場線車站
private let LANDING_AIR: GeoPt = GeoPt(lat: 37.4475, lng: 126.4524)
/// 金浦機場的地鐵站
private let GIMPO_AIR: GeoPt = GeoPt(lat: 37.56217, lng: 126.80127)

let LANDING_OWN: String = "這一段 app 沒有資料，出發前自己查好怎麼搭。"
let LANDING_OWN_NO_STAY: String = "這一段 app 沒有資料，出發前自己查好怎麼搭。填了住的地方，這裡就能找路。"
let LANDING_DRIVE: String = "自己開車過去，路上多久按找路看。"
let LANDING_HIRED: String = "包車過去的話，先跟司機約好在哪裡碰面。路上多久按找路看。"

/// 第 1 天、還沒標去過任何一站，要不要講怎麼到住的地方。不管選幾點到都講。
/// 晚上到的常常過了半夜才落地，那時手機算第 2 天，照樣講。上午到的，到了晚上就收掉（沒有按去過了的，不會掛一整天）。
/// 首爾用核對過的那兩筆：白天寫機場線到住處大概多久（照班表估），深夜先講機場巴士。其他城市不編
func landingHint(
    _ t: Trip, _ base: Settings, _ today: Int, hour: Int, minute: Int = 0, _ c: SeoulChecked = SeoulChecked.shared
) -> LandingHint? {
    let past: Bool = today == 2 && hour < NIGHT_UNTIL && t.arrive == .eve
    if today != 1 && !past { return nil }
    if t.arrive == .am && hour >= NIGHT_FROM { return nil }
    if dayStops(t, 1).contains(where: { (x: Found) -> Bool in x.it.status == .pulled }) { return nil }
    if t.drive == true { return LandingHint(tops: [t.hired == true ? LANDING_HIRED : LANDING_DRIVE], lines: []) }
    let own: String = stayMissing(t) ? LANDING_OWN_NO_STAY : LANDING_OWN
    if !t.hasPack { return LandingHint(tops: [own], lines: []) }

    let air: [NightLine] = (c.night ?? []).filter { (x: NightLine) -> Bool in
        return x.name.contains(NIGHT_AIR) && x.name.contains(NIGHT_AIR_IN)
    }
    let night: Bool = hour >= LANDING_LATE || hour < LANDING_EARLY
    if !night && t.arrive != .eve, let line = landingRail(t, base, hour * 60 + minute) {
        return LandingHint(tops: [line], lines: air)
    }
    let bus: [NightLine] = air.filter { (x: NightLine) -> Bool in x.name.contains(LANDING_BUS) }
    let rail: [NightLine] = air.filter { (x: NightLine) -> Bool in !x.name.contains(LANDING_BUS) }
    let order: [NightLine] = night ? bus + rail : rail + bus
    let area: String? = tripArea(t, base)
    let tops: [String] = order.map { (x: NightLine) -> String in landingText(x, area) }
    return LandingHint(tops: tops.isEmpty ? [own] : tops, lines: order)
}

/// 最後一天怎麼去機場，天亮就先講，不等到晚上六點（之後 nightHint 接著講末班）。
/// 只有首爾有核對過的；自己開車的、機場已經排成一站的不講。沒選住哪、班表還沒讀好就只放核對過的那幾條。
/// 寫了從金浦走的只有算出來的那一行（lines 是空的）；從別的機場、車站走的，和已經開走了的不講
func departHint(
    _ t: Trip, _ base: Settings, _ today: Int, hour: Int, minute: Int = 0, _ c: SeoulChecked = SeoulChecked.shared
) -> NightHint? {
    if !t.hasPack || today != t.days || t.drive == true { return nil }
    if hour < LAST_NIGHT_UNTIL || hour >= NIGHT_FROM { return nil }
    let now: Int = hour * 60 + minute
    if let d = t.depart {
        if let fly = departMinute(d, leave: t.leave), now >= fly { return nil }
        if departKind(d) == .gimpo {
            guard let line = departRail(t, base, now, to: GIMPO_AIR, name: "金浦機場") else { return nil }
            return NightHint(tops: [line + "。"], lines: [])
        }
        if !departIncheon(d) { return nil }
    }
    if dayLasts(t, base, today).contains(where: { (x: DayLast) -> Bool in x.toAir }) { return nil }
    let air: [NightLine] = (c.night ?? []).filter { (x: NightLine) -> Bool in
        return x.name.contains(NIGHT_AIR) && !x.name.contains(NIGHT_AIR_IN)
    }
    guard let first = air.first else { return nil }
    if let line = departRail(t, base, now, to: LANDING_AIR, name: "仁川機場第一航廈") {
        return NightHint(tops: [line + "，可能少算 10 分鐘左右。"], lines: air)
    }
    let mark: String = first.status == FactStatus.official ? "" : "（\(bookStatusWord(first.status))）"
    return NightHint(tops: ["\(first.name)：\(first.text)\(mark)。"], lines: air)
}

/// 住的地方到機場那一行，照班表估，現在出發的話。後面沒有句號
private func departRail(_ t: Trip, _ base: Settings, _ minute: Int, to: GeoPt, name: String) -> String? {
    if t.base == nil && t.staySpot == nil { return nil }
    var st: Settings = tripSettings(base, t.tweaks)
    st.move = .transit
    let home: GeoPt = homePtAt(st, t, t.days, .start)
    guard let r = leg(home, to, st, minute: minute, day: legDay(t, t.days))?.sub else { return nil }
    return "到\(name)搭\(subwayShort(r))"
}

/// 機場線到住的地方那一行，照班表估。沒選住哪、班表還沒讀好、那個時間沒有車是 nil
private func landingRail(_ t: Trip, _ base: Settings, _ minute: Int) -> String? {
    if t.base == nil && t.staySpot == nil { return nil }
    var st: Settings = tripSettings(base, t.tweaks)
    st.move = .transit
    let home: GeoPt = homePtAt(st, t, 1, .end)
    guard let r = leg(LANDING_AIR, home, st, minute: minute, day: legDay(t, 1))?.sub else { return nil }
    return "從仁川機場第一航廈搭\(subwayShort(r))，可能少算 10 分鐘左右。"
}

/// 機場那兩筆寫成一句。巴士那一筆只留到住處那一帶的那條（弘大是 N6002），對不到就全部寫；二手的標出來
private func landingText(_ x: NightLine, _ area: String?) -> String {
    let mark: String = x.status == FactStatus.official ? "" : "（\(bookStatusWord(x.status))）"
    var parts: [String] = x.text.components(separatedBy: "。")
    if x.name.contains(LANDING_BUS), let area, let head = parts.first {
        let routes: [String] = head.components(separatedBy: "，")
        if let mine = routes.first(where: { (r: String) -> Bool in r.contains(area) }) { parts[0] = mine }
    }
    return "\(x.name)：\(parts.joined(separator: "。"))\(mark)。"
}

/* ---------- 春節、中秋 ---------- */

/// 這一天在哪個連假裡。接在後面的補假也算
func festivalOn(_ iso: String, _ c: SeoulChecked = SeoulChecked.shared) -> FestivalTip? {
    for tip in c.festival ?? [] {
        let days: [String] = c.lunar[tip.lunar] ?? []
        var d: String = iso
        for _ in 0..<7 {
            if days.contains(d) { return tip }
            if !c.holidays.contains(d) { break }
            d = addDays(d, -1)
        }
    }
    return nil
}

/// 這趟清單第 day 天碰到春節、中秋的那一句。沒碰到、已經過去的天、回來之後是 nil。
/// 那年的公告還沒出，店家開不開是照平常的公休規則推的，有這種站就講清楚；連假後補休的那天也講
func festivalLine(
    _ t: Trip, _ day: Int, _ phase: Phase?, _ c: SeoulChecked = SeoulChecked.shared,
    fact: (String) -> PlaceFact? = factOf
) -> String? {
    if t.start.isEmpty || phase == Phase.done || !t.hasPack { return nil }
    if case .trip(let today)? = phase, day < today { return nil }
    let iso: String = addDays(t.start, day - 1)
    let kept: [Found] = dayStops(t, day).filter { (x: Found) -> Bool in x.it.status == .kept }
    if let tip = festivalOn(iso, c) {
        let guessed: Bool = kept.contains { (x: Found) -> Bool in
            guard let f = fact(x.it.id) else { return false }
            return f.shift != nil || !(f.closedOn ?? []).isEmpty
        }
        if !guessed { return tip.text }
        return "這天是\(tip.name)。這幾站開不開是照公休規則推的，去之前再看公告，小店也先查。"
    }
    if festivalOn(addDays(iso, -1), c) == nil { return nil }
    let moved: Found? = kept.first { (x: Found) -> Bool in
        guard let f = fact(x.it.id), f.shift == .next else { return false }
        return !(f.closed ?? []).contains(dowOf(iso)) && closedWhy(f, iso, c) != nil
    }
    guard let x = moved else { return nil }
    return "「\(x.it.n)」連假後這天補休，是照公休規則推的，去之前再看公告。"
}

/* ---------- 現場取號 ---------- */

/// 旅程須知「在當地」的取號。每家店用哪一套沒有逐家查到（PlaceFact.queue 都還是空的），所以只講各套怎麼用。
/// KakaoTalk 會不會通知台灣門號沒查到，不寫
let QUEUE_FACTS: [Fact] = [
    Fact(
        text: "用 CatchTable 的店：下載 Global 版，用 Google、Apple 或 email 註冊就好，不用韓國門號。候位免訂金，號碼寄到 email。有些店只收現場平板登記，人要先到",
        status: "看過官方頁", checked: "2026-12-23", source: "韓國觀光公社 2026-06、2024-09"),
    Fact(
        text: "用 Tabling 的店：要韓國門號驗證，直接問店員",
        status: "二手核對", checked: "2026-12-23", source: "旅遊媒體，沒讀到官方說明"),
    Fact(
        text: "店門口的機台有的沒有外文，先找 Language 鍵",
        status: "二手核對", checked: "2026-12-23", source: "旅遊媒體"),
]
