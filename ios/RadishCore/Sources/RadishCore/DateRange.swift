// 開一趟、行程設定的月曆選區間（QC-0013 #104）：第一下點抵達當地那天，第二下點回來那天。
// 晚上飛、隔天才到的，點落地那天（2026-12-29，原本叫出發日，整趟會早一天）。
// 同一天點兩次就是只有一天的行程：轉機、當天來回（2026-12-30，客群模擬第三輪）。
// 資料還是存那一天＋天數（TripDraft 的 start、days），這裡只管點了一下之後這兩個值變成什麼。
// SwiftUI 版才有，mobile/ 是「去幾天」那排按鈕，沒有對應的。
import Foundation

/// 一趟最少、最多幾天。2026-12-30 起最少 1 天：轉機、當天來回也開得了
let TRIP_DAYS_FLOOR: Int = 1
let TRIP_DAYS_MAX: Int = 14

/// 月曆現在在等哪一下
enum RangeStep: Equatable, Sendable {
    /// 下一下是到的那天（還沒選，或兩端都選好了，再點就重選）
    case start
    /// 到的那天選了，下一下是回來那天
    case end
}

/// 月曆點了一下之後的到的那天和天數。note 是這一下沒照點的改時要講的那句，照點的改了就是 nil
struct RangePick: Equatable, Sendable {
    var start: String?
    var days: Int?
    var note: String?
}

func rangeStep(_ start: String?, _ days: Int?) -> RangeStep {
    guard let s = start, !s.isEmpty else { return .start }
    return (days ?? 0) == 0 ? .end : .start
}

/// 回來那天：到的那天加天數減一。還沒選好是 nil
func rangeEnd(_ start: String?, _ days: Int?) -> String? {
    guard let s = start, !s.isEmpty, let n = days, n > 0 else { return nil }
    return addDays(s, n - 1)
}

/// 到的那天選了、在等回來那天時，回來那天最早和最晚可以點哪天
func rangeReach(_ start: String) -> ClosedRange<String> {
    return addDays(start, TRIP_DAYS_FLOOR - 1)...addDays(start, TRIP_DAYS_MAX - 1)
}

/// 點了 tapped 這天：
/// - 還沒選到的那天，或兩端都選好了：這天當到的那天，回來那天清掉重選
/// - 在等回來那天：比到的那天早的當新的到的那天；太遠的不收，講原因；其他的就是回來那天。
///   再點一次到的那天就是當天來回，共 1 天
func pickRange(_ start: String?, _ days: Int?, tapped: String) -> RangePick {
    guard rangeStep(start, days) == .end, let s = start else {
        return RangePick(start: tapped, days: nil, note: nil)
    }
    if tapped < s {
        return RangePick(start: tapped, days: nil, note: nil)
    }
    let span: Int = diffDays(s, tapped) + 1
    if span < TRIP_DAYS_FLOOR {
        let first: String = fmtDay(addDays(s, TRIP_DAYS_FLOOR - 1))
        return RangePick(start: s, days: nil, note: "最少去 \(TRIP_DAYS_FLOOR) 天，回來那天最早是 \(first)。")
    }
    if span > TRIP_DAYS_MAX {
        let last: String = fmtDay(addDays(s, TRIP_DAYS_MAX - 1))
        let next: String = fmtDay(addDays(s, TRIP_DAYS_MAX))
        let most: String = "一趟最多 \(TRIP_DAYS_MAX) 天，回來那天最晚是 \(last)。"
        return RangePick(start: s, days: nil, note: most + "更久的可以分兩趟，下一趟從 \(next)接著開。")
    }
    return RangePick(start: s, days: span, note: nil)
}

/// 月曆上面那一行：「12/1（二）到・12/8（二）回來・共 8 天」。只有一天的是「12/1（二）當天來回・共 1 天」
func rangeLine(_ start: String?, _ days: Int?) -> String {
    guard let s = start, !s.isEmpty else { return "點到的那天" }
    guard let end = rangeEnd(s, days), let n = days else {
        return "\(fmtDay(s))到・再點回來那天"
    }
    if n == 1 { return "\(fmtDay(s))當天來回・共 1 天" }
    return "\(fmtDay(s))到・\(fmtDay(end))回來・共 \(n) 天"
}

/// 月曆上面那一行下面的小字：第一下點哪一天，當天來回怎麼點
let RANGE_LAND_NOTE: String = "晚上飛、隔天才到的，點落地那天。當天來回的，同一天點兩下。"
