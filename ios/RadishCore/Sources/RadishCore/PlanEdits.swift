// 改行程的半頁（行程設定、移到別的時段、附近、更多）用的規則：改到離時間只動頭尾兩天、兩站對調、
// 整天對調列哪幾天、順路清單排進某一天、附近可以排進哪幾個時段、移過去從哪一站過去、排輕一點拿哪一站。
// 2026-12-15 加的（0.9.0 體驗改善的工作包 P3）。純函式，不碰畫面。SwiftUI 版才有，mobile/ 沒有對應的 TS。
// 只用 Plan.swift、Now.swift 裡沒加 private 的函式；到離時間那兩張表在 PlanGenerate.swift 是 private，這裡自己寫一份。
import Foundation

/* ---------- 改到離時間：只動第一天、最後一天 ---------- */

/// 第一天幾點到，剩下哪幾個時段（跟 PlanGenerate.swift 的 arriveParts 同一張表）
private func endsAfterArrive(_ arrive: Part) -> [Part] {
    switch arrive {
    case .am: return [.pm, .eve]
    case .pm: return [.eve]
    case .eve: return []
    }
}

/// 最後一天幾點走，前面還有哪幾個時段（跟 PlanGenerate.swift 的 leaveParts 同一張表）
private func endsBeforeLeave(_ leave: Part) -> [Part] {
    switch leave {
    case .am: return []
    case .pm: return [.am]
    case .eve: return [.am, .pm]
    }
}

/// 一趟 days 天，第 day 天哪幾個時段不在路上。中間的天三個都是。算法跟 generate 一樣
func endsOpenParts(_ days: Int, _ arrive: Part, _ leave: Part, _ day: Int) -> [Part] {
    var parts: [Part] = PARTS
    if day == 1 { parts = endsAfterArrive(arrive) }
    if day == days { parts = endsBeforeLeave(leave) }
    if days == 1 {
        let okParts: [Part] = endsAfterArrive(arrive)
        parts = parts.filter { (p: Part) -> Bool in okParts.contains(p) }
    }
    return parts
}

/// 改到離時間，不整趟重排：只看第一天、最後一天。
/// 新變成在路上的時段關掉，原本排在那裡的站整站放到下次再來，回傳那幾站的名字（照行程順序）；
/// 新多出來的時段打開、先空著。其他天、其他時段的站一站都不動。t.arrive、t.leave 一起改成新的。
/// 不動的兩種：now 有給（旅途中）時已經過了的時段；有拔起來的站的時段（去過的紀錄不能洗掉，人那時候明明在那裡）
@discardableResult
func reslotEnds(
    _ t: inout Trip, _ seeds: inout [Seed], arrive: Part, leave: Part, now: TripNow? = nil
) -> [String] {
    t.arrive = arrive
    t.leave = leave
    var out: [String] = []
    for si in t.slots.indices {
        let s: Slot = t.slots[si]
        if s.day != 1 && s.day != t.days { continue }
        if slotPast(now, s.day, s.part) { continue }
        let open: Bool = endsOpenParts(t.days, arrive, leave, s.day).contains(s.part)
        let wasOpen: Bool = s.off != true
        if open == wasOpen { continue }
        if open {
            t.slots[si].off = nil
            // 沒有資料的城市先空著，不寫留白
            t.slots[si].rest = t.hasPack
            t.slots[si].items = []
            continue
        }
        let visited: Bool = s.items.contains { (it: Stop) -> Bool in it.status == .pulled }
        if visited { continue }
        for it in s.items {
            let seed: Seed = Seed(
                id: newId("s"), n: it.n, a: areaOf(it), why: "到離時間改了，那個時段在路上", stop: it,
                from: SeedFrom(day: s.day, part: s.part), city: t.cityNow.key
            )
            seeds.insert(seed, at: 0)
            out.append(it.n)
        }
        t.slots[si].items = []
        t.slots[si].rest = false
        t.slots[si].off = true
    }
    return out
}

/* ---------- 兩站對調 ---------- */

