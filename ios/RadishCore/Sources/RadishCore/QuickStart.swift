// 今天就出發的短流程（2026-12-30）：只問去哪、住哪、幾點到、去幾天，其他先用這裡的預設，排好再到「這趟的設定」改。
// 這裡只有換算和預設值，純函式，不碰畫面。畫面在 Screens/StartQuick.swift，開一趟那條路在 Screens/StartTrip.swift。
// SwiftUI 版才有，mobile/ 沒有對應的 TS。
import Foundation

/// 「幾點到」選了哪一顆。後面四顆跟三步的「第一天幾點到」是同一組，多一顆已經到了
enum QuickArrive: String, CaseIterable, Sendable {
    /// 已經到了：照現在幾點算今天還剩哪幾段
    case here
    /// 一早就到：上午也排
    case early
    /// 中午前：從下午開始排
    case am
    /// 下午：只排晚上
    case pm
    /// 晚上：今天不排
    case eve
}

/// 換算出來、存進這趟的「第一天幾點到」
struct QuickEnds: Equatable, Sendable {
    var arrive: Part
    var early: Bool
}

/// 沒問的先當最後一天下午走（跟三步先幫忙選的一樣）
let QUICK_LEAVE: Part = Part.pm
/// 只有一天的行程沒問幾點走：先當晚上走，白天排得到站（下午走的話到的那天就整天在路上）
func quickLeave(days: Int?) -> Part {
    return days == 1 ? Part.eve : QUICK_LEAVE
}

/// 沒問的先當兩個人（跟三步先幫忙選的一樣）
let QUICK_PEOPLE: Int = 2
/// 幾點以後今天就不排站了：這時候才開始排，晚上那一段也走不完
let QUICK_LATE: Int = 21
/// 去幾天，膠囊放到幾天；再多的按「更多」用加減的
let QUICK_DAYS_CHIPS: Int = 5

/// 到的那天是哪一天。已經到了的人，凌晨四點前還算前一晚（跟 phaseNow 同一條：nightDay）；
/// 還沒到的人講的是接下來這一天，半夜在機場等一早的飛機，到的那天就是手機上的今天（phaseNow 會當成出發日凌晨、還沒出發）
func quickStartDay(_ today: String, hour: Int, pick: QuickArrive) -> String {
    return pick == .here ? nightDay(today, hour: hour) : today
}

/// 照到的那天算，現在是幾點。已經到了的人凌晨四點前接著前一晚數（凌晨 1 點是 25，跟 chatClock 一樣）
func quickDayHour(_ pick: QuickArrive, hour: Int) -> Int {
    return pick == .here && hour < LAST_NIGHT_UNTIL ? hour + 24 : hour
}

/// 選的那一顆換成「第一天幾點到」。hour 是手機現在幾點（0 到 23）。
/// 已經到了：中午前算一早就到（上午下午晚上都排）、下午六點前算中午前到（下午晚上）、之後算下午到（只有晚上）。
/// 不管選哪一顆，過了 QUICK_LATE 點今天都不排，算晚上到
func quickEnds(_ pick: QuickArrive, hour: Int) -> QuickEnds {
    let at: Int = quickDayHour(pick, hour: hour)
    if at >= QUICK_LATE { return QuickEnds(arrive: .eve, early: false) }
    switch pick {
    case .here:
        if at < 12 { return QuickEnds(arrive: .am, early: true) }
        if at < 18 { return QuickEnds(arrive: .am, early: false) }
        return QuickEnds(arrive: .pm, early: false)
    case .early: return QuickEnds(arrive: .am, early: true)
    case .am: return QuickEnds(arrive: .am, early: false)
    case .pm: return QuickEnds(arrive: .pm, early: false)
    case .eve: return QuickEnds(arrive: .eve, early: false)
    }
}

/// 今天還排得到站的時段：到了之後不在路上的（endsOpenParts），再拿掉現在已經過了的。
/// days 是去幾天：只有一天的當天就要走，晚上不排
func quickTodayParts(_ pick: QuickArrive, hour: Int, days: Int = 2) -> [Part] {
    let ends: QuickEnds = quickEnds(pick, hour: hour)
    let open: [Part] = endsOpenParts(max(1, days), ends.arrive, quickLeave(days: days), 1, early: ends.early)
    let nowAt: Int = PARTS.firstIndex(of: partAt(quickDayHour(pick, hour: hour))) ?? 0
    return open.filter { (p: Part) -> Bool in (PARTS.firstIndex(of: p) ?? 0) >= nowAt }
}

/// 「幾點到」下面那一行：今天從哪一段開始排，或今天不排站。照實寫，不講成今天也有排
func quickTodayNote(_ pick: QuickArrive, hour: Int, days: Int = 2) -> String {
    guard let first = quickTodayParts(pick, hour: hour, days: days).first else {
        // 只有一天的行程沒有明天
        if days == 1 { return "今天排不到站了。" }
        // 已經到了、過了半夜：「今天」「明天」會聽不懂是哪一天
        if pick == .here && hour < LAST_NIGHT_UNTIL { return "已經過半夜了，先不排站，天亮後開始排。" }
        return "今天不排站，明天開始排。"
    }
    if first == .eve { return "今天只排晚上。" }
    return "今天從\(PART[need: first])開始排。"
}

/// 短流程還沒選的。順序照畫面上由上到下
func quickMissing(city: Bool, arrive: QuickArrive?, days: Int?) -> [String] {
    var out: [String] = []
    if !city { out.append("去哪") }
    if arrive == nil { out.append("幾點到") }
    if (days ?? 0) == 0 { out.append("去幾天") }
    return out
}
