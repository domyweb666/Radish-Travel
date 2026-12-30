// 鎖住某一站、只重排一天（2026-12-23，docs/競品研究-2026-12-22/07-實作分工.md 第 5 節）。
// 鎖住記在 Stop.lock：換一版、整趟重排、AI、路線建議、今天排輕一點都不動它；使用者自己移、換、不去可以。
// 重排時訂好的、自己挑的、有照片或寫過一句的也不動（dayHeld），重排一天、整趟重排同一套。
// 純函式，不碰畫面。SwiftUI 版才有，mobile/ 沒有對應的 TS。
import Foundation

/* ---------- 鎖住 ---------- */

/// 使用者說過重排時不要動它
func stopLocked(_ it: Stop) -> Bool {
    return it.lock == true
}

/// 一站頁那個開關。回提示條那一句；找不到那一站回 nil。呼叫端用 act(undoable: true) 包起來
func setStopLock(_ d: inout AppState, _ id: String, _ on: Bool) -> String? {
    guard var trip = d.trip, let x = findItem(trip, id) else { return nil }
    trip.slots[x.si].items[x.ii].lock = on ? true : nil
    d.trip = trip
    return on ? "重排時不會動「\(x.it.n)」。" : "重排時可以動「\(x.it.n)」了。"
}

/// 這幾個代號，加上資料包裡同名的地點（自己加的、AI 加的站代號不一樣，照名字認）
private func replanTaken(_ ids: Set<String>, _ names: [String]) -> Set<String> {
    var out: Set<String> = ids
    var keys: Set<String> = []
    for name in names {
        let key: String = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !key.isEmpty { keys.insert(key) }
    }
    for p in PLACES where keys.contains(p.n) || keys.contains(p.kr) { out.insert(p.id) }
    return out
}

/// 整趟重排時 generate 不能再排的：留著的每一站（held 是 tripHeld 算的）
func heldPlaces(_ t: Trip, _ held: Set<String>) -> Set<String> {
    var names: [String] = []
    for x in allItems(t) where held.contains(x.it.id) {
        names.append(x.it.n)
        names.append(x.it.kr)
    }
    return held.isEmpty ? [] : replanTaken(held, names)
}

/* ---------- 不動的站留在原位，新的補進去 ---------- */

/// 這一天還能放幾個：主要景點一天最多 2 個，白天吃的最多 1 站
private struct ReplanRoom {
    var big: Int = 2
    var lunch: Int = 1

    func fits(_ it: Stop, _ part: Part) -> Bool {
        if isBig(it) && big <= 0 { return false }
        return !(it.c == .eat && part != .eve && lunch <= 0)
    }

    mutating func use(_ it: Stop, _ part: Part) {
        if isBig(it) { big -= 1 }
        if it.c == .eat && part != .eve { lunch -= 1 }
    }
}

/// 一個時段：old 裡 keep 的站留在原本的順序，空出來的位置照順序放 fresh 的。
/// 站數不超過原本的和新排的裡面比較多的那個；這天放不下的主要景點、第二站白天吃的、第二頓晚餐不放
private func replanFill(
    _ old: [Stop], _ keep: Set<String>, _ fresh: [Stop], _ part: Part, _ room: inout ReplanRoom
) -> [Stop] {
    let held: [Stop] = old.filter { (it: Stop) -> Bool in keep.contains(it.id) }
    let space: Int = max(old.count, fresh.count) - held.count
    let eatHeld: Bool = held.contains { (it: Stop) -> Bool in it.c == .eat }
    var picks: [Stop] = []
    var skipped: [String] = []
    for it in fresh {
        if picks.count >= space { break }
        if !room.fits(it, part) || (it.c == .eat && eatHeld) {
            skipped.append(it.n)
            continue
        }
        var one: Stop = it
        // 「跟「某站」同一帶」的那一站沒放進來，這句就不對了
        let stale: Bool = skipped.contains { (n: String) -> Bool in it.why.contains("「\(n)」") }
        if stale { one.why = "\(areaOf(it))這一帶的小地方" }
        picks.append(one)
        room.use(it, part)
    }
    var out: [Stop] = []
    var next: Int = 0
    for it in old {
        if keep.contains(it.id) {
            out.append(it)
        } else if next < picks.count {
            out.append(picks[next])
            next += 1
        }
    }
    while next < picks.count {
        out.append(picks[next])
        next += 1
    }
    return out
}

/* ---------- 整趟重排：留著的放回去 ---------- */

