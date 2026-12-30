// 沒有整理好資料的城市怎麼排（2026-12-23，docs/通用城市-2026-12-23/01-實作分工.md）。
// 開一趟是空的，三個時段等他自己加站；重排只把這趟自己的站換位置，不加也不拿掉任何一站。
// 首爾不走這裡，照 PlanGenerate.swift、ReplanDay.swift 原本那一套。
import Foundation

/// 空白的一趟：該在路上的時段照到離時間關掉，其他都空著（不是留白）。說了沒空的時段記成留白
func blankTrip(_ d: TripDraft) -> Trip {
    var slots: [Slot] = []
    for day in stride(from: 1, through: d.days, by: 1) {
        let open: [Part] = endsOpenParts(d.days, d.arrive, d.leaveNow, day, early: d.early == true)
        for part in PARTS {
            let on: Bool = open.contains(part)
            let rest: Bool = on && busyAt(d.busy, day, part)
            slots.append(Slot(day: day, part: part, off: on ? nil : true, rest: rest, items: [], restSaid: rest ? false : nil))
        }
    }
    return Trip(
        tweaks: d.tweaks, city: d.city, base: d.base, stayName: d.stayName, name: d.name, cover: d.cover,
        start: d.start, days: d.days, arrive: d.arrive, leave: d.leave, people: d.people,
        slots: slots, wish: d.wish, kind: d.kind, staySpot: d.staySpot, cityInfo: d.cityInfo,
        who: d.who, kidAge: d.kidAge, stays: d.stays, early: d.early, drive: d.drive, busy: d.busy, hired: d.hired,
        depart: d.depart, departWay: d.departWay
    )
}

private func ownPlaced(_ it: Stop) -> Bool {
    return it.lat != nil && it.lng != nil
}

/// 從 left 拿 n 站，一站接最近的下一站。from 是從哪裡出發；first 有給就先拿那一個
private func ownChain(_ left: inout [Stop], _ n: Int, from: GeoPt?, first: Int? = nil) -> [Stop] {
    var out: [Stop] = []
    var here: GeoPt? = from
    if let i = first, left.indices.contains(i), n > 0 {
        let one: Stop = left.remove(at: i)
        out.append(one)
        here = GeoPt(one)
    }
    while out.count < n && !left.isEmpty {
        var best: Int = 0
        if let at = here {
            var bestKm: Double = Double.infinity
            for i in left.indices {
                let far: Double = km(at, GeoPt(left[i])) ?? Double.infinity
                if far < bestKm {
                    best = i
                    bestKm = far
                }
            }
        }
        let one: Stop = left.remove(at: best)
        out.append(one)
        here = GeoPt(one)
    }
    return out
}

/// 這種站適合放哪幾個時段：夜生活晚上，看的、藝文、自然白天，其他都可以。適合的都沒有就哪裡都行
private func ownParts(_ it: Stop, _ open: [Part]) -> [Part] {
    var want: [Part] = open
    switch it.c {
    case .night: want = open.filter { (p: Part) -> Bool in p == .eve }
    case .sight, .art, .nature: want = open.filter { (p: Part) -> Bool in p != .eve }
    case .eat, .shop, .fun, .cafe, .kpop: break
    }
    return want.isEmpty ? open : want
}

/// 把排好順序的幾站放進這天的時段：哪一格少就放哪一格，同一批照順序由早到晚
private func ownSpread(_ t: inout Trip, _ day: Int, _ open: [Part], _ picks: [Stop]) {
    if open.isEmpty { return }
    var load: [Part: Int] = [:]
    for p in open {
        guard let si = slotAt(t, day, p) else { continue }
        load[p] = t.slots[si].items.count
    }
    var groups: [[Part]] = []
    for it in picks {
        let parts: [Part] = ownParts(it, open)
        if !groups.contains(parts) { groups.append(parts) }
    }
    // 能放的時段少的先放
    let order: [[Part]] = planStableSorted(groups) { (a: [Part], b: [Part]) -> Bool in a.count < b.count }
    var to: [String: Part] = [:]
    for parts in order {
        let mine: [Stop] = picks.filter { (it: Stop) -> Bool in ownParts(it, open) == parts }
        var room: [Part: Int] = [:]
        for _ in mine {
            var least: Part = parts[0]
            for p in parts where (load[p] ?? 0) < (load[least] ?? 0) { least = p }
            load[least] = (load[least] ?? 0) + 1
            room[least] = (room[least] ?? 0) + 1
        }
        var next: Int = 0
        for p in parts {
            for _ in 0..<(room[p] ?? 0) {
                to[mine[next].id] = p
                next += 1
            }
        }
    }
    for it in picks {
        guard let p = to[it.id], let si = slotAt(t, day, p) else { continue }
        t.slots[si].items.append(it)
    }
}

