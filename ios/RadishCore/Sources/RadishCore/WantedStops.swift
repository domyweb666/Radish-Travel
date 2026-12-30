// 「下次再來」接到下一趟：開新的一趟先排這些站；收起一趟之後，排了沒去的可以留到下次。
// 2026-12-23 加的。排法本身在 PlanGenerate.swift（generate 的 want），畫面在 StartTrip.swift、HarvestSheet.swift。
import Foundation

/// 比所有喜好加起來都大，放在下次再來的一定先挑
let WANT_BONUS: Double = 100

/// 為什麼排這一站。退回下次再來時也記這一句，「回去改條件」再排才認得出是上一版排進去的（wantedIds）
let WANT_WHY: String = "你放在「下次再來」的"

/// 想先排、但那一版排不進去的，留在下次再來時記這一句。「回去改條件」加了天數，還要再試一次
let WANT_LEFT_WHY: String = "上次排不進去"

/// 開一趟要先排的地點代號。資料包裡沒有的（自己加的、AI 加的）不自動排，留在清單上；
/// 以前去過的也不自動排，放在清單上可能是去之前的事。
/// sameTrip 是「回去改條件」再排同一趟：只有上一版從下次再來排進去的、想排但排不進去的才算，剛說這次不想去的不能又排回來
func wantedIds(_ d: AppState, sameTrip: Bool) -> Set<String> {
    let visited: [String: Int] = visitedOf(d.baskets)
    let known: Set<String> = Set<String>(PLACES.map { (p: Place) -> String in p.id })
    var out: Set<String> = []
    for seed in d.seeds {
        guard let id = seed.stop?.id, known.contains(id), visited[id] == nil else { continue }
        if sameTrip && seed.why != WANT_WHY && seed.why != WANT_LEFT_WHY { continue }
        out.insert(id)
    }
    return out
}

/// 排好之後：排進去的站接回原本的照片、那一句、連結，從下次再來拿掉。
/// 標成使用者自己挑的（back），之後換一版、重排都不動它。回接在「排好了。」後面的那一句，沒有要講的是空字串
func settleWanted(_ d: inout AppState, _ trip: inout Trip, _ want: Set<String>) -> String {
    if want.isEmpty { return "" }
    var names: [String] = []
    var placed: Set<String> = []
    for si in trip.slots.indices {
        for ii in trip.slots[si].items.indices {
            let id: String = trip.slots[si].items[ii].id
            if !want.contains(id) { continue }
            let seed: Seed? = d.seeds.first { (x: Seed) -> Bool in x.stop?.id == id }
            guard let old = seed?.stop else { continue }
            trip.slots[si].items[ii].say = old.say
            trip.slots[si].items[ii].photos = old.photos
            trip.slots[si].items[ii].link = old.link
            trip.slots[si].items[ii].back = true
            names.append(trip.slots[si].items[ii].n)
            placed.insert(id)
        }
    }
    for i in d.seeds.indices {
        guard let id = d.seeds[i].stop?.id, want.contains(id), !placed.contains(id) else { continue }
        d.seeds[i].why = WANT_LEFT_WHY
    }
    if names.isEmpty { return wantedSaid(names, all: want.count) }
    d.seeds.removeAll { (x: Seed) -> Bool in
        guard let id = x.stop?.id else { return false }
        return placed.contains(id)
    }
    return wantedSaid(names, all: want.count)
}

/// 排進去了哪幾站、還有沒有剩的。all 是一共想先排幾站
private func wantedSaid(_ names: [String], all: Int) -> String {
    if names.isEmpty { return "「下次再來」的這趟排不進去，還留著。" }
    let what: String = names.count <= 2 ? leftNames(names) : " \(names.count) 站"
    let rest: String = names.count < all ? "，其他的還留著。" : "。"
    return "「下次再來」的\(what)排進去了\(rest)"
}

/* ---------- 每個城市都用的那一份：照名字認，不只認資料包的代號 ---------- */