/// 整趟重排時留著的站：每一天的 dayHeld 加起來
func tripHeld(_ t: Trip, _ checks: [String: Bool]) -> Set<String> {
    var out: Set<String> = []
    for day in stride(from: 1, through: t.days, by: 1) { out.formUnion(dayHeld(t, day, checks)) }
    return out
}

/// 請 AI 整趟重排時留著的站：每一天的 dayHeldAI 加起來。每個城市自己加的站都留在原位（2026-12-30，客群模擬第三輪）。
/// 手機規則的整趟重排照舊用 tripHeld，不要改用這個
func tripHeldAI(_ t: Trip, _ checks: [String: Bool]) -> Set<String> {
    var out: Set<String> = []
    for day in stride(from: 1, through: t.days, by: 1) { out.formUnion(dayHeldAI(t, day, checks)) }
    return out
}

/// AI 重排回來的站，名字對得上原本不是 AI 加的、這一版又沒有的那一站：沿用原本那一站
/// （代號、備註、照片、誰加的都照原本的），位置照新排的。不然它會變成一站新的「AI 加的」，原本那站又被收進下次再來
private func keepOwnByName(_ old: Trip, _ next: inout Trip) {
    let had: Set<String> = usedIds(old)
    // 這一版已經有的站。只拿來看原本那一站還在不在；不能拿來擋候選，候選本來就都在這一版裡
    var placed: Set<String> = usedIds(next)
    for x in allItems(old) where x.it.ai != true && x.it.status != .pulled && !placed.contains(x.it.id) {
        let key: String = wholeKey(stopBareName(x.it.n))
        let local: String = x.it.kr.isEmpty ? "" : wholeKey(x.it.kr)
        // 認過的那一站已經換成原本的（不是 AI 加的），不會再被認第二次
        let hit: Found? = allItems(next).first { (y: Found) -> Bool in
            if y.it.ai != true || had.contains(y.it.id) { return false }
            if wholeKey(stopBareName(y.it.n)) == key { return true }
            return !local.isEmpty && !y.it.kr.isEmpty && wholeKey(y.it.kr) == local
        }
        guard let hit else { continue }
        var it: Stop = x.it
        it.go = hit.it.go
        it.goFrom = hit.it.goFrom
        // 換了時段，自己寫的幾點到就不對了（跟自己移站同一條規則）
        if hit.s.day != x.s.day || hit.s.part != x.s.part { it.clock = nil }
        let was: String = hit.it.id
        for si in next.slots.indices {
            for ii in next.slots[si].items.indices {
                if next.slots[si].items[ii].id == was {
                    next.slots[si].items[ii] = it
                } else if next.slots[si].items[ii].goFrom == was {
                    next.slots[si].items[ii].goFrom = it.id
                }
            }
        }
        if it.lat != nil {
            let name: String = hit.it.n
            next.planNotes?.noSpot.removeAll { (n: String) -> Bool in n == name }
        }
        placed.insert(it.id)
    }
}

/// 整趟重排之後，把 old 裡 held 的站放回原本那天那個時段，擠掉新排在那裡的。
/// 那天沒有了、那個時段在路上的放不下，這裡不放，由 settleReplan 整站放進下次再來
func putHeld(_ old: Trip, _ next: inout Trip, _ held: Set<String>) {
    if held.isEmpty { return }
    let keep: [Found] = allItems(old).filter { (x: Found) -> Bool in held.contains(x.it.id) }
    // 新的這一版萬一也排到同一站，先拿掉，不要出現兩次
    for si in next.slots.indices {
        next.slots[si].items.removeAll { (it: Stop) -> Bool in held.contains(it.id) }
    }
    for day in stride(from: 1, through: next.days, by: 1) {
        let here: [Found] = keep.filter { (x: Found) -> Bool in
            return x.s.day == day && slotAt(next, day, x.s.part) != nil
        }
        if here.isEmpty { continue }
        var room: ReplanRoom = ReplanRoom()
        for x in here { room.use(x.it, x.s.part) }
        for part in PARTS {
            guard let si = slotAt(next, day, part) else { continue }
            let mine: Found? = here.first { (x: Found) -> Bool in x.s.part == part }
            let items: [Stop] = replanFill(mine?.s.items ?? [], held, next.slots[si].items, part, &room)
            next.slots[si].items = items
            if items.isEmpty {
                next.slots[si].leftEmpty()
            } else if mine != nil {
                next.slots[si].gotStop()
            }
        }
    }
}

/// AI 重排時沒排進去、收進下次再來的站，上面寫的原因
let REPLAN_AI_SEED_WHY: String = "AI 重排時沒有排進去"

