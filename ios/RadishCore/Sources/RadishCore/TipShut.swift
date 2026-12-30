// 站上的須知寫了星期幾休（「通常週一休」），自己移站時拿來提醒。2026-12-30 客群模擬第三輪 4-高松直島 卡點 1：
// AI 排整趟時照公休排好了，使用者自己把兩天對調，app 沒有再講，照著走會撲空。
// 須知是 AI 寫的、沒核對過，所以只提醒、不擋，句子裡寫明是估的。看不出星期幾的（「每月第三個週一」「不定休」）不講。
// 資料包查得到的公休走原本那一套（closedOnTripDay），這裡不管。
import Foundation

private let TIP_WEEK: String = "(?:週|周|星期|禮拜)"
private let TIP_DAY: String = "[一二三四五六日天]"
/// 「週一休」「星期一、二公休」「禮拜二通常休館」。前面是「第三個」「隔」的不算，那種不是每個星期都休
private let TIP_SHUT_RULE: String =
    "(?<!第.)(?<!第.個)(?<!隔)\(TIP_WEEK)(\(TIP_DAY)(?:[、和及與,，/]\(TIP_WEEK)?\(TIP_DAY))*)"
    + "(?:通常|固定|多半|都|是)?(?:公休|定休|店休|休館|休息|休|不開|沒開|不營業)"

/// 這段字寫星期幾休：回「日一二三四五六」裡的字。看不出來回空的
func tipShutDays(_ text: String) -> Set<Character> {
    var out: Set<Character> = []
    guard let rx = try? NSRegularExpression(pattern: TIP_SHUT_RULE, options: []) else { return out }
    let full: NSRange = NSRange(text.startIndex..<text.endIndex, in: text)
    for m in rx.matches(in: text, options: [], range: full) {
        guard m.numberOfRanges > 1, let r = Range(m.range(at: 1), in: text) else { continue }
        for ch in text[r] {
            if ch == "天" {
                out.insert("日")
            } else if "一二三四五六日".contains(ch) {
                out.insert(ch)
            }
        }
    }
    return out
}

/// 把這一站放到第 day 天，須知寫那天星期幾休：回提醒那一句。這趟還沒選日期、須知看不出來，回 nil
func tipShutLine(_ trip: Trip, _ it: Stop, _ day: Int) -> String? {
    if trip.start.isEmpty || day < 1 || day > trip.days { return nil }
    let week: String = weekday(addDays(trip.start, day - 1))
    guard let mark = week.first, week.count == 1 else { return nil }
    let texts: [String] = [it.tip, it.aiTip].compactMap { (s: String?) -> String? in s }
    let hit: Bool = texts.contains { (s: String) -> Bool in tipShutDays(s).contains(mark) }
    if !hit { return nil }
    return "須知寫週\(week)休（估的，沒核對過），第 \(day) 天剛好是週\(week)。去之前查一下。"
}