/// 這一天不動的站的中間點。沒有就是住的地方，都沒有是 nil
private func ownStart(_ t: Trip, _ st: Settings, _ day: Int) -> GeoPt? {
    let spots: [Stop] = dayStops(t, day).map { (x: Found) -> Stop in x.it }.filter(ownPlaced)
    if !spots.isEmpty {
        let lat: Double = spots.reduce(0) { (n: Double, x: Stop) -> Double in n + (x.lat ?? 0) }
        // 跨過經度 180 度的先展開再平均
        let lngs: [Double] = lngUnfold(spots.map { (x: Stop) -> Double in x.lng ?? 0 })
        let lng: Double = lngs.reduce(0) { (n: Double, x: Double) -> Double in n + x }
        return GeoPt(lat: lat / Double(spots.count), lng: lngWrap(lng / Double(spots.count)))
    }
    let home: GeoPt = homePtAt(st, t, day, .start)
    return home.lat == nil ? nil : home
}

/// 整趟重排：held（鎖住、訂好、去過、名字寫了時刻、寫過一句或有照片）和不知道在哪的站留在原位，
/// 其他的平均分到每一天，近的排同一天。放得下就一站都不會少；放不下的由 settleReplan 收進下次再來
func ownReplan(
    _ old: Trip, _ d: TripDraft, _ base: Settings, _ held: Set<String>, _ shuffle: Bool,
    _ rnd: () -> Double = { Double.random(in: 0..<1) }
) -> Trip {
    var next: Trip = blankTrip(d)
    let st: Settings = tripSettings(base, d.tweaks)
    var free: [Stop] = []
    var loose: [Stop] = []
    for x in allItems(old) {
        let keep: Bool = held.contains(x.it.id)
        if keep || !ownPlaced(x.it) {
            if let si = slotAt(next, x.s.day, x.s.part) {
                next.slots[si].items.append(x.it)
            } else if !keep {
                loose.append(x.it)
            }
            continue
        }
        free.append(x.it)
    }
    // 說了沒空、要留白的時段不排，留在原位的站照樣留著
    func canUse(_ s: Slot) -> Bool {
        return s.off != true && !busyAt(d.busy, s.day, s.part) && !saidRest(old, s.day, s.part)
    }
    var slotsLeft: Int = next.slots.filter(canUse).count
    for day in stride(from: 1, through: next.days, by: 1) {
        let open: [Part] = PARTS.filter { (p: Part) -> Bool in
            return slotAt(next, day, p) != nil && !busyAt(d.busy, day, p) && !saidRest(old, day, p)
        }
        if open.isEmpty || free.isEmpty { continue }
        // 照這天有幾個時段分，無條件進位；最後一天剛好拿完
        let n: Int = min(free.count, (free.count * open.count + slotsLeft - 1) / slotsLeft)
        slotsLeft -= open.count
        let first: Int? = shuffle ? min(free.count - 1, Int(rnd() * Double(free.count))) : nil
        let picks: [Stop] = ownChain(&free, n, from: ownStart(next, st, day), first: first)
        ownSpread(&next, day, open, picks)
    }
    for it in loose {
        var to: Int? = nil
        for i in next.slots.indices where canUse(next.slots[i]) {
            if let had = to, next.slots[had].items.count <= next.slots[i].items.count { continue }
            to = i
        }
        if let i = to { next.slots[i].items.append(it) }
    }
    // 本來就留白、現在還是空的，照樣留白
    for i in next.slots.indices where next.slots[i].items.isEmpty && next.slots[i].off != true {
        // 他說過要留白的，標了沒空也記著，之後取消沒空才不會被補滿
        if saidRest(old, next.slots[i].day, next.slots[i].part) {
            next.slots[i].rest = true
            next.slots[i].restSaid = true
            continue
        }
        // 沒空的一定是留白（blankTrip 記的）；原本沒空、現在有空了，變回空著
        if busyAt(d.busy, next.slots[i].day, next.slots[i].part) { continue }
        if busyAt(old.busy, next.slots[i].day, next.slots[i].part) { continue }
        let was: Int? = slotAt(old, next.slots[i].day, next.slots[i].part)
        if let j = was, old.slots[j].items.isEmpty {
            next.slots[i].rest = old.slots[j].rest
            next.slots[i].restSaid = old.slots[j].restSaid
        }
    }
    return next
}

/* ---------- 說「重排」 ---------- */

