// 這趟頁、今日下一站卡、這一天的路線共用的幾句字：幾站是 AI 加的、營業時間核對了沒、路上大約幾分鐘、當地名要不要寫。
// 純函式，畫面只管擺。SwiftUI 版才有，mobile/ 沒有對應的 TS。
import Foundation

/* ---------- 幾站是 AI 加的、幾站沒核對 ---------- */

/// 這趟裡 AI 加的站，跟站上的小標（aiTag）同一個算法
func aiStops(_ trip: Trip) -> [Found] {
    return allItems(trip).filter { (x: Found) -> Bool in aiTag(x.it) != nil }
}

/// 這趟還沒去的站裡，沒核對的那幾站：沒有資料的、沒查到的。二手資料算核對過，自己加的不算
func uncheckedStops(_ trip: Trip) -> [Found] {
    var out: [Found] = []
    for x in allItems(trip) {
        if x.it.mine == true || x.it.status == .pulled { continue }
        let status: FactStatus = factOf(x.it.id)?.status ?? FactStatus.none
        if status == FactStatus.none { out.append(x) }
    }
    return out
}

/// 這趟最下面那行小字：幾站是 AI 加的、幾站的營業時間還沒核對（須知另外算，在按天的須知下面）。
/// 兩個講的是同一批站就合成一句。只有一站就寫出第幾天的哪一站。兩樣都沒有是 nil
func uncheckedLine(_ trip: Trip) -> String? {
    let ai: [Found] = aiStops(trip)
    let open: [Found] = uncheckedStops(trip)
    func who(_ list: [Found]) -> String {
        if list.count == 1, let one = list.first { return "第 \(one.s.day) 天「\(one.it.n)」" }
        return "這趟有 \(list.count) 站"
    }
    if ai.isEmpty && open.isEmpty { return nil }
    if ai.isEmpty { return "\(who(open))的營業時間還沒核對，要自己查。" }
    if open.isEmpty { return "\(who(ai))是 AI 加的。" }
    let aiIds: Set<String> = Set<String>(ai.map { (x: Found) -> String in x.it.id })
    let openIds: Set<String> = Set<String>(open.map { (x: Found) -> String in x.it.id })
    if aiIds == openIds { return "\(who(ai))是 AI 加的，營業時間還沒核對，要自己查。" }
    let rest: String = open.count == 1 ? who(open) : "\(open.count) 站"
    return "\(who(ai))是 AI 加的。\(rest)的營業時間還沒核對，要自己查。"
}

/// 下一站卡最上面那行的後半：哪一帶，AI 加的再接小標。ai 是站上那個小標（vetStopTag），不是 AI 加的給 nil
func stopFromText(_ it: Stop, ai: String?) -> String {
    guard let ai else { return areaOf(it) }
    return it.a == nil ? ai : "\(areaOf(it))・\(ai)"
}