/// 整趟重排之後，提示條要接著講的
struct ReplanSaid: Equatable, Sendable {
    /// 幾站留在原位。沒有是空字串
    var kept: String = ""
    /// 哪幾站放進下次再來、哪幾站的「訂好了」拿掉了。都沒有是空字串
    var lost: String = ""
}

private func replanNames(_ names: [String]) -> String {
    return names.map { (n: String) -> String in "「\(n)」" }.joined(separator: "、")
}

/// 標訂好的站，去的日期變了或不在 next 裡，勾拿掉（票和訂位綁日期，跟 giveChecks 同一條規則）；日期沒變的留著。
/// 去過的不動。回提示條那一句，沒有拿掉是空字串。整趟重排、行程設定只改日期都用這個
func dropMovedBooks(_ d: inout AppState, _ old: Trip, _ next: Trip) -> String {
    let was: [String: String] = bookVisits(old)
    let now: [String: String] = bookVisits(next)
    var names: [String] = []
    for x in allItems(old) where x.it.status != .pulled {
        let key: String = bookKey(x.it.id)
        if d.checks[key] != true || was[key] == now[key] { continue }
        // 整個拿掉，不是記成 false：applyUndo 靠這個認出是這一步拿掉的
        d.checks.removeValue(forKey: key)
        names.append(x.it.n)
    }
    if names.isEmpty { return "" }
    return "\(replanNames(names))不在原本那天了，「訂好了」的勾拿掉了，訂位記得改。"
}

/// 把 replanTrip 排好的 next 換上去。old 裡該留著、但 next 放不下的站，連照片、那一句、位置、連結整站放進下次再來。
/// 訂好的勾照 dropMovedBooks。
/// 整趟重排都要走這裡，不要自己寫 d.trip = next。呼叫端用 act(undoable: true) 包起來，勾也退得回去（applyUndo）。
/// byAI 是 AI 重排（buildWholeTrip 排的那一版）：到離時間沒變，收進下次再來的原因是 AI 這次沒排它，字要換；
/// AI 自己加的站被換掉不收（那不是他挑的，收了下次再來會塞滿）；
/// AI 照名字排回來的自己加的站先認回原本那一站（keepOwnByName），不收進下次再來、也不變成 AI 加的
func settleReplan(_ d: inout AppState, _ old: Trip, _ made: Trip, byAI: Bool = false) -> ReplanSaid {
    var next: Trip = made
    if byAI { keepOwnByName(old, &next) }
    let held: Set<String> = byAI ? tripHeldAI(old, d.checks) : tripHeld(old, d.checks)
    // 沒有資料的城市每一站都是他自己的，放不下的都要收進下次再來
    let own: Bool = !old.hasPack
    var kept: Int = 0
    var noDay: [String] = []
    var onRoad: [String] = []
    var skipped: [String] = []
    for x in allItems(old) where own || held.contains(x.it.id) {
        if findItem(next, x.it.id) != nil {
            if held.contains(x.it.id) { kept += 1 }
            continue
        }
        if byAI && x.it.ai == true && !held.contains(x.it.id) { continue }
        let gone: Bool = x.s.day > next.days
        var why: String = gone ? "天數改了，沒有那天了" : "到離時間改了，那個時段在路上"
        if byAI && !gone { why = REPLAN_AI_SEED_WHY }
        let seed: Seed = Seed(
            id: newId("s"), n: x.it.n, a: areaOf(x.it), why: why,
            stop: x.it, from: SeedFrom(day: x.s.day, part: x.s.part), city: old.cityNow.key
        )
        d.seeds.insert(seed, at: 0)
        if gone {
            noDay.append(x.it.n)
        } else if byAI {
            skipped.append(x.it.n)
        } else {
            onRoad.append(x.it.n)
        }
    }

    let unbooked: String = dropMovedBooks(&d, old, next)
    d.trip = next

    var out: ReplanSaid = ReplanSaid()
    if kept > 0 { out.kept = "\(kept) 站留在原位，其他重新排過。" }
    if !noDay.isEmpty { out.lost += "\(replanNames(noDay))原本那天沒有了，放進下次再來。" }
    if !onRoad.isEmpty { out.lost += "\(replanNames(onRoad))原本的時段在路上，放進下次再來。" }
    if !skipped.isEmpty { out.lost += "\(replanNames(skipped))AI 這次沒排，放進下次再來。" }
    out.lost += unbooked
    return out
}

/* ---------- 只重排一天 ---------- */