/// 沒有資料的城市，一站都沒有時說「重排」回的話
let OWN_REGEN_EMPTY: String = "這趟還沒有站，沒有東西可以重排。這趟沒有動。"
/// 排完每一站都在原本的位置
let OWN_REGEN_SAME: String = "重排出來跟現在一樣，這趟沒有動。"
/// 最多洗幾次牌
private let OWN_REGEN_TRIES: Int = 6

/// 兩份行程每一站都在同一天、同一個時段、同一個順序
func sameSpots(_ a: Trip, _ b: Trip) -> Bool {
    func spots(_ t: Trip) -> [String] {
        return allItems(t).map { (x: Found) -> String in "\(x.s.day) \(x.s.part.rawValue) \(x.it.id)" }
    }
    return spots(a) == spots(b)
}

/// 沒有重排成的那一句
func ownRegenText(_ t: Trip) -> String {
    return allItems(t).isEmpty ? OWN_REGEN_EMPTY : OWN_REGEN_SAME
}

/// 說「重排」要換上的那一版，還沒換上去（換上去走 settleReplan）。
/// 沒有站、怎麼排都跟現在一樣是 nil：照實說沒動，也不留復原。首爾不走這裡，一律 nil
func ownRegen(_ d: AppState) -> Trip? {
    guard let old = d.trip, !old.hasPack, !allItems(old).isEmpty else { return nil }
    for _ in 0..<OWN_REGEN_TRIES {
        let next: Trip = replanTrip(old, draftOf(old), d.settings, true, checks: d.checks)
        if !sameSpots(old, next) { return next }
    }
    return nil
}

/// 這一天照順序走，直線加三成幾公里。不知道在哪的站跳過
private func ownPath(_ t: Trip, _ st: Settings, _ day: Int) -> Double {
    var pts: [GeoPt] = [homePtAt(st, t, day, .start)]
    for x in dayStops(t, day) { pts.append(GeoPt(x.it)) }
    pts.append(homePtAt(st, t, day, .end))
    let known: [GeoPt] = pts.filter { (p: GeoPt) -> Bool in p.lat != nil && p.lng != nil }
    var out: Double = 0
    for i in known.indices.dropFirst() { out += km(known[i - 1], known[i]) ?? 0 }
    return out
}

/// 至少近這麼多公里才算排得比較順
private let OWN_DAY_SAVE_KM: Double = 0.1

/// 只重排一天：這天自己的站換順序，路比較短才動。all 是還能排的時段（t.slots 的位置）。回提示條那一句
func ownReplanDay(
    _ d: inout AppState, _ old: Trip, _ day: Int, _ all: [Int], _ held: Set<String>
) -> String {
    // 說了沒空的時段不動
    let open: [Int] = all.filter { (i: Int) -> Bool in !busyAt(old.busy, day, old.slots[i].part) }
    let st: Settings = tripSettings(tripOwnSettings(d), old.tweaks)
    let parts: [Part] = open.map { (i: Int) -> Part in old.slots[i].part }
    var bare: Trip = old
    var free: [Stop] = []
    for si in open {
        let mine: [Stop] = old.slots[si].items.filter { (it: Stop) -> Bool in
            return ownPlaced(it) && !held.contains(it.id)
        }
        let ids: Set<String> = Set<String>(mine.map { (it: Stop) -> String in it.id })
        free.append(contentsOf: mine)
        bare.slots[si].items.removeAll { (it: Stop) -> Bool in ids.contains(it.id) }
    }
    if free.isEmpty { return "第 \(day) 天沒有可以重排的站，沒有動。" }
    var best: Trip? = nil
    var bestKm: Double = ownPath(old, st, day) - OWN_DAY_SAVE_KM
    for i in free.indices {
        var left: [Stop] = free
        var next: Trip = bare
        let picks: [Stop] = ownChain(&left, free.count, from: nil, first: i)
        ownSpread(&next, day, parts, picks)
        let far: Double = ownPath(next, st, day)
        if far < bestKm {
            best = next
            bestKm = far
        }
    }
    guard var done = best else { return "第 \(day) 天的順序已經算順，沒有動。" }
    for si in open {
        if done.slots[si].items.isEmpty {
            if !old.slots[si].items.isEmpty { done.slots[si].clearRest() }
        } else {
            done.slots[si].gotStop()
        }
    }
    d.trip = done
    var was: [String: Part] = [:]
    for x in dayStops(old, day) { was[x.it.id] = x.s.part }
    let still: Int = dayStops(done, day).filter { (x: Found) -> Bool in was[x.it.id] == x.s.part }.count
    return still > 0 ? "第 \(day) 天重排好了，\(still) 站沒動" : "第 \(day) 天重排好了"
}
