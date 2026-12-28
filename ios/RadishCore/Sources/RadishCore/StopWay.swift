// 一站頁的「怎麼來」：從上一站（第一站是從住的地方）過來那一段；這天最後一站再加搭地鐵回住的地方那一段。
// 平常只有一行，哪站上、哪站轉、哪站下點開才看。末班只有晚上的段和回住處那段才寫，機場那段提醒多抓時間。
// 純函式，畫面在 Radish/Screens/StopScreenParts.swift 的 StopWayRow。SwiftUI 版才有，mobile/ 沒有對應的 TS。
import Foundation

struct StopWay: Hashable, Sendable {
    var home: Bool  // 回住的地方那一段
    var line: String
    /// 收著也看得到的：末班、機場多抓時間
    var tips: [String]
    /// 點開才看的一步一步。不是搭地鐵的是空的，就不能點
    var steps: [String]
}

/// 去機場、從機場來的那一段
let AIRPORT_WAY_TIP: String = "機場這段可能少算 10 分鐘左右，趕飛機多抓一點時間。"
/// 還沒選出發日，不知道是平日還是假日
let GUESSED_DAY_TIP: String = "還沒選出發日，照平日班表算。"

/// line 是畫面上那一行（roadFromLine）。sub 是搭地鐵才有的班表，拿來寫一步一步和末班
private func stopWay(_ line: String, _ sub: SubwayRoute?, home: Bool, late: Bool) -> StopWay {
    guard let r = sub else { return StopWay(home: home, line: line, tips: [], steps: []) }
    var tips: [String] = []
    if late, let last = subwayLastText(r, home: home) { tips.append(last) }
    if subwayAirport(r) { tips.append(AIRPORT_WAY_TIP) }
    var steps: [String] = subwaySteps(r)
    if r.dayGuessed { steps.append(GUESSED_DAY_TIP) }
    return StopWay(home: home, line: line, tips: tips, steps: steps)
}

/// 過來這一段算不出來時寫什麼。from 是上一站的名字，這天第一站是 nil。
/// 只差沒填住的地方就講要填；填了但查不到位置、這一站自己沒有位置的，還是距離不明
func wayUnknownText(_ t: Trip, from: String?, to: Stop) -> String {
    if let from { return "從\(from)過去的距離不明，到時候查地圖" }
    let placed: Bool = to.lat != nil && to.lng != nil
    if stayMissing(t) && placed { return "還沒填住的地方，填了才算得出來" }
    return "從住的地方過去的距離不明，到時候查地圖"
}

/// 這一站的一段或兩段。這一站沒有位置（自己加的、還沒查它在哪）、不在那一天裡，是空的
func stopWays(_ t: Trip, _ base: Settings, _ found: Found) -> [StopWay] {
    if found.it.lat == nil || found.it.lng == nil { return [] }
    let stopId: String = found.it.id
    let all: [Found] = dayStops(t, found.s.day)
    guard let at = all.firstIndex(where: { (x: Found) -> Bool in x.it.id == stopId }) else { return [] }
    // 跟清單、下一站卡同一份：AI 估的還算數就寫它的
    let legs: [RoadLeg] = roadLegs(t, base, found.s.day)
    let from: String? = at == 0 ? nil : all[at - 1].it.n
    var out: [StopWay] = []
    if at < legs.count, let line = roadFromLine(legs[at], day: found.s.day, from: from) {
        // AI 寫的不是搭地鐵，就不放地鐵的一步一步和末班
        let rides: Bool = legs[at].go.map { (go: String) -> Bool in goMode(go) == "地鐵" } ?? true
        let sub: SubwayRoute? = rides ? legs[at].leg?.sub : nil
        out.append(stopWay(line, sub, home: false, late: found.s.part == .eve))
    } else {
        let line: String = wayUnknownText(tripAt(t, found.s.day, .start), from: from, to: found.it)
        out.append(StopWay(home: false, line: line, tips: [], steps: []))
    }
    if at == all.count - 1, at + 1 < legs.count, let back = legs[at + 1].leg, let sub = back.sub {
        out.append(stopWay("回住的地方・" + legBrief(back), sub, home: true, late: true))
    }
    return out
}

/// 這天某一段的末班。text 跟一站頁那一段寫的是同一句
struct DayLast: Hashable, Sendable {
    var home: Bool  // 最後一站回住的地方那一段
    var fromAir: Bool
    var toAir: Bool
    var minute: Int  // 從那天 0 點起第幾分鐘，過了半夜會超過 1440
    var text: String
}

/// 這天每一段搭地鐵的末班，今日頁挑來用（Hints.swift 的 nightHint）。班表還沒讀好、不搭地鐵是空的
func dayLasts(_ t: Trip, _ base: Settings, _ day: Int) -> [DayLast] {
    let legs: [Leg?] = dayLegs(t, base, day)
    var out: [DayLast] = []
    for (i, l) in legs.enumerated() {
        let home: Bool = i == legs.count - 1
        guard let r = l?.sub, let last = r.last, let text = subwayLastText(r, home: home) else { continue }
        out.append(
            DayLast(home: home, fromAir: subwayFromAir(r), toAir: subwayToAir(r), minute: last.minute, text: text))
    }
    return out
}

/// 這一站的路線在哪一站下車。不在這趟裡、不搭地鐵、班表還沒讀好是 nil
func arriveStation(_ t: Trip, _ base: Settings, _ stopId: String) -> SubwayStop? {
    guard let x = findItem(t, stopId) else { return nil }
    let all: [Found] = dayStops(t, x.s.day)
    guard let at = all.firstIndex(where: { (f: Found) -> Bool in f.it.id == stopId }) else { return nil }
    let legs: [Leg?] = dayLegs(t, base, x.s.day)
    guard at < legs.count, let r = legs[at]?.sub else { return nil }
    return r.legs.last?.to
}