/// 只重排一天最多試幾版
private let REPLAN_DAY_TRIES: Int = 8

/// 使用者自己挑進來、但沒有標 mine 的站，「為什麼排這一站」是這幾句（Plan.swift 的 addKnown、addNearby，CardDeal.swift 的選牌）
private let REPLAN_OWN_WHY: Set<String> = ["你自己加進來的", "你從「附近還有什麼」排進來的", CARD_WHY]

/// 使用者自己加進來的站：自己打的、貼連結的、自己從清單或附近挑進來的。AI 加的、手機排的不算
func stopOwnAdded(_ it: Stop) -> Bool {
    return it.mine == true || it.link != nil || REPLAN_OWN_WHY.contains(it.why)
}

/// 使用者自己在這一站寫過東西：幾點到、備註、標了要先訂、訂的時間、那一句、照片。
/// 重排換掉的話這些會跟著不見，所以哪個城市、誰加的都不動（2026-12-29，驗收 N1）
func stopWritten(_ it: Stop) -> Bool {
    // markNeed 會連 b 一起記；AI 說要先訂的只有 mustBook，還是可以換掉
    if it.mustBook == true && it.b == true { return true }
    if !(it.photos ?? []).isEmpty { return true }
    let words: [String?] = [it.clock, it.memo, it.bookAt, it.say]
    return words.contains { (w: String?) -> Bool in !(w ?? "").isEmpty }
}

/// 重排時不動的站：鎖住的、標訂好的、自己加的、拔起來的。重排這一天、整趟重排（tripHeld）、下雨換室內都看這個。
/// 自己加的包括「換一個」換上的（swaps，下雨換室內按了換上的也算）、從下次再來排回來的（back）。checks 是 AppState.checks。
/// 自己寫過東西的也不動（stopWritten），每個城市一樣。
/// 沒有資料的城市每一站都是自己加的，自己加的照樣可以換位置，不然重排什麼都不會動；
/// 名字寫了時刻的（晴空塔 10:00）是約好的，不動
func dayHeld(_ t: Trip, _ day: Int, _ checks: [String: Bool]) -> Set<String> {
    var out: Set<String> = []
    for x in dayStops(t, day) {
        let it: Stop = x.it
        let booked: Bool = checks[bookKey(it.id)] == true
        let added: Bool = it.mine == true || it.link != nil || REPLAN_OWN_WHY.contains(it.why)
        let own: Bool = t.hasPack && (added || it.swaps > 0 || it.back == true)
        let timed: Bool = !t.hasPack && nameHasClock(it.n)
        if stopLocked(it) || booked || own || timed || stopWritten(it) || it.status == .pulled { out.insert(it.id) }
    }
    return out
}

/// 請 AI 換站（重排一天、下雨）時不動的站：dayHeld 的，加上每個城市自己加的、自己挑的、從下次再來排回來的、名字寫了時刻的。
/// 手機規則在別的城市只換順序，所以 dayHeld 讓自己加的也能動；AI 會換成別的地方，少了這幾樣，他加的站會被換掉。
/// 手機規則照舊用 dayHeld，不要改用這個
func dayHeldAI(_ t: Trip, _ day: Int, _ checks: [String: Bool]) -> Set<String> {
    var out: Set<String> = dayHeld(t, day, checks)
    for x in dayStops(t, day) {
        let it: Stop = x.it
        let added: Bool = it.mine == true || it.link != nil || REPLAN_OWN_WHY.contains(it.why)
        if added || it.swaps > 0 || it.back == true || nameHasClock(it.n) { out.insert(it.id) }
    }
    return out
}

/// 這一天可以重排的時段（t.slots 的位置）：不在路上、使用者有空、還沒過
func replanOpen(_ t: Trip, _ day: Int, _ now: TripNow?) -> [Int] {
    return t.slots.indices.filter { (i: Int) -> Bool in
        let s: Slot = t.slots[i]
        return s.day == day && s.off != true && !partBusy(t, day, s.part) && !slotPast(now, day, s.part)
    }
}

/// 更多裡要不要有「重排這一天」：還有沒過的時段才有
func canReplanDay(_ t: Trip, _ day: Int, _ now: TripNow?) -> Bool {
    return !replanOpen(t, day, now).isEmpty
}

