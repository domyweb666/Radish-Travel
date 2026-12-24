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
    if names.isEmpty { return "「下次再來」的這趟排不進去，還留著。" }
    d.seeds.removeAll { (x: Seed) -> Bool in
        guard let id = x.stop?.id else { return false }
        return placed.contains(id)
    }
    let what: String = names.count <= 2 ? leftNames(names) : " \(names.count) 站"
    let rest: String = placed.count < want.count ? "，其他的還留著。" : "。"
    return "「下次再來」的\(what)排進去了\(rest)"
}

/// 「換一個」換掉的是從下次再來排回來的站：放回下次再來，照片和那一句才不會跟著不見。old 是換掉之前的那一站
func returnSwapped(_ d: inout AppState, _ old: Stop) {
    if old.back != true || hasSeed(d, old.id) { return }
    d.seeds.insert(Seed(id: newId("s"), n: old.n, a: areaOf(old), why: "你換成別的了", stop: old), at: 0)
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
