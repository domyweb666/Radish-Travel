// 小提醒什麼時候出現（2026-12-23，docs/競品研究-2026-12-22/07-實作分工.md 第 8 節）：
// 一站頁的從哪出來、電梯、取號；今日的末班；這趟清單的春節中秋。內容在 seoul-checked.json，沒查到的是 nil，就不出現。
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

/// 一站頁的小提醒，照順序。從哪出來一直在；電梯看 liftWanted；取號、電梯去過了就不講
func stopHints(_ d: AppState, _ it: Stop, fact: (String) -> PlaceFact? = factOf) -> [StopHint] {
    guard let f = fact(it.id) else { return [] }
    let kept: Bool = it.status == .kept
    var out: [StopHint] = []
    if let text = f.exit, !text.isEmpty {
        out.append(StopHint(id: "exit", label: "從哪出來", text: text))
    }
    if let text = f.lift, !text.isEmpty, kept, liftWanted(d, it) {
        out.append(StopHint(id: "lift", label: "少走一點", text: text))
    }
    if let text = f.queue, !text.isEmpty, kept {
        out.append(StopHint(id: "queue", label: "現場怎麼排", text: text))
    }
    return out
}

/* ---------- 末班 ---------- */

/// 晚上幾點起講末班
private let NIGHT_FROM: Int = 18
/// 平常晚上的那一句
let NIGHT_TEXT: String = "地鐵末班多半在午夜前後，每站不同，回程先查 Naver。"
/// 名字裡有這個字的是機場線、機場巴士，晚上到、晚上走的那天才講
private let NIGHT_AIR: String = "機場"
private let NIGHT_AIR_IN: String = "進市區"

/// 今日頁的末班：line 是那一行，lines 是點開看的全部
struct NightHint: Hashable, Sendable {
    var line: String
    var lines: [NightLine]
}

/// 旅途中第 day 天、現在 hour 點，要不要講末班。18 點以前不講。
/// 晚上才到、晚上才走的那天講機場線；其他天今晚有排站才講，沒有就不佔位子
func nightHint(
    _ t: Trip, _ day: Int, hour: Int, _ c: SeoulChecked = SeoulChecked.shared
) -> NightHint? {
    if hour < NIGHT_FROM { return nil }
    let all: [NightLine] = c.night ?? []
    let city: [NightLine] = all.filter { (x: NightLine) -> Bool in !x.name.contains(NIGHT_AIR) }
    let landing: Bool = day == 1 && t.arrive == .eve
    let leaving: Bool = day == t.days && t.leave == .eve
    if landing || leaving {
        let air: [NightLine] = all.filter { (x: NightLine) -> Bool in
            return x.name.contains(NIGHT_AIR) && x.name.contains(NIGHT_AIR_IN) == landing
        }
        if let first = air.first {
            return NightHint(line: "\(first.name)：\(first.text)。", lines: air + city)
        }
    }
    let out: Bool = dayStops(t, day).contains { (x: Found) -> Bool in x.s.part == .eve }
    if city.isEmpty || !out { return nil }
    return NightHint(line: NIGHT_TEXT, lines: city)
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
    if t.start.isEmpty || phase == Phase.done { return nil }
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