/// 開一趟要先排的那幾筆，照下次再來的順序。排得進這個城市（seedFits）、沒去過、沒說過以後不排的才算，同名的只留一筆。
/// 一次最多送 WHOLE_BASKET_MAX 筆給 AI，多的留在清單上。sameTrip 的意思跟 wantedIds 一樣
func wantedSeeds(_ d: AppState, _ t: Trip, sameTrip: Bool) -> [Seed] {
    var been: Set<String> = []
    for b in d.baskets {
        // 舊的沒有存行程，那時候只有首爾
        let here: Bool = b.trip.map { (x: Trip) -> Bool in x.cityNow.key == t.cityNow.key } ?? t.hasPack
        if !here { continue }
        for it in b.items {
            if let id = it.id { been.insert("id:" + id) }
            been.insert("n:" + wholeKey(it.n))
        }
    }
    let visited: [String: Int] = visitedOf(d.baskets)
    var out: [Seed] = []
    var names: Set<String> = []
    for seed in d.seeds {
        if out.count >= WHOLE_BASKET_MAX { break }
        if sameTrip && seed.why != WANT_WHY && seed.why != WANT_LEFT_WHY { continue }
        let key: String = wholeKey(seed.n)
        if key.isEmpty || names.contains(key) || been.contains("n:" + key) { continue }
        if !seedFits(seed, t) { continue }
        if let it = seed.stop {
            if been.contains("id:" + it.id) || visited[it.id] != nil || banned(it, d.settings) { continue }
        }
        names.insert(key)
        out.append(seed)
    }
    return out
}

/// 手機自己排的時候會先排的：wants 裡資料包有的那幾站的地點代號
func wantedPack(_ d: AppState, _ wants: [String]) -> Set<String> {
    let known: Set<String> = Set<String>(PLACES.map { (p: Place) -> String in p.id })
    let ids: [String] = d.seeds.compactMap { (x: Seed) -> String? in
        guard wants.contains(x.id), let id = x.stop?.id, known.contains(id) else { return nil }
        return id
    }
    return Set<String>(ids)
}

/// AI 排的這一站是不是下次再來的那一筆：代號一樣，或名字、當地名稱一樣
private func seedIs(_ seed: Seed, _ it: Stop) -> Bool {
    if let old = seed.stop {
        if old.id == it.id { return true }
        if !old.kr.isEmpty && !it.kr.isEmpty && wholeKey(old.kr) == wholeKey(it.kr) { return true }
    }
    return wholeKey(seed.n) == wholeKey(it.n)
}

/// AI 排好整趟之後：下次再來裡排進去的接回原本的照片、那一句、連結，標成使用者自己挑的，從下次再來拿掉。
/// 使用者那一筆有位置的，連位置、誰加的都用他那一筆，不用 AI 估的。wants 是送出去的那幾筆（Trip.wants）。
/// 要在換上新的一趟的同一個 act 裡叫，復原才會一起回來。回接在「排好了。」後面的那一句，沒有要講的是空字串
func settleBasket(_ d: inout AppState, _ t: inout Trip, _ wants: [String]) -> String {
    let asked: [Seed] = d.seeds.filter { (x: Seed) -> Bool in wants.contains(x.id) }
    if asked.isEmpty { return "" }
    var names: [String] = []
    var gone: Set<String> = []  // 排進去的那幾筆
    var used: Set<String> = []  // 認過的站，兩筆不會認到同一站
    for seed in asked {
        let hit: Found? = allItems(t).first { (x: Found) -> Bool in
            return !used.contains(x.it.id) && x.it.status != .pulled && seedIs(seed, x.it)
        }
        guard let hit else { continue }
        var it: Stop = hit.it
        let was: String = it.id
        if let old = seed.stop {
            if it.ai == true && old.lat != nil && old.lng != nil && findItem(t, old.id) == nil {
                var mine: Stop = old
                mine.s = it.s
                mine.why = it.why
                mine.go = it.go
                mine.goFrom = it.goFrom
                mine.status = .kept
                // 鎖住、訂的時間是上一趟的
                mine.lock = nil
                mine.bookAt = nil
                mine.clock = nil
                it = mine
            } else {
                it.say = old.say
                it.photos = old.photos
                it.link = old.link
            }
        }
        it.back = true
        for si in t.slots.indices {
            for ii in t.slots[si].items.indices {
                if t.slots[si].items[ii].id == was {
                    t.slots[si].items[ii] = it
                } else if t.slots[si].items[ii].goFrom == was {
                    t.slots[si].items[ii].goFrom = it.id
                }
            }
        }
        if it.lat != nil {
            let name: String = hit.it.n
            t.planNotes?.noSpot.removeAll { (x: String) -> Bool in x == name }
        }
        used.insert(it.id)
        gone.insert(seed.id)
        names.append(it.n)
    }
    for i in d.seeds.indices where wants.contains(d.seeds[i].id) && !gone.contains(d.seeds[i].id) {
        d.seeds[i].why = WANT_LEFT_WHY
    }
    d.seeds.removeAll { (x: Seed) -> Bool in gone.contains(x.id) }
    return wantedSaid(names, all: asked.count)
}

