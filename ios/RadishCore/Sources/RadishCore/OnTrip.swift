// 旅途中當下用的幾個動作（2026-12-30 客群模擬第三輪，.uiux/19-客群模擬第三輪-2026-12-30/6-釜山變卦.md）：
// 過了時段還沒去的站一次移到下一段或一次收進下次再來、附近找到的直接換掉下一站、同一站放到別天也去。
// 都是純函式，不連網；畫面在 Components/TripNextStop.swift、Sheets/NearbySheet.swift、Sheets/StopCopySheet.swift。
// 每一個都是改 AppState 的一步，呼叫端包在 store.act(undoable: true) 裡，可以復原。
import Foundation

/* ---------- 過了時段、還沒標去過的站 ---------- */

/// 還沒去的那幾站可以一次移到哪一段：今天從現在這一段起，第一個不在路上、他也沒說沒空的。
/// 不在旅途中、沒有這種站、後面沒有能排的時段是 nil
func pastMoveTarget(_ t: Trip, _ now: TripNow?) -> Part? {
    guard let n = now, !pastStops(t, n).isEmpty else { return nil }
    return PARTS.first { (p: Part) -> Bool in
        return !slotPast(n, n.day, p) && slotAt(t, n.day, p) != nil && !partBusy(t, n.day, p)
    }
}

/// 「都移到下午」：今天過了時段還沒去的站，照原本的順序放到下一段最前面（那一段去過的站後面）。
/// 自己寫的幾點到跟移站一樣清掉。回提示條那一句；沒有能移的是 nil、d 不動
func pastMoveAll(_ d: inout AppState, _ now: TripNow?) -> String? {
    guard var trip = d.trip, let n = now, let part = pastMoveTarget(trip, n) else { return nil }
    let stops: [Stop] = pastStops(trip, n).map { (x: Found) -> Stop in x.it }
    let ids: Set<String> = Set<String>(stops.map { (it: Stop) -> String in it.id })
    for si in trip.slots.indices where trip.slots[si].day == n.day && slotPast(n, n.day, trip.slots[si].part) {
        let before: Int = trip.slots[si].items.count
        trip.slots[si].items.removeAll { (it: Stop) -> Bool in ids.contains(it.id) }
        if trip.slots[si].items.count != before && trip.slots[si].items.isEmpty { trip.slots[si].leftEmpty() }
    }
    guard let to = slotAt(trip, n.day, part) else { return nil }
    let last: Int? = trip.slots[to].items.lastIndex { (it: Stop) -> Bool in it.status == .pulled }
    let at: Int = last.map { (i: Int) -> Int in i + 1 } ?? 0
    trip.slots[to].items.insert(contentsOf: stops.map(withoutClock), at: at)
    trip.slots[to].gotStop()
    d.trip = trip
    return "\(stops.count) 站移到今天\(PART[need: part])了。"
}

/// 「這幾站不去了」：今天過了時段還沒去的站都收進下次再來，照原本的順序。回提示條那一句；沒有是 nil、d 不動
func pastDropAll(_ d: inout AppState, _ now: TripNow?) -> String? {
    guard var trip = d.trip, let n = now else { return nil }
    let stops: [Found] = pastStops(trip, n)
    if stops.isEmpty { return nil }
    var seeds: [Seed] = d.seeds
    // seedOut 每次放最前面，倒著放進去順序才跟行程一樣
    for x in stops.reversed() {
        _ = seedOut(&trip, &seeds, x.it.id, "你說這次不去")
    }
    d.trip = trip
    d.seeds = seeds
    return "\(stops.count) 站放到下次再來了。"
}

/* ---------- 附近找到的，直接換掉下一站 ---------- */

/// 換掉的站收進下次再來時寫的原因
let LIVE_SWAP_WHY: String = "你換成附近的了"

/// 這一站是不是他自己放的：自己加的、貼了連結的、自己從附近或選牌挑的、從下次再來排回來的、自己換過的
func liveOwnStop(_ it: Stop) -> Bool {
    let picked: Bool = ["你自己加進來的", NEARBY_WHY, CARD_WHY].contains(it.why)
    return it.mine == true || it.link != nil || it.back == true || it.swaps > 0 || picked
}

/// 被換掉的那一站是他自己放的：收進下次再來。已經在裡面（別的規則放過了）就不放第二次。AI 加的不收
func liveKeepOwn(_ d: inout AppState, _ old: Stop, _ at: Slot, _ city: String) {
    if !liveOwnStop(old) { return }
    if d.seeds.contains(where: { (x: Seed) -> Bool in x.stop?.id == old.id }) { return }
    let seed: Seed = Seed(
        id: newId("s"), n: old.n, a: areaOf(old), why: LIVE_SWAP_WHY, stop: old,
        from: SeedFrom(day: at.day, part: at.part), city: city)
    d.seeds.insert(seed, at: 0)
}

