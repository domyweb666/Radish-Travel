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

/* ---------- 路上大約幾分鐘 ---------- */

/// 沒填住的地方時，清單和地圖都接這一句
let STAY_MISSING_NOTE: String = "還沒填住的地方，來回沒算"

/// 中途換過住處、只有一間還沒填的那天接這一句
let STAY_HALF_NOTE: String = "有一間住的地方還沒填，那一段沒算"

/// 還沒填住的地方。填了但查不到位置的不算（那個講距離不明）；首爾一定知道住哪一帶
func stayMissing(_ t: Trip) -> Bool {
    let named: Bool = !(t.stayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    return !t.hasPack && t.staySpot == nil && !named
}

/// 只有一天、沒寫住哪的行程：當天來回本來就不住，不叫他填住處、不提退房（2026-12-30，客群模擬第三輪）
func oneDayNoStay(_ t: Trip) -> Bool {
    let named: Bool = !(t.stayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    return t.days == 1 && t.staySpot == nil && !named
}

/// 這一天清單最下面那一行：幾站、路上大約多久（估）。legs 是算進來的有幾段，unknown 是其中算不出來的。
/// 每一段都算不出就不寫分鐘。noStay 是還沒填住的地方，頭尾兩段沒算在 legs 裡，後面講清楚。沒有站是 nil
/// half 是換過住處、頭尾只有一頭還沒填。quiet 是當天來回、沒寫住哪（oneDayNoStay）：頭尾照樣不算，但不講還沒填
func dayTotalText(
    stops: Int, legs: Int, total: Int, unknown: Int, noStay: Bool, half: Bool = false, quiet: Bool = false
) -> String? {
    if stops == 0 { return nil }
    let tail: String = quiet ? "" : noStay ? "。" + STAY_MISSING_NOTE : half ? "。" + STAY_HALF_NOTE : ""
    if legs == 0 { return "\(stops) 站" + tail }
    if unknown >= legs { return "\(stops) 站・路上多遠都不知道，到時查地圖" + tail }
    let known: String = "\(stops) 站・路上大約 \(total) 分鐘（估）"
    if unknown > 0 { return "\(known)，有 \(unknown) 段不知道多遠" + tail }
    return known + tail
}

/// 這一天的路線下緣那一行。legs 是 roadLegs 的整份（頭尾是從住的地方出發和回去）；
/// noStay 就不算頭尾兩段，講還沒填。其他算不出來的寫有幾段距離不明
func routeTotalText(_ legs: [RoadLeg], pack: Bool, noStay: Bool) -> String {
    return routeTotal(legs, pack: pack, noStart: noStay, noEnd: noStay)
}

/// 同一句，頭尾分開看（中途換過住處的，可能只有一頭還沒填）。
/// quiet 是當天來回、沒寫住哪（oneDayNoStay）：不講還沒填；沒有路要算時是空字串，畫面不要放這一行
func routeTotalText(_ legs: [RoadLeg], pack: Bool, ends: DayEnds, quiet: Bool = false) -> String {
    return routeTotal(legs, pack: pack, noStart: ends.startMissing, noEnd: ends.endMissing, quiet: quiet)
}

private func routeTotal(_ legs: [RoadLeg], pack: Bool, noStart: Bool, noEnd: Bool, quiet: Bool = false) -> String {
    let shown: [RoadLeg] = Array(legs.dropFirst(noStart ? 1 : 0).dropLast(noEnd ? 1 : 0))
    let note: String = noStart && noEnd ? STAY_MISSING_NOTE : STAY_HALF_NOTE
    let gap: Bool = (noStart || noEnd) && !quiet
    if (noStart || noEnd) && shown.isEmpty { return quiet ? "" : note }
    let tail: String = gap ? "。" + note : ""
    let known: [Int] = shown.compactMap { (r: RoadLeg) -> Int? in r.min }
    let unknown: Int = shown.count - known.count
    // 一段都算不出來（別的城市、位置都查不到）：不寫成 0 分鐘
    if !pack && known.isEmpty { return "路上多遠還不知道，到時查地圖" + tail }
    let total: Int = known.reduce(0, +)
    var out: String = "\(shown.count) 段・路上大約 \(total) 分鐘（估）"
    if unknown > 0 { out += "。有 \(unknown) 段距離不明，沒算進去" }
    return out + tail
}

/* ---------- 當地名 ---------- */

/// 站名下面要不要再寫當地名：沒有、或去掉空白不分大小寫後跟站名一樣，就是 nil（日本的地名常常一樣）
func otherName(_ local: String?, than name: String) -> String? {
    guard let local else { return nil }
    func key(_ s: String) -> String {
        return s.components(separatedBy: .whitespacesAndNewlines).joined().lowercased()
    }
    let mine: String = key(local)
    return mine.isEmpty || mine == key(name) ? nil : local
}