/// 只產這一天用的短行程：日期對著真的那一天，前後各一天整天在路上，不會先把候選用掉。
/// at 是這一天在短行程裡的第幾天。第一天還是第一天、最後一天還是最後一天，照樣只排小地方
private func replanDraft(_ t: Trip, _ day: Int) -> (draft: TripDraft, at: Int) {
    // 住處先換成那天早上住的那一間：天數是重編的，stays、busy 的第幾天對不上，都清掉（沒空的時段在 replanOpen 擋）
    var d: TripDraft = draftOf(tripAt(t, day, .start))
    d.stays = nil
    d.busy = nil
    if day != 1 { d.early = nil }
    // 飛機只跟最後一天有關
    if day != t.days { d.depart = nil }
    // 慶祝的那一餐只在行程正中間那天（跟 generate 同一個算法）
    let treatDay: Int = Int((Double(t.days) / 2).rounded(.up))
    if treatDay != day {
        d.tweaks = (t.tweaks ?? []).filter { (k: Tweak) -> Bool in k != .treat }
    }
    if t.days <= 1 { return (draft: d, at: 1) }
    if day == 1 {
        d.days = 2
        d.leave = .am
        return (draft: d, at: 1)
    }
    if !t.start.isEmpty { d.start = addDays(t.start, day - 2) }
    d.arrive = .eve
    if day == t.days {
        d.days = 2
        return (draft: d, at: 2)
    }
    d.days = 3
    d.leave = .am
    return (draft: d, at: 2)
}

/// 整趟排的時候，這一天是不是排輕一點、不放主要景點的那天（跟 generate 的 lightDay 同一個算法）
private func replanLight(_ t: Trip, _ day: Int, _ st: Settings) -> Bool {
    if day <= 1 || day >= t.days { return false }
    let full: Int = day - 2
    return tripSettings(st, t.tweaks).pace == .fast ? full % 6 == 5 : full % 3 == 2
}

/// 把 fresh 第 at 天的站放進 old 的第 day 天。held 不動，open 以外的時段不動。
/// 新的排不滿的時段，用那個時段原本的站補回來，不會越排越少
private func replanMerge(
    _ old: Trip, _ day: Int, _ open: [Int], _ held: Set<String>, _ fresh: Trip, _ at: Int
) -> Trip {
    var next: Trip = old
    var room: ReplanRoom = ReplanRoom()
    for x in dayStops(old, day) where held.contains(x.it.id) { room.use(x.it, x.s.part) }
    let edge: Bool = day == 1 || day == old.days
    var rests: [Int: Bool] = [:]
    for si in open {
        let part: Part = old.slots[si].part
        let from: Slot? = slotAt(fresh, at, part).map { (i: Int) -> Slot in fresh.slots[i] }
        rests[si] = from?.rest ?? false
        next.slots[si].items = replanFill(old.slots[si].items, held, from?.items ?? [], part, &room)
    }
    var placed: Set<String> = usedIds(next)
    // 這天已經有同一組的（「挑一間」拆成的那幾間）就不補，免得一天兩個很像的
    var groups: Set<String> = Set<String>(dayStops(next, day).map { (x: Found) -> String in placeGroup(x.it.id) })
    for si in open {
        let part: Part = old.slots[si].part
        for it in old.slots[si].items where next.slots[si].items.count < old.slots[si].items.count {
            if placed.contains(it.id) || groups.contains(placeGroup(it.id)) { continue }
            if !room.fits(it, part) || (edge && isBig(it)) { continue }
            let hasEat: Bool = next.slots[si].items.contains { (x: Stop) -> Bool in x.c == .eat }
            if it.c == .eat && hasEat { continue }
            if closedOnTripDay(old.start, day, it.id, closedByFacts) != nil { continue }
            if closedAtTripPart(old.start, day, part, it.id, partClosedByFacts) != nil { continue }
            next.slots[si].items.append(it)
            room.use(it, part)
            placed.insert(it.id)
            groups.insert(placeGroup(it.id))
        }
        // 這個時段的站沒變，留白也不動
        if next.slots[si].items != old.slots[si].items {
            next.slots[si].clearRest()
            if next.slots[si].items.isEmpty || rests[si] == true { next.slots[si].leftEmpty() }
        }
    }
    return next
}

/// 這一版好不好，越小越好：跟別天去同一帶、離這天不動的站太遠、又排回原本那幾站、站變少，都扣分
private func replanScore(_ old: Trip, _ next: Trip, _ day: Int, _ held: Set<String>) -> Int {
    var elsewhere: Set<AreaKey> = []
    for x in allItems(old) where x.s.day != day {
        if let a = x.it.a { elsewhere.insert(a) }
    }
    var near: Set<AreaKey> = []
    for x in dayStops(old, day) where held.contains(x.it.id) {
        guard let a = x.it.a else { continue }
        near.insert(a)
        near.formUnion(ADJ[a] ?? [])
    }
    let was: Set<String> = Set<String>(dayStops(old, day).map { (x: Found) -> String in x.it.id })
    let stops: [Found] = dayStops(next, day)
    var out: Int = max(0, was.count - stops.count) * 3
    for x in stops where !held.contains(x.it.id) {
        if was.contains(x.it.id) { out += 1 }
        guard let a = x.it.a else { continue }
        if near.contains(a) { continue }
        if !near.isEmpty { out += 2 }
        if elsewhere.contains(a) { out += 1 }
    }
    return out
}