/// 附近（手機算的那幾個）換掉 stopId 那一站，放在它原本的位置。換好回提示條那一句、ok 是 true；
/// 換不成回原因、d 不動
func nearbySwapPlace(_ d: inout AppState, _ stopId: String, _ p: Place) -> (ok: Bool, said: String) {
    guard var trip = d.trip, let x = findItem(trip, stopId), x.it.status == .kept else {
        return (ok: false, said: "找不到要換掉的那一站")
    }
    if usedIds(trip).contains(p.id) { return (ok: false, said: "「\(p.n)」已經排在這趟裡了") }
    if let err = replaceWith(&trip, stopId, p) { return (ok: false, said: err) }
    let city: String = trip.cityNow.key
    d.trip = trip
    // 自己加的、點名要的由 returnSwapped 收（WantedStops.swift）；它沒收到、但看得出是他自己放的，下面補收
    returnSwapped(&d, x.it, why: LIVE_SWAP_WHY)
    liveKeepOwn(&d, x.it, x.s, city)
    return (ok: true, said: "「\(x.it.n)」換成「\(p.n)」了。")
}

/// 附近（AI 找的）換掉 stopId 那一站：ops 是查過地圖的那一步（askReplaceOp）。
/// 換的規則跟「換一個」同一條（swapTakeIdea）。回提示條那一句；沒換成是 nil、d 不動
func nearbySwapIdea(_ d: inout AppState, _ stopId: String, _ ops: [Any]) -> String? {
    guard let trip = d.trip, let x = findItem(trip, stopId) else { return nil }
    var next: AppState = d
    guard let said = swapTakeIdea(&next, stopId, ops, why: LIVE_SWAP_WHY) else { return nil }
    liveKeepOwn(&next, x.it, x.s, trip.cityNow.key)
    d = next
    return said
}

/* ---------- 別天也去 ---------- */

/// 複製過去的站寫的原因。跟自己加進來的同一句，重排才認得是他自己放的（ReplanDay.swift 的 REPLAN_OWN_WHY）
let COPY_WHY: String = "你自己加進來的"

/// 「別天也去」那張半頁的一列
struct CopyDayRow: Equatable, Sendable {
    var day: Int
    /// 能不能選。不能選的原因在 note
    var open: Bool
    /// 「現在在這」「在路上」「已經過了」「已經有這一站」；能選的是那一格現在排了誰，空的是「空著」
    var note: String
}

/// 兩站是不是同一個地方：名字一樣
private func copySame(_ a: Stop, _ b: Stop) -> Bool {
    return a.n.trimmingCharacters(in: .whitespacesAndNewlines) == b.n.trimmingCharacters(in: .whitespacesAndNewlines)
}

/// 每一天一列，同一個時段。原本那天、在路上、已經過了、那一格已經有同一站的不能選
func copyDayRows(_ t: Trip, _ id: String, _ now: TripNow?) -> [CopyDayRow] {
    guard let x = findItem(t, id) else { return [] }
    var out: [CopyDayRow] = []
    for day in stride(from: 1, through: t.days, by: 1) {
        if day == x.s.day {
            out.append(CopyDayRow(day: day, open: false, note: "現在在這"))
            continue
        }
        guard let si = slotAt(t, day, x.s.part) else {
            out.append(CopyDayRow(day: day, open: false, note: "在路上"))
            continue
        }
        if slotPast(now, day, x.s.part) {
            out.append(CopyDayRow(day: day, open: false, note: "已經過了"))
            continue
        }
        let items: [Stop] = t.slots[si].items
        if items.contains(where: { (it: Stop) -> Bool in copySame(it, x.it) }) {
            out.append(CopyDayRow(day: day, open: false, note: "已經有這一站"))
            continue
        }
        let names: [String] = items.map { (it: Stop) -> String in it.n }
        out.append(CopyDayRow(day: day, open: true, note: names.isEmpty ? "空著" : names.joined(separator: "、")))
    }
    return out
}

/// 複製出來的那一站：新的代號，還沒去、沒訂、沒鎖。去過之後寫的那一句和照片、自己記的時間不帶；
/// 備註、要先訂、位置照帶。AI 加的還是寫 AI 加的
func copiedStop(_ it: Stop) -> Stop {
    var out: Stop = it
    out.id = newId("m")
    out.status = .kept
    out.swaps = 0
    out.why = COPY_WHY
    out.say = nil
    out.photos = nil
    out.lock = nil
    out.back = nil
    out.bookAt = nil
    out.go = nil
    out.goFrom = nil
    out.clock = nil
    return out
}

/// 把 id 那一站複製到 days 那幾天的同一個時段，接在那一格最後面。不能放的那幾天跳過。
/// 回提示條那一句；一天都沒放成是 nil、d 不動
func copyStopToDays(_ d: inout AppState, _ id: String, _ days: [Int], _ now: TripNow?) -> String? {
    guard var trip = d.trip, let x = findItem(trip, id) else { return nil }
    let open: Set<Int> = Set<Int>(
        copyDayRows(trip, id, now).filter { (r: CopyDayRow) -> Bool in r.open }.map { (r: CopyDayRow) -> Int in r.day })
    var done: [Int] = []
    for day in days.sorted() where open.contains(day) && !done.contains(day) {
        guard let si = slotAt(trip, day, x.s.part) else { continue }
        trip.slots[si].items.append(copiedStop(x.it))
        trip.slots[si].gotStop()
        done.append(day)
    }
    if done.isEmpty { return nil }
    d.trip = trip
    let list: String = done.map { (n: Int) -> String in "第 \(n) 天" }.joined(separator: "、")
    return "「\(x.it.n)」也放到\(list)\(PART[need: x.s.part])了。"
}
