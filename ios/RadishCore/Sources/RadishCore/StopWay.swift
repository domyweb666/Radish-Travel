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
let GUESSED_DAY_TIP: String = "還沒選哪天出發，先照平日算。"

private func stopWay(_ from: String, _ l: Leg, home: Bool, late: Bool) -> StopWay {
    let line: String = from + "・" + legBrief(l)
    guard let r = l.sub else { return StopWay(home: home, line: line, tips: [], steps: []) }
    var tips: [String] = []
    if late, let last = subwayLastText(r, home: home) { tips.append(last) }
    if subwayAirport(r) { tips.append(AIRPORT_WAY_TIP) }
    var steps: [String] = subwaySteps(r)
    if r.dayGuessed { steps.append(GUESSED_DAY_TIP) }
    return StopWay(home: home, line: line, tips: tips, steps: steps)
}

/// 這一站的一段或兩段。這一站沒有位置（自己加的、還沒查它在哪）、不在那一天裡，是空的
func stopWays(_ t: Trip, _ base: Settings, _ found: Found) -> [StopWay] {
    if found.it.lat == nil || found.it.lng == nil { return [] }
    let stopId: String = found.it.id
    let all: [Found] = dayStops(t, found.s.day)
    guard let at = all.firstIndex(where: { (x: Found) -> Bool in x.it.id == stopId }) else { return [] }
    let legs: [Leg?] = dayLegs(t, base, found.s.day)
    let from: String = at == 0 ? "住的地方" : all[at - 1].it.n
    var out: [StopWay] = []
    if at < legs.count, let l = legs[at] {
        out.append(stopWay("從" + from, l, home: false, late: found.s.part == .eve))
    } else {
        out.append(StopWay(home: false, line: "從\(from)過去不知道多遠，到時候查地圖", tips: [], steps: []))
    }
    if at == all.count - 1, at + 1 < legs.count, let back = legs[at + 1], back.sub != nil {
        out.append(stopWay("回住的地方", back, home: true, late: true))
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