/* ---------- 叫不到 AI：手機自己排 ---------- */

/// 手機排好的那一句。沒有問 AI 要寫明
let PHONE_PLAN_SAID: String = "手機排好了，沒有問 AI。"

/// 現在這趟還是空的、城市有整理好的資料：手機照規則排一版換上去。開一趟叫不到 AI、「先用手機排一版」都走這裡。
/// 這趟寫的、選的都留著。回「下次再來」排進去了哪幾站（沒有要講的是空字串）；不能排是 nil，什麼都不動
func phonePlan(_ d: inout AppState) -> String? {
    guard let old = d.trip, old.hasPack, allItems(old).isEmpty else { return nil }
    let want: Set<String> = wantedPack(d, old.wants ?? [])
    let made: Trip = generate(draftOf(old), d.settings, visited: visitedOf(d.baskets), want: want)
    var next: Trip = old
    next.slots = made.slots
    keepSaidRests(old, &next)
    next.planBy = PlanBy.app
    next.planMark = nil
    next.planTweaks = old.tweaks ?? []
    next.planNotes = nil
    let said: String = settleWanted(&d, &next, want)
    d.trip = next
    d.settingsDirty = false
    return said
}

/// 換掉的站收進下次再來時寫的原因：「換一個」、下雨換室內、聊天請 AI 換的
let SWAPPED_WHY: String = "你換成別的了"
let RAIN_SWAPPED_WHY: String = "下雨換掉的"
let TALK_SWAPPED_WHY: String = "用講的改行程時換掉的"

/// 開一趟時寫的「這趟特別想要的」那句有沒有點名這一站：那句裡有它的名字或當地名稱（空白、標點、全形半形不算）。
/// 只有一個字的名字不算，太容易碰巧對到
func wishNames(_ t: Trip?, _ it: Stop) -> Bool {
    guard let wish = t?.wish, !wish.isEmpty else { return false }
    let text: String = wholeKey(wish)
    for raw in [stopBareName(it.n), it.kr] {
        let key: String = wholeKey(raw)
        if key.count >= 2 && text.contains(key) { return true }
    }
    return false
}

/// 被換掉的站要不要收進下次再來：自己加的、從下次再來排回來的、開一趟時點名要的。
/// AI 加的、手機排的被換掉不收（那不是他挑的，收了下次再來會塞滿）
func swappedKeeps(_ t: Trip?, _ old: Stop) -> Bool {
    return old.back == true || stopOwnAdded(old) || wishNames(t, old)
}

/// 聊天那條路手上只有 seeds：換掉的那一站該收的話收進下次再來，回有沒有收。t 是這一趟，old 是換掉之前的那一站
@discardableResult
func keepSwapped(_ seeds: inout [Seed], _ t: Trip, _ old: Stop, why: String, from: SeedFrom? = nil) -> Bool {
    if !swappedKeeps(t, old) { return false }
    if seeds.contains(where: { (x: Seed) -> Bool in x.stop?.id == old.id }) { return false }
    let seed: Seed = Seed(
        id: newId("s"), n: old.n, a: areaOf(old), why: why, stop: old, from: from, city: t.cityNow.key)
    seeds.insert(seed, at: 0)
    return true
}

