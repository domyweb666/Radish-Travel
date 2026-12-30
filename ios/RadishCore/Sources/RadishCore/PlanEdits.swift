// 改行程的半頁（行程設定、移到別的時段、附近、更多）用的規則：改到離時間只動頭尾兩天、兩站對調、
// 整天對調列哪幾天、順路清單排進某一天、附近可以排進哪幾個時段、移過去從哪一站過去、排輕一點拿哪一站。
// 2026-12-15 加的（0.9.0 體驗改善的工作包 P3）。純函式，不碰畫面。SwiftUI 版才有，mobile/ 沒有對應的 TS。
// 只用 Plan.swift、Now.swift 裡沒加 private 的函式；到離時間那兩張表在 PlanGenerate.swift 是 private，這裡自己寫一份。
import Foundation

/* ---------- 改到離時間：只動第一天、最後一天 ---------- */

/// 第一天幾點到，剩下哪幾個時段（跟 PlanGenerate.swift 的 arriveParts 同一張表）
/// early 是一早就到：只有選上午到才算，上午也能排
private func endsAfterArrive(_ arrive: Part, _ early: Bool) -> [Part] {
    switch arrive {
    case .am: return early ? [.am, .pm, .eve] : [.pm, .eve]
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

/// 一趟 days 天，第 day 天哪幾個時段不在路上。中間的天三個都是。算法跟 generate 一樣。
/// 只有一天的行程：到的那天就是走的那天，到了之後、走之前都不在路上的才算。
/// 有填飛機或車的，leave 要給 leaveNow（TripDepart.swift）：一天的行程照「幾點前要出發」放寬過，不會整天都排不了
func endsOpenParts(_ days: Int, _ arrive: Part, _ leave: Part, _ day: Int, early: Bool = false) -> [Part] {
    var parts: [Part] = PARTS
    if day == 1 { parts = endsAfterArrive(arrive, early) }
    if day == days { parts = endsBeforeLeave(leave) }
    if days == 1 {
        let okParts: [Part] = endsAfterArrive(arrive, early)
        parts = parts.filter { (p: Part) -> Bool in okParts.contains(p) }
    }
    return parts
}

/// 改到離時間，不整趟重排：只看第一天、最後一天。
/// 新變成在路上的時段關掉，原本排在那裡的站整站放到下次再來，回傳那幾站的名字（照行程順序）；
/// 填了飛機時間的（t.depart，呼叫端先換好）照幾點前要出發關，不是照 leave。
/// 新多出來的時段打開、先空著。其他天、其他時段的站一站都不動。t.arrive、t.leave、t.early 一起改成新的。
/// 不動的兩種：now 有給（旅途中）時已經過了的時段；有拔起來的站的時段（去過的紀錄不能洗掉，人那時候明明在那裡）
@discardableResult
func reslotEnds(
    _ t: inout Trip, _ seeds: inout [Seed], arrive: Part, leave: Part, early: Bool = false, now: TripNow? = nil
) -> [String] {
    t.arrive = arrive
    t.leave = leave
    t.early = early && arrive == .am ? true : nil
    var out: [String] = []
    for si in t.slots.indices {
        let s: Slot = t.slots[si]
        if s.day != 1 && s.day != t.days { continue }
        if slotPast(now, s.day, s.part) { continue }
        let open: Bool = endsOpenParts(t.days, arrive, t.leaveNow, s.day, early: early).contains(s.part)
        let wasOpen: Bool = s.off != true
        if open == wasOpen { continue }
        if open {
            t.slots[si].off = nil
            // 沒有資料的城市先空著，不寫留白
            t.slots[si].clearRest()
            t.slots[si].items = []
            if t.hasPack { t.slots[si].leftEmpty() }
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
        t.slots[si].clearRest()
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

/// 兩天整天對調時會留在原地的時段（另一天那個時段在路上，換不過去），例如「第 2 天晚上」。空的時段不列
func swapLeft(_ t: Trip, _ a: Int, _ b: Int) -> [String] {
    var left: [String] = []
    for d in [a, b] {
        let other: Int = d == a ? b : a
        for p in PARTS {
            guard let si = slotAt(t, d, p), slotAt(t, other, p) == nil else { continue }
            if !t.slots[si].items.isEmpty { left.append("第 \(d) 天\(PART[need: p])") }
        }
    }
    return left
}

/// 整天對調，回提示條那一句。有一天不能搬（dayFrozen）就不動，回原因。
/// 只有一邊有的時段（另一天那時候在路上）不會跟著換，那裡有站就講出來
func swapWholeDays(_ t: inout Trip, _ a: Int, _ b: Int, _ now: TripNow? = nil) -> String {
    for d in [a, b] where dayFrozen(t, now, d) {
        return "第 \(d) 天有已經過了的時段或去過的站，不能整天對調"
    }
    let left: [String] = swapLeft(t, a, b)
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
    let home: String = homeNameAt(st, t, day, .start)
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
    return MoveFrom(name: home, leg: tripLeg(t, st, day, part, homePtAt(st, t, day, .start), GeoPt(me.it)))
}

/// 「從北村韓屋村過去・走路約 12 分鐘（估）」。算不出來就講距離不明
func moveFromText(_ f: MoveFrom) -> String {
    guard let l = f.leg else { return "從\(f.name)過去・距離不明，到時候查地圖" }
    if l.mode == "就在旁邊" { return "從\(f.name)過去・就在旁邊（估）" }
    if l.mode == LEG_ROLL { return "從\(f.name)過去・\(rollText(l))" }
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

/* ---------- 排順序：一天的站一次排好 ---------- */

/// 排順序那一頁由上到下的一列：時段的標題，或那個時段的一站（站的 id）。
/// 一站算哪個時段，看它上面最近的標題是哪一個
enum OrderRow: Hashable, Identifiable, Sendable {
    case head(Part)
    case stop(String)

    var id: String {
        switch self {
        case .head(let part): return "order-head-\(part.rawValue)"
        case .stop(let id): return "order-stop-\(id)"
        }
    }
}

/// 這一天現在的樣子：三個時段的標題都在（在路上的下面沒有站），站照順序
func orderRows(_ t: Trip, _ day: Int) -> [OrderRow] {
    var out: [OrderRow] = []
    for part in PARTS {
        out.append(.head(part))
        guard let si = slotAt(t, day, part) else { continue }
        for it in t.slots[si].items { out.append(.stop(it.id)) }
    }
    return out
}

/// 排順序時這一站不能動：去過了。鎖住的可以動（使用者自己移，跟 moveItem 一樣）。
/// 已經過了的時段裡還沒去的站可以拖到後面的時段（2026-12-30，睡過頭那天）；過了的時段裡面不能換先後、
/// 也放不進去，由 orderWhy 擋。now 留著是呼叫端都有傳
func orderFixed(_ x: Found, _ now: TripNow?) -> Bool {
    return x.it.status == .pulled
}

/// 已經過了的時段只能少站（拖到後面去），不能多、不能換先後
private func orderOnlyLeft(_ old: [String], _ new: [String]) -> Bool {
    let left: Set<String> = Set<String>(new)
    return old.filter { (id: String) -> Bool in left.contains(id) } == new
}

/// 調整這天要不要有「排順序」：能動的站至少兩站
func canOrderDay(_ t: Trip, _ day: Int, _ now: TripNow? = nil) -> Bool {
    let free: [Found] = dayStops(t, day).filter { (x: Found) -> Bool in !orderFixed(x, now) }
    return free.count >= 2
}

/// 每個時段底下有哪幾站，照順序
private func orderByPart(_ rows: [OrderRow]) -> [Part: [String]] {
    var out: [Part: [String]] = [:]
    var part: Part = .am
    for row in rows {
        switch row {
        case .head(let p): part = p
        case .stop(let id): out[part, default: []].append(id)
        }
    }
    return out
}

/// rows 這樣排可不可以，跟 t 現在的樣子比。可以回 nil，不可以回原因。
/// 在路上、已經過了的時段跟移一站（moveItem）同一句；去過的站留在原位，別站也不能插到它前面
func orderWhy(_ t: Trip, _ day: Int, _ rows: [OrderRow], _ now: TripNow? = nil) -> String? {
    let was: [Part: [String]] = orderByPart(orderRows(t, day))
    let want: [Part: [String]] = orderByPart(rows)
    let hadIds: [String] = PARTS.flatMap { (p: Part) -> [String] in was[p] ?? [] }
    let wantIds: [String] = PARTS.flatMap { (p: Part) -> [String] in want[p] ?? [] }
    if hadIds.sorted() != wantIds.sorted() { return "第 \(day) 天的站剛剛有變，順序沒有動" }
    let pulled: Set<String> = Set<String>(
        dayStops(t, day).filter { (x: Found) -> Bool in x.it.status == .pulled }
            .map { (x: Found) -> String in x.it.id })
    for part in PARTS {
        let old: [String] = was[part] ?? []
        let new: [String] = want[part] ?? []
        if old == new { continue }
        if slotAt(t, day, part) == nil { return "第 \(day) 天\(PART[need: part])你在路上，放不進去" }
        // 過了的時段：還沒去的站拖走可以，其他的動法照舊擋
        if let why = slotPastWhy(now, day, part), !orderOnlyLeft(old, new) { return why }
        for id in pulled where old.contains(id) || new.contains(id) {
            guard let a = old.firstIndex(of: id), let b = new.firstIndex(of: id) else {
                return "去過的站不能動"
            }
            let ahead: Set<String> = Set<String>(old[..<a])
            if !ahead.isSuperset(of: new[..<b]) { return "去過的站不能動，排在它後面才可以" }
        }
    }
    return nil
}

/// 把第 from 列拖到 to。to 是 List 的 onMove 給的位置（還沒把那一列拿起來之前的）。
/// 放得下回 nil、rows 改好；放不下回原因、rows 不動
func orderMove(
    _ rows: inout [OrderRow], _ t: Trip, _ day: Int, _ from: Int, _ to: Int, _ now: TripNow? = nil
) -> String? {
    guard rows.indices.contains(from), case .stop = rows[from] else { return nil }
    var next: [OrderRow] = rows
    let row: OrderRow = next.remove(at: from)
    let at: Int = min(max(to > from ? to - 1 : to, 0), next.count)
    // 拖到第一個標題上面，算第一個時段的最前面
    next.insert(row, at: max(at, 1))
    if let why = orderWhy(t, day, next, now) { return why }
    rows = next
    return nil
}

/// 排好的順序一次套上去。好了回 nil；不行回原因、行程不動。留白跟 moveItem 同一條規則：
/// 搬空的時段記成留白，白天有站了就不是留白，沒變的時段不碰
func orderDay(_ t: inout Trip, _ day: Int, _ rows: [OrderRow], _ now: TripNow? = nil) -> String? {
    if let why = orderWhy(t, day, rows, now) { return why }
    var stops: [String: Stop] = [:]
    for x in dayStops(t, day) { stops[x.it.id] = x.it }
    let want: [Part: [String]] = orderByPart(rows)
    for part in PARTS {
        guard let si = slotAt(t, day, part) else { continue }
        let here: Set<String> = Set<String>(t.slots[si].items.map { (it: Stop) -> String in it.id })
        let items: [Stop] = (want[part] ?? []).compactMap { (id: String) -> Stop? in
            return here.contains(id) ? stops[id] : stops[id].map(withoutClock)
        }
        if items == t.slots[si].items { continue }
        t.slots[si].items = items
        if items.isEmpty {
            t.slots[si].leftEmpty()
        } else {
            t.slots[si].gotStop()
        }
    }
    return nil
}

/* ---------- 同一個時段裡換先後（AI 的 order，2026-12-29 客群模擬視障 2） ---------- */

/// 第 day 天 part 照 ids 的先後排好的樣子：列到的站互換它們原本佔的位置，沒列到的留在原位。
/// 有一站不在這個時段、列不到兩站、時段在路上是 nil
private func orderedPart(_ t: Trip, _ day: Int, _ part: Part, _ ids: [String]) -> [Stop]? {
    guard let si = slotAt(t, day, part) else { return nil }
    let items: [Stop] = t.slots[si].items
    var want: [Stop] = []
    for id in ids {
        if want.contains(where: { (x: Stop) -> Bool in x.id == id }) { continue }
        guard let it = items.first(where: { (x: Stop) -> Bool in x.id == id }) else { return nil }
        want.append(it)
    }
    if want.count < 2 { return nil }
    let named: Set<String> = Set<String>(want.map { (x: Stop) -> String in x.id })
    var next: Int = 0
    var out: [Stop] = []
    for it in items {
        if named.contains(it.id) {
            out.append(want[next])
            next += 1
        } else {
            out.append(it)
        }
    }
    return out
}

/// 照 ids 排之後，位置會變的站。排不了、跟現在一樣是空的
func orderPartMoves(_ t: Trip, _ day: Int, _ part: Part, _ ids: [String]) -> [Stop] {
    guard let si = slotAt(t, day, part), let next = orderedPart(t, day, part, ids) else { return [] }
    let was: [Stop] = t.slots[si].items
    return next.indices.filter { (i: Int) -> Bool in next[i].id != was[i].id }
        .map { (i: Int) -> Stop in next[i] }
}

/// 把第 day 天 part 裡的站照 ids 排。好了回 nil；沒有改到、不能改回原因，行程不動。去過的站不能動（orderWhy）
func orderPart(_ t: inout Trip, _ day: Int, _ part: Part, _ ids: [String], _ now: TripNow? = nil) -> String? {
    let at: String = "第 \(day) 天\(PART[need: part])"
    guard slotAt(t, day, part) != nil else { return "\(at)你在路上，沒有站可以換順序" }
    guard let next = orderedPart(t, day, part, ids) else { return "\(at)對不到要換順序的那幾站，沒有動" }
    if orderPartMoves(t, day, part, ids).isEmpty { return "\(at)本來就是這個順序，沒有動" }
    var rows: [OrderRow] = []
    for p in PARTS {
        rows.append(.head(p))
        guard let si = slotAt(t, day, p) else { continue }
        let items: [Stop] = p == part ? next : t.slots[si].items
        for it in items { rows.append(.stop(it.id)) }
    }
    return orderDay(&t, day, rows, now)
}

/* ---------- 改天數：只動尾巴（2026-12-29 客群模擬背包 1、5） ---------- */

/// 這趟最少要留幾天：去過的站在第幾天、旅途中現在第幾天，那天以前不能拿掉
func daysFloor(_ t: Trip, _ now: TripNow?) -> Int {
    var out: Int = 1
    for x in allItems(t) where x.it.status == .pulled { out = max(out, x.s.day) }
    if let n = now { out = max(out, min(n.day, t.days)) }
    return out
}

/// 天數改成 days，不整趟重排。變多：後面加空的天。變少：拿掉後面的天，那幾天的站整站放進下次再來。
/// 還在的天、已經過了的時段一站都不動；頭尾在路上的時段照到離時間調（reslotEnds）。
/// 回放進下次再來的站名，照行程順序；比 daysFloor 少的是 nil、什麼都不動
func resizeDays(
    _ t: inout Trip, _ seeds: inout [Seed], days: Int, arrive: Part, leave: Part, early: Bool = false,
    now: TripNow? = nil
) -> [String]? {
    if days < max(1, daysFloor(t, now)) { return nil }
    let was: Int = t.days
    // 改成只有一天的：到的那天就要走，照一天的線算
    let end: Part = leaveBy(leave, t.depart, pack: t.hasPack, way: t.departWayMin, oneDay: days == 1)
    var out: [String] = []
    if days < was {
        for s in t.slots where s.day > days {
            for it in s.items {
                let seed: Seed = Seed(
                    id: newId("s"), n: it.n, a: areaOf(it), why: "天數改了，沒有那天了", stop: it,
                    from: SeedFrom(day: s.day, part: s.part), city: t.cityNow.key
                )
                seeds.insert(seed, at: 0)
                out.append(it.n)
            }
        }
        t.slots.removeAll { (s: Slot) -> Bool in s.day > days }
    }
    t.days = days
    if days > was {
        // 原本的最後一天變成中間的天：走的時候在路上的時段打開
        let open: [Part] = endsOpenParts(days, arrive, end, was, early: early)
        for si in t.slots.indices where t.slots[si].day == was && t.slots[si].off == true {
            if !open.contains(t.slots[si].part) || slotPast(now, was, t.slots[si].part) { continue }
            t.slots[si].off = nil
            t.slots[si].clearRest()
        }
        for day in stride(from: was + 1, through: days, by: 1) {
            let parts: [Part] = endsOpenParts(days, arrive, end, day, early: early)
            for part in PARTS {
                t.slots.append(
                    Slot(day: day, part: part, off: parts.contains(part) ? nil : true, rest: false, items: []))
            }
        }
    }
    out += reslotEnds(&t, &seeds, arrive: arrive, leave: leave, early: early, now: now)
    t.stays = staysClean(t.stays, days: days)
    let busy: [TripBusy] = (t.busy ?? []).filter { (x: TripBusy) -> Bool in x.day <= days }
    t.busy = busy.isEmpty ? nil : busy
    return out
}