/// 已經過了的時段裡還沒去的站，照原本的順序搬到 open（t.slots 的位置）裡第一個放得下的時段，
/// 接在那一段去過的站後面（跟 pastMoveAll 同一個放法）。回搬了的站的代號。
/// 不搬的：held 的（鎖住、訂好、自己加的、寫過東西的）、去過的、住的地方、沒空的時段裡的。
/// 一段已經排滿、那個時段不開、主要景點只剩晚上、那一段已經有吃的又是吃的：試下一段，都不行就留在原位
private func replanLate(
    _ t: inout Trip, _ day: Int, _ now: TripNow?, _ open: [Int], _ held: Set<String>, _ st: Settings
) -> [String] {
    let late: [Found] = dayStops(t, day).filter { (x: Found) -> Bool in
        if !slotPast(now, day, x.s.part) || partBusy(t, day, x.s.part) { return false }
        return x.it.status != .pulled && !held.contains(x.it.id) && !stopIsStay(t, x.it)
    }
    if late.isEmpty { return [] }
    let cap: Int = wholePartMax(st)
    var put: [Int: Int] = [:]
    var out: [String] = []
    for x in late {
        let to: Int? = open.first { (si: Int) -> Bool in
            let slot: Slot = t.slots[si]
            if slot.items.count >= cap || (isBig(x.it) && slot.part == .eve) { return false }
            let hasEat: Bool = slot.items.contains { (it: Stop) -> Bool in it.c == .eat }
            if x.it.c == .eat && hasEat { return false }
            return closedAtTripPart(t.start, day, slot.part, x.it.id, partClosedByFacts) == nil
        }
        guard let si = to else { continue }
        t.slots[x.si].items.removeAll { (it: Stop) -> Bool in it.id == x.it.id }
        if t.slots[x.si].items.isEmpty { t.slots[x.si].leftEmpty() }
        let last: Int? = t.slots[si].items.lastIndex { (it: Stop) -> Bool in it.status == .pulled }
        let first: Int = last.map { (i: Int) -> Int in i + 1 } ?? 0
        let done: Int = put[si] ?? 0
        // 換了時段，自己寫的幾點到就不對了（跟自己移站同一條規則）
        t.slots[si].items.insert(withoutClock(x.it), at: first + done)
        t.slots[si].gotStop()
        put[si] = done + 1
        out.append(x.it.id)
    }
    return out
}

/// 重排好那一句後面接的：幾站從過了的時段移到後面。沒有是空字串
private func replanLateTail(_ n: Int) -> String {
    return n > 0 ? "，還沒去的 \(n) 站移到後面的時段" : ""
}

/// 沒有別的可以換、只把還沒去的站往後移時，提示條那一句
private func replanLateOnly(_ day: Int, _ n: Int) -> String {
    return "第 \(day) 天還沒去的 \(n) 站移到後面的時段，其他沒有動。"
}