/// 「換一個」、下雨換室內換掉的站：自己加的、從下次再來排回來的、開一趟時點名要的，放進下次再來，
/// 照片和那一句才不會跟著不見（swappedKeeps）。old 是換掉之前的那一站，d.trip 是換好之後的
func returnSwapped(_ d: inout AppState, _ old: Stop, why: String = SWAPPED_WHY) {
    if !swappedKeeps(d.trip, old) || hasSeed(d, old.id) { return }
    let seed: Seed = Seed(id: newId("s"), n: old.n, a: areaOf(old), why: why, stop: old, city: d.trip?.cityNow.key)
    d.seeds.insert(seed, at: 0)
}

/// 這一版不要了：從下次再來排回來的站退回去
func returnWanted(_ d: inout AppState, _ trip: Trip) {
    for x in allItems(trip).reversed() where x.it.back == true && x.it.status != .pulled {
        if hasSeed(d, x.it.id) { continue }
        d.seeds.insert(Seed(id: newId("s"), n: x.it.n, a: areaOf(x.it), why: WANT_WHY, stop: x.it), at: 0)
    }
}

private func hasSeed(_ d: AppState, _ id: String) -> Bool {
    return d.seeds.contains { (x: Seed) -> Bool in x.stop?.id == id }
}

/* ---------- 排了沒去的 ---------- */

/// 收起來的那一趟，排了沒去、可以問要不要留到下次的站。
/// 已經在下次再來、別趟排了或去過、說過以後不排的、住的地方，都不問
func leftToKeep(_ d: AppState, _ b: Basket) -> [Stop] {
    guard let trip = b.trip else { return [] }
    let visited: [String: Int] = visitedOf(d.baskets)
    var skip: Set<String> = []
    for t in [d.trip].compactMap({ (t: Trip?) -> Trip? in t }) + d.shelf.map({ (x: Shelved) -> Trip in x.trip }) {
        for x in allItems(t) { skip.insert(x.it.id) }
    }
    var out: [Stop] = []
    for x in basketLeft(b) {
        let it: Stop = x.it
        if skip.contains(it.id) || visited[it.id] != nil || hasSeed(d, it.id) { continue }
        if banned(it, d.settings) || stopIsStay(trip, it) { continue }
        skip.insert(it.id)
        out.append(it)
    }
    return out
}

/// 把排了沒去的放進下次再來。那一句和照片留在收起來的那一趟，不帶過去，兩邊才不會共用同一張照片。
/// 回提示條那一句；沒有東西可以留是 nil
@discardableResult
func keepLeft(_ d: inout AppState, _ basketId: String) -> String? {
    let found: Basket? = d.baskets.first { (b: Basket) -> Bool in b.id == basketId }
    guard let basket = found else { return nil }
    let left: [Stop] = leftToKeep(d, basket)
    if left.isEmpty { return nil }
    let seeds: [Seed] = left.map { (it: Stop) -> Seed in
        var stop: Stop = it
        stop.say = nil
        stop.photos = nil
        stop.lock = nil
        stop.bookAt = nil  // 上次訂的時間不帶到下一趟
        stop.clock = nil
        return Seed(id: newId("s"), n: it.n, a: areaOf(it), why: "上次排了沒去", stop: stop)
    }
    d.seeds.insert(contentsOf: seeds, at: 0)
    return "\(left.count) 站留到下次再來了。"
}

/// 留了之後那張卡剩下的一行。這趟沒去的一站都不在下次再來就是 nil
func leftKeptLine(_ d: AppState, _ b: Basket) -> String? {
    let kept: [Stop] = basketLeft(b).map { (x: Found) -> Stop in x.it }.filter { (it: Stop) -> Bool in hasSeed(d, it.id) }
    if kept.isEmpty { return nil }
    let head: String = "沒去的 \(kept.count) 站在「下次再來」，"
    // 資料包裡沒有的不自動排，不能講成會先排
    let known: Int = kept.filter { (it: Stop) -> Bool in
        return PLACES.contains { (p: Place) -> Bool in p.id == it.id }
    }.count
    if known == 0 { return head + "要自己排回去。" }
    if known < kept.count { return head + "下次開一趟會先排。自己加的要自己排回去。" }
    return head + "下次開一趟會先排。"
}

func leftNames(_ stops: [Stop]) -> String {
    return leftNames(stops.map { (it: Stop) -> String in it.n })
}

private func leftNames(_ names: [String]) -> String {
    return names.map { (n: String) -> String in "「\(n)」" }.joined(separator: "、")
}