/// 兩站互換位置（各自到對方那個時段的那個位置）。換好回 nil，不能換回原因。
/// 拔起來的站不換；now 有給（旅途中）時，兩邊的時段有一邊已經過了就不換（跟移站同一句，見 slotPastWhy）
func swapStops(_ t: inout Trip, _ idA: String, _ idB: String, _ now: TripNow? = nil) -> String? {
    guard let a = findItem(t, idA), let b = findItem(t, idB) else { return "找不到那一站" }
    if idA == idB { return nil }
    if a.it.status == .pulled || b.it.status == .pulled { return "去過的站不能對調" }
    if let why = slotPastWhy(now, a.s.day, a.s.part) { return why }
    if let why = slotPastWhy(now, b.s.day, b.s.part) { return why }
    t.slots[a.si].items[a.ii] = b.it
    t.slots[b.si].items[b.ii] = a.it
    return nil
}

/// 這兩站現在能不能對調。只問，不改行程
func canSwapStops(_ t: Trip, _ idA: String, _ idB: String, _ now: TripNow? = nil) -> Bool {
    if idA == idB { return false }
    var copy: Trip = t
    return swapStops(&copy, idA, idB, now) == nil
}

/* ---------- 整天對調 ---------- */

/// 這一天整天都在路上（沒有一個能排的時段）
private func dayAllOff(_ t: Trip, _ day: Int) -> Bool {
    return !PARTS.contains { (p: Part) -> Bool in slotAt(t, day, p) != nil }
}

/// 兩天對得上的時段（兩邊都不在路上）裡，有沒有至少一站。都空著對調了也沒有變
private func daysHaveStops(_ t: Trip, _ a: Int, _ b: Int) -> Bool {
    for p in PARTS {
        guard let ia = slotAt(t, a, p), let ib = slotAt(t, b, p) else { continue }
        if !t.slots[ia].items.isEmpty || !t.slots[ib].items.isEmpty { return true }
    }
    return false
}

/// 第 day 天可以整天跟哪幾天對調。整天在路上的不列；有已經過了的時段、有拔起來的站的不列（dayFrozen，兩邊都查）；
/// 對得上的時段兩邊都空著的也不列。第 day 天自己不能搬就是空的
func swapDayChoices(_ t: Trip, _ day: Int, _ now: TripNow? = nil) -> [Int] {
    if dayAllOff(t, day) || dayFrozen(t, now, day) { return [] }
    var out: [Int] = []
    for d in stride(from: 1, through: t.days, by: 1) where d != day {
        if dayAllOff(t, d) || dayFrozen(t, now, d) { continue }
        if daysHaveStops(t, day, d) { out.append(d) }
    }
    return out
}

/// 整天對調，回提示條那一句。有一天不能搬（dayFrozen）就不動，回原因。
/// 只有一邊有的時段（另一天那時候在路上）不會跟著換，那裡有站就講出來
func swapWholeDays(_ t: inout Trip, _ a: Int, _ b: Int, _ now: TripNow? = nil) -> String {
    for d in [a, b] where dayFrozen(t, now, d) {
        return "第 \(d) 天有已經過了的時段或拔起來的站，不能整天對調"
    }
    var left: [String] = []
    for d in [a, b] {
        let other: Int = d == a ? b : a
        for p in PARTS {
            guard let si = slotAt(t, d, p), slotAt(t, other, p) == nil else { continue }
            if !t.slots[si].items.isEmpty { left.append("第 \(d) 天\(PART[need: p])") }
        }
    }
    if let err = swapDays(&t, a, b) { return err }
    var done: String = "第 \(a) 天跟第 \(b) 天對調了。"
    if !left.isEmpty {
        done += "\(left.joined(separator: "、"))的站留在原地，另一天那個時段在路上。"
    }
    return done
}

/* ---------- 順路清單排進某一天 ---------- */

/// 把順路清單裡的一個名字排進第 day 天（addOwn），同一步從順路清單拿掉。回提示條那一句；
/// 沒有這趟、清單裡沒有這個名字回 nil、什麼都不動。那天排不進去時 addOwn 會排到別天或放到下次再來，話裡會講
func poolToDay(_ d: inout AppState, _ name: String, _ day: Int, _ now: TripNow? = nil) -> String? {
    guard var trip = d.trip, poolHas(trip, name) else { return nil }
    let place: String = name.trimmingCharacters(in: .whitespacesAndNewlines)
    var seeds: [Seed] = d.seeds
    let said: String = addOwn(&trip, &seeds, place, day, now)
    d.trip = trip
    d.seeds = seeds
    removeFromPool(&d, name)
    return said + "，從順路清單拿掉了。"
}

