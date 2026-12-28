// AI 排整趟時寫的「從上一站怎麼來」（Stop.go）什麼時候還能給人看、畫面上怎麼寫（2026-12-25）。
// 那句是照 AI 排的順序寫的：使用者之後搬了站、拿掉前一站，它就過期了。
// 排好的時候記下它是從哪一站過來的（Stop.goFrom，WholePlanCheck.swift），前一站還是那一站才顯示；
// 不是了就照舊用手機算的那一段。
// 手機算的寫「（估）」，AI 寫的一律寫「（AI 估）」，看得出是誰估的。
// 純函式，不連網。
import Foundation

/// goFrom 的值：這一站是那天第一站，AI 寫的是從住的地方過來
let WHOLE_GO_HOME: String = "@home"

/// AI 估的那一句後面掛的字
let WHOLE_GO_MARK: String = "（AI 估）"

/// 這一站現在還能顯示的「從上一站怎麼來」。prev 是它現在前面那一站的代號，那天第一站給 nil。
/// 沒有那一句、沒記是從哪一站寫的（舊資料）、前一站換了，都回 nil
func stopGoNow(_ stop: Stop, prev: String?) -> String? {
    guard let go = stop.go, let from = stop.goFrom else { return nil }
    let text: String = go.trimmingCharacters(in: .whitespacesAndNewlines)
    if text.isEmpty { return nil }
    return from == (prev ?? WHOLE_GO_HOME) ? text : nil
}

/// 清單上站和站之間那一列要寫的字。lead 是手機本來會放在前面的（「從住的地方・」），AI 那句自己講了從哪裡就不再放。
/// AI 寫的「（估）」都拿掉，最後統一掛「（AI 估）」
func goLegText(_ go: String, lead: String = "") -> String {
    var text: String = go.trimmingCharacters(in: .whitespacesAndNewlines)
    for mark in ["（估）", "(估)", "（估計）", "(估計)"] {
        text = text.replacingOccurrences(of: mark, with: "")
    }
    text = text.trimmingCharacters(in: .whitespacesAndNewlines)
    while let last = text.last, "，,、。・".contains(last) {
        text.removeLast()
    }
    let head: String = text.hasPrefix("從") ? "" : lead
    return head + text + WHOLE_GO_MARK
}

/// AI 那句裡寫了幾分鐘：「地鐵 20 分鐘（估）」是 20，「1 小時 10 分」是 70，「搭地鐵 15 分，再走 5 分」是 20。
/// 「10 到 15 分鐘」這種只認後面那個數字。讀不出來回 nil，那一段的時間就照手機算的
func goMinutes(_ go: String) -> Int? {
    let chars: [Character] = Array(go)
    var total: Int = 0
    var found: Bool = false
    var i: Int = 0
    while i < chars.count {
        guard chars[i].isASCII, let first = chars[i].wholeNumberValue else {
            i += 1
            continue
        }
        var value: Int = first
        i += 1
        // 太長的數字不是分鐘，不往下加，免得溢位
        while i < chars.count, chars[i].isASCII, let digit = chars[i].wholeNumberValue {
            if value < 10000 { value = value * 10 + digit }
            i += 1
        }
        // 「1.5 小時」這種帶小數的不猜，整句當成讀不出來
        if i + 1 < chars.count, chars[i] == ".", chars[i + 1].isASCII, chars[i + 1].wholeNumberValue != nil {
            return nil
        }
        var at: Int = i
        while at < chars.count, chars[at] == " " || chars[at] == "\u{00A0}" { at += 1 }
        if at + 1 < chars.count, chars[at] == "小", chars[at + 1] == "時" {
            total += value * 60
            found = true
        } else if at < chars.count, chars[at] == "分" {
            total += value
            found = true
        }
    }
    return found && total > 0 ? total : nil
}

/// 那一列前面的小圖示要照哪一種交通。看 AI 那句裡最先寫到的是哪一種，回的字給 legSymbol 認；都沒寫到回空的
func goMode(_ go: String) -> String {
    let kinds: [(word: String, mode: String)] = [
        (word: "開車", mode: LEG_DRIVE), (word: "自駕", mode: LEG_DRIVE),
        (word: "走", mode: "走路"), (word: "步行", mode: "走路"), (word: "計程車", mode: "計程車"),
        (word: "火車", mode: "火車"), (word: "地鐵", mode: "地鐵"), (word: "捷運", mode: "地鐵"),
        (word: "電車", mode: "地鐵"), (word: "公車", mode: "公車"), (word: "巴士", mode: "公車"),
    ]
    var best: (at: Int, mode: String)? = nil
    for kind in kinds {
        guard let r = go.range(of: kind.word) else { continue }
        let at: Int = go.distance(from: go.startIndex, to: r.lowerBound)
        if let now = best, now.at <= at { continue }
        best = (at: at, mode: kind.mode)
    }
    return best?.mode ?? ""
}

/* ---------- 一天的每一段（清單、地圖、改路線、問 AI 都從這裡拿） ---------- */

/// 給人看的一段路。AI 估的還算數就用它的，不然照手機算的
struct RoadLeg {
    /// AI 寫的那一句，還算數才有
    var go: String? = nil
    /// 手機算的。首爾的地鐵照班表
    var leg: Leg? = nil

    /// 這一段幾分鐘。AI 那句讀不出幾分鐘的照手機算的；都沒有是不知道多遠
    var min: Int? {
        return go.flatMap { (text: String) -> Int? in goMinutes(text) } ?? leg?.min
    }
}

/// 自己開車的那趟不會搭的。AI 是排好之後才改成自己開車的，它原本寫的這幾種就不算數
private let RIDE_MODES: Set<String> = ["地鐵", "公車", "火車", "計程車"]

/// 這一天每一段，長度跟 dayLegs 一樣。不知道住哪的時候頭尾兩段是空的，AI 寫的從旅館過來也不拿
func roadLegs(_ t: Trip, _ base: Settings, _ day: Int) -> [RoadLeg] {
    let stops: [Found] = dayStops(t, day)
    let knowsHome: Bool = homeSpotAt(tripSettings(base, t.tweaks), t, day, .start) != nil
    var out: [RoadLeg] = []
    for (i, l) in dayLegs(t, base, day).enumerated() {
        var one: RoadLeg = RoadLeg(go: nil, leg: l)
        // 最後一段是回住的地方，AI 沒有寫那一段
        if i < stops.count && (i > 0 || knowsHome) {
            one.go = stopGoNow(stops[i].it, prev: i > 0 ? stops[i - 1].it.id : nil)
            if t.drive == true, let go = one.go, RIDE_MODES.contains(goMode(go)) { one.go = nil }
        }
        out.append(one)
    }
    return out
}

/// 路上一共幾分鐘，只加知道的那幾段
func roadTotal(_ roads: [RoadLeg]) -> Int {
    return roads.reduce(0) { (sum: Int, r: RoadLeg) -> Int in sum + (r.min ?? 0) }
}