/// 只重排第 day 天，回提示條那一句。別天、dayHeld 的站都不動；已經過了的時段裡去過的不動，
/// 還沒去的搬到還沒過的時段（replanLate）；新的站不跟別天、順路清單、
/// 下次再來重複，那天不開的不排。條件照這趟自己的（tripOwnSettings）。
/// 選牌時沒留的（Trip.unpicked）也不排；這樣一站新的都排不出來，才放寬再試一輪，真的放了就在那一句裡講。
/// 沒有別的可以排就不動 d，只回原因。呼叫端先在複本上試，行程真的變了才用 act(undoable: true) 換上去
func replanDay(
    _ d: inout AppState, _ day: Int, _ now: TripNow?, rnd: () -> Double = { Double.random(in: 0..<1) }
) -> String? {
    guard let before = d.trip, day >= 1, day <= before.days else { return nil }
    var old: Trip = before
    let all: [Int] = replanOpen(old, day, now)
    if all.isEmpty { return "第 \(day) 天沒有還能排的時段，沒有動。" }
    let open: [Int] = all.filter { (i: Int) -> Bool in !saidRest(old, day, old.slots[i].part) }
    if open.isEmpty { return "第 \(day) 天你說過要留白，沒有動。" }
    var held: Set<String> = dayHeld(old, day, d.checks)
    // 過了的時段裡還沒去的站先搬到還沒過的時段（2026-12-30，跟 dayAskOf 同一個意思）。搬過去的這次不換掉；
    // 放不下的、去過的、原本就不動的照舊留在原位。下面的 old 是搬好之後的樣子，before 才是原本的
    let late: [String] = replanLate(&old, day, now, open, held, tripSettings(tripOwnSettings(d), old.tweaks))
    held.formUnion(late)
    for x in dayStops(old, day) where slotPast(now, day, x.s.part) || partBusy(old, day, x.s.part) {
        held.insert(x.it.id)
    }
    if !old.hasPack {
        let said: String = ownReplanDay(&d, old, day, open, held)
        if late.isEmpty || d.trip != before { return said + replanLateTail(late.count) }
        d.trip = old
        return replanLateOnly(day, late.count)
    }

    var ids: Set<String> = []
    var names: [String] = old.pool ?? []
    var free: Set<String> = []
    var big: Int = 0
    for x in allItems(old) {
        if x.s.day == day && !held.contains(x.it.id) {
            free.insert(x.it.id)
            continue
        }
        if x.s.day == day && isBig(x.it) { big += 1 }
        ids.insert(x.it.id)
        names.append(x.it.n)
        names.append(x.it.kr)
    }
    for s in d.seeds {
        names.append(s.n)
        guard let it = s.stop else { continue }
        ids.insert(it.id)
        names.append(it.kr)
    }
    var avoid: Set<String> = replanTaken(ids, names)
    let st: Settings = tripOwnSettings(d)
    // 本來就排輕的那天，或不動的站已經有 2 個主要景點：只挑小地方
    if big >= 2 || replanLight(old, day, st) {
        for p in PLACES where p.s == .L { avoid.insert(p.id) }
    }
    let visited: [String: Int] = visitedOf(d.baskets)
    let plan: (draft: TripDraft, at: Int) = replanDraft(old, day)
    let unpicked: Set<String> = Set<String>(old.unpicked ?? [])
    let rounds: [Set<String>] = unpicked.isEmpty ? [unpicked] : [unpicked, []]

    var best: Trip? = nil
    var bestScore: Int = 0
    var bestMin: Int = 0
    for passed in rounds where best == nil {
        let cards: CardPicks = CardPicks(skip: passed)
        for i in 0..<REPLAN_DAY_TRIES {
            // 一半的版本連這天原本的站都不排，才換得到新的；另一半可以排回來，免得候選不夠
            let skip: Set<String> = i % 2 == 0 ? avoid.union(free) : avoid
            let fresh: Trip = generate(plan.draft, st, true, rnd, visited: visited, avoid: skip, cards: cards)
            let next: Trip = replanMerge(old, day, open, held, fresh, plan.at)
            let isNew: Bool = dayStops(next, day).contains { (x: Found) -> Bool in
                return !free.contains(x.it.id) && !held.contains(x.it.id)
            }
            if !isNew { continue }
            let score: Int = replanScore(old, next, day, held)
            // 一樣好的，路上花的時間少的先。這裡照直線估：同樣的行程要排出同樣的結果，不看班表
            let minutes: Int = routeMinutes(next, st, day, rough: true) ?? Int.max
            if best == nil || score < bestScore || (score == bestScore && minutes < bestMin) {
                best = next
                bestScore = score
                bestMin = minutes
            }
        }
    }
    guard let done = best else {
        if late.isEmpty { return "附近沒有別的可以換了，第 \(day) 天沒有動。" }
        // 沒有新的站可以換，還沒去的那幾站照樣往後移
        d.trip = old
        return replanLateOnly(day, late.count)
    }
    d.trip = done
    var was: [String: Part] = [:]
    for x in dayStops(before, day) { was[x.it.id] = x.s.part }
    let still: Int = dayStops(done, day).filter { (x: Found) -> Bool in was[x.it.id] == x.s.part }.count
    let head: String = still > 0 ? "第 \(day) 天重排好了，\(still) 站沒動" : "第 \(day) 天重排好了"
    let said: String = head + replanLateTail(late.count)
    let back: [String] = dayStops(done, day).filter { (x: Found) -> Bool in
        return unpicked.contains(x.it.id) && was[x.it.id] == nil
    }.map { (x: Found) -> String in x.it.n }
    if back.isEmpty { return said }
    let what: String = back.count <= 2 ? replanNames(back) : " \(back.count) 站"
    return said + "。沒有別的可以排，放了你選牌時沒留的\(what)"
}

