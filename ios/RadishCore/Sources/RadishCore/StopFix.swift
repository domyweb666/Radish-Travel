// 下一站出狀況時，手機算好的修法（改版研究 2026-11-28 第 4 項、R05；多米 2026-12-09 決定 1：算得出來，修法當主鈕），
// 和「這站不去」兩處（這趟的下一站卡、一站頁右上）共用的那一步（決定 7：字和行為統一）。
// SwiftUI 版才有，mobile/ 沒有對應的。
import Foundation

/// 算好的修法：把這一站移到哪一天的哪個時段。按下去走 moveItem，能復原
struct StopFix: Equatable, Sendable {
    let day: Int
    let part: Part
    /// 那個時段本來空著。false 是已經有一站、還放得下
    let empty: Bool
    /// 按鈕上的字：「移到今天晚上」
    let title: String
    /// 為什麼可行：「晚上有開，今天晚上還空著」
    let why: String
}

/// 「今天」「明天」「第 3 天」。不在旅途中一律寫第幾天
func fixDayWord(_ day: Int, _ now: TripNow?) -> String {
    if let n = now {
        if day == n.day { return "今天" }
        if day == n.day + 1 { return "明天" }
    }
    return "第 \(day) 天"
}

private func fixPartIndex(_ p: Part) -> Int {
    return PARTS.firstIndex(of: p) ?? 0
}

/// 這一站排的那天不開、或排的時段不開時，從它那天起往後找第一個能放的時段：
/// 那站那天有開、那個時段也有開；時段空著或只有一站（兩個主要景點不擠同一個時段），而且移過去那天主要景點不超過 2 個。
/// 主要景點先找別天，都放不下才放最後一天（那天要走，排行程時也只排小地方），理由多講一句比較趕。
/// 已經過了的時段（now 有給）、在路上的時段、它現在在的那一格不算。那天整天不開的，同一天的其他時段也不算。
/// 沒出狀況、去過了、鎖住了、天天不開（歇業）、找不到，都是 nil。只算，不改行程
func stopFix(
    _ t: Trip, _ id: String, _ now: TripNow?,
    closed: ClosedCheck = closedByFacts, parts: PartCheck = partClosedByFacts
) -> StopFix? {
    if t.start.isEmpty { return nil }
    guard let x = findItem(t, id), x.it.status == .kept, !stopLocked(x.it) else { return nil }
    let dayShut: Bool = closedOnTripDay(t.start, x.s.day, id, closed) != nil
    let partShut: Bool = !dayShut && closedAtTripPart(t.start, x.s.day, x.s.part, id, parts) != nil
    if !dayShut && !partShut { return nil }
    // 主要景點換到最後一天的排到最後才看。本來就在最後一天的不算換過去
    let rushed: (Int) -> Bool = { (day: Int) -> Bool in
        return isBig(x.it) && day == t.days && day != x.s.day
    }
    // 照天、照上午下午晚上排，先找得到的先用
    let order: [Int] = t.slots.indices.sorted { (a: Int, b: Int) -> Bool in
        let sa: Slot = t.slots[a]
        let sb: Slot = t.slots[b]
        if rushed(sa.day) != rushed(sb.day) { return rushed(sb.day) }
        if sa.day != sb.day { return sa.day < sb.day }
        return fixPartIndex(sa.part) < fixPartIndex(sb.part)
    }
    for si in order {
        let s: Slot = t.slots[si]
        if si == x.si || s.off == true { continue }
        if s.day < x.s.day { continue }
        if dayShut && s.day == x.s.day { continue }
        if slotPast(now, s.day, s.part) { continue }
        if closedOnTripDay(t.start, s.day, id, closed) != nil { continue }
        if closedAtTripPart(t.start, s.day, s.part, id, parts) != nil { continue }
        let empty: Bool = s.items.isEmpty
        if s.items.count >= 2 { continue }
        // 半天裝不下兩個主要景點：樂天世界要玩 5 小時，同一個上午再去景福宮就太趕
        if isBig(x.it) && s.items.contains(where: { (o: Stop) -> Bool in isBig(o) }) { continue }
        // 自己加的站不算主要景點（isBig），跟 bigCount 同一個算法
        let adds: Int = isBig(x.it) && s.day != x.s.day ? 1 : 0
        if bigCount(t, s.day) + adds > 2 { continue }
        let p: String = PART[need: s.part]
        let dw: String = fixDayWord(s.day, now)
        let room: String = empty ? "還空著" : "還放得下"
        var why: String
        if dayShut {
            why = "\(dw)有開，\(p)\(room)"
        } else if s.day == x.s.day {
            why = "\(p)有開，\(dw)\(p)\(room)"
        } else {
            why = "\(dw)\(p)有開，\(room)"
        }
        if rushed(s.day) { why += "，但那天是最後一天，時間比較趕" }
        return StopFix(day: s.day, part: s.part, empty: empty, title: "移到\(dw)\(p)", why: why)
    }
    return nil
}

/// 「這站不去」：下一站卡和一站頁按的是同一步。choice 是 nil 只放到下次再來（整站留著，之後排得回來）；
/// 有給就拿掉，順便記成以後不排。回提示條那一句；找不到那一站是 nil。呼叫端用 act(undoable: true) 包起來
func dropStop(_ d: inout AppState, _ id: String, _ choice: LearnChoice?) -> String? {
    guard var trip = d.trip, let x = findItem(trip, id) else { return nil }
    let name: String = x.it.n
    guard let choice else {
        var seeds: [Seed] = d.seeds
        _ = seedOut(&trip, &seeds, id, "你說這次不去")
        d.trip = trip
        d.seeds = seeds
        return "「\(name)」放到下次再來了。"
    }
    trip.slots[x.si].items.remove(at: x.ii)
    if trip.slots[x.si].items.isEmpty {
        trip.slots[x.si].leftEmpty()
    }
    d.trip = trip
    var settings: Settings = d.settings
    _ = learn(&settings, choice, "\(tripTitle(trip))：你拿掉了\(name)")
    d.settings = settings
    let tail: String = choice.kind == .place ? "" : "這趟已經排的其他站沒動。"
    return "「\(name)」拿掉了。以後\(learnedText(choice))，在「平常的我」可以拿掉這一條。\(tail)"
}