/// 第 day 天還有沒有能排東西的時段（不在路上、還沒過）。順路清單那一列要不要給「排進第 N 天」看這個
func dayHasRoom(_ t: Trip, _ day: Int, _ now: TripNow? = nil) -> Bool {
    return PARTS.contains { (p: Part) -> Bool in
        return slotAt(t, day, p) != nil && !slotPast(now, day, p)
    }
}

/* ---------- 附近：可以排進哪幾個時段 ---------- */

/// 第 day 天可以把 place 排進去的時段，照上午、下午、晚上排：不在路上、還沒過、它那時候有開。
/// 跟 Plan.swift 的 nearbyPart 同一個篩法（那邊從這幾個裡挑一個當預設）
func nearbyParts(
    _ t: Trip, _ day: Int, _ now: TripNow? = nil, place: Place? = nil,
    parts: PartCheck = partClosedByFacts
) -> [Part] {
    return PARTS.filter { (p: Part) -> Bool in
        if slotAt(t, day, p) == nil || slotPast(now, day, p) { return false }
        guard let x = place else { return true }
        return closedAtTripPart(t.start, day, p, x.id, parts) == nil
    }
}

/* ---------- 移到別的時段：從哪裡過去 ---------- */

/// 移過去之後，是從哪裡過去的（估）。name 是前一站的名字或「住的地方（明洞）」；leg 算不出來（有一邊沒有位置）是 nil
struct MoveFrom: Equatable, Sendable {
    var name: String
    var leg: Leg?
}

/// 把 id 那一站移到第 day 天的 part 之後，它前面是誰：那一天排到那個時段為止的最後一站（它自己不算，移站是接在那個時段最後面）；
/// 前面沒有站就是住的地方。怎麼去照 tripLeg()，走路上限照這趟實際拿來排的偏好
func moveFrom(_ t: Trip, _ base: Settings, _ id: String, _ day: Int, _ part: Part) -> MoveFrom {
    let st: Settings = tripSettings(base, t.tweaks)
    let home: String = homeName(st, t)
    guard let me = findItem(t, id) else { return MoveFrom(name: home, leg: nil) }
    let toIndex: Int = PARTS.firstIndex(of: part) ?? 0
    var prev: Stop? = nil
    for x in dayStops(t, day) where x.it.id != id {
        let at: Int = PARTS.firstIndex(of: x.s.part) ?? 0
        if at <= toIndex { prev = x.it }
    }
    if let p = prev {
        return MoveFrom(name: p.n, leg: tripLeg(t, st, day, part, GeoPt(p), GeoPt(me.it)))
    }
    return MoveFrom(name: home, leg: tripLeg(t, st, day, part, homePt(st, t), GeoPt(me.it)))
}

/// 「從北村韓屋村過去・走路約 12 分鐘（估）」。算不出來就講距離不明
func moveFromText(_ f: MoveFrom) -> String {
    guard let l = f.leg else { return "從\(f.name)過去・距離不明，到時候查地圖" }
    if l.mode == "就在旁邊" { return "從\(f.name)過去・就在旁邊（估）" }
    return "從\(f.name)過去・\(l.mode)約 \(l.min) 分鐘（估）"
}

/* ---------- 今天排輕一點：拿哪一站 ---------- */

/// 第 day 天排輕一點要先不去的那一站：還沒去的第一個主要景點（isBig，自己加的不算）。
/// 那天還沒去的只剩自己加的，才拿自己加的第一站。鎖住的不拿；標訂好的也不拿（checks 是 AppState.checks），
/// 訂好的站畫面上寫的是「訂好了的會自動鎖住」，拿掉等於白訂。沒有就是 nil
func lightenPick(_ t: Trip, _ day: Int, _ checks: [String: Bool]) -> Stop? {
    let kept: [Found] = dayStops(t, day).filter { (x: Found) -> Bool in x.it.status == .kept }
    let free: [Found] = kept.filter { (x: Found) -> Bool in
        return !stopLocked(x.it) && !stopBooked(x.it, checks)
    }
    let big: Found? = free.first { (x: Found) -> Bool in isBig(x.it) }
    if let hit = big { return hit.it }
    let onlyMine: Bool = !kept.isEmpty && kept.allSatisfy { (x: Found) -> Bool in x.it.mine == true }
    return onlyMine ? free.first?.it : nil
}