/* ---------- 換之前先列出會換掉誰 ---------- */

/// 重排好、還沒換上去的一版。排法有亂數：列給使用者看的、按了確定換上去的都是 next 這一版，不再排一次
struct ReplanReady: Identifiable {
    let id: UUID = UUID()
    /// 排的時候的行程、勾、現在幾點。按確定時變了，這一版就不能用（replanStill）
    let before: Trip
    let checks: [String: Bool]
    let at: TripNow?
    let next: Trip
    /// 會從這趟拿掉的站，照行程順序
    let gone: [Found]
    /// 換好之後提示條那一句。整趟重排的話是 settleReplan 換的時候才講，這裡是 nil
    let said: String?
    /// 換上的站，在 next 裡的位置
    var fresh: [Found] = []
    /// 留著、換了時段的。手機排的不列
    var moved: [ReplanMove] = []
    /// AI 提了、手機沒排的，和為什麼
    var cut: [String] = []
}

/// 留在同一天、換了時段的一站
struct ReplanMove: Identifiable, Hashable, Sendable {
    let id: String
    let n: String
    let from: Part
    let to: Part
}

/// next 裡有、old 裡沒有的站，照行程順序
func replanFresh(_ old: Trip, _ next: Trip) -> [Found] {
    let had: Set<String> = usedIds(old)
    return allItems(next).filter { (x: Found) -> Bool in !had.contains(x.it.id) }
}

/// 重排之後不在這趟裡的站，照行程順序。收進下次再來的不算（那幾站 settleReplan 會講）；
/// 新的一版有同名的地方也不算（AI 加的站代號不一樣，換成資料包裡那一筆，看起來還在）
func replanGone(_ before: AppState, _ after: AppState) -> [Found] {
    guard let old = before.trip, let next = after.trip else { return [] }
    let hadSeeds: Set<String> = Set<String>(before.seeds.map { (s: Seed) -> String in s.id })
    var kept: Set<String> = usedIds(next)
    for s in after.seeds where !hadSeeds.contains(s.id) {
        if let it = s.stop { kept.insert(it.id) }
    }
    // 同名的一站只抵一站：同一個地方可以排兩次（下午排隊、晚上看演唱會）
    let had: Set<String> = usedIds(old)
    var names: [String: Int] = [:]
    for x in allItems(next) where !had.contains(x.it.id) { names[x.it.n, default: 0] += 1 }
    var out: [Found] = []
    for x in allItems(old) where !kept.contains(x.it.id) {
        if let n = names[x.it.n], n > 0 {
            names[x.it.n] = n - 1
        } else {
            out.append(x)
        }
    }
    return out
}

/// 重排之後這趟多出來的站，照行程順序。跟 replanGone 對著算：本來就有同名地方的不算換上，
/// 所以（原本的站數 − 拿掉 − 收進下次再來 ＋ 換上）就是新的站數
func replanAdded(_ before: AppState, _ after: AppState) -> [Found] {
    guard let old = before.trip, let next = after.trip else { return [] }
    let still: Set<String> = usedIds(next)
    var names: [String: Int] = [:]
    for x in allItems(old) where !still.contains(x.it.id) { names[x.it.n, default: 0] += 1 }
    var out: [Found] = []
    for x in replanFresh(old, next) {
        if let n = names[x.it.n], n > 0 {
            names[x.it.n] = n - 1
        } else {
            out.append(x)
        }
    }
    return out
}

/// 「拿掉 11 站、換上 12 站」。整趟重排確認那張的標題和換完的提示條共用；是 0 的那一半不寫
func replanCountText(gone: Int, fresh: Int) -> String {
    var bits: [String] = []
    if gone > 0 { bits.append("拿掉 \(gone) 站") }
    if fresh > 0 { bits.append("換上 \(fresh) 站") }
    return bits.joined(separator: "、")
}

/// 列出來之後、按確定之前，行程、勾、現在的時段都沒變：那一版還能用
func replanStill(_ d: AppState, _ ready: ReplanReady, _ now: TripNow?) -> Bool {
    return d.trip == ready.before && d.checks == ready.checks
        && ready.at?.day == now?.day && ready.at?.part == now?.part
}

/// 按確定時行程已經變了
let REPLAN_STALE: String = "行程剛剛有改過，這次沒有重排。要的話再按一次。"
