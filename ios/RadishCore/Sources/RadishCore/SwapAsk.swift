// 沒有資料包的城市「換一個」：請 AI 給三個候選，看了再挑（2026-12-26）。
// 後端沒有專門的一條路，走聊天那條（/v1/ask 的 chat）：送一句 app 組好的話，請它在 ops 放三個 replace，
// 收到之後不套用，拿來當候選；點了哪一個，才照聊天的 replace 查地圖、換上去。
// 這句話自己填金鑰、連電腦、走後端三條路共用。純函式，不連網；叫 AI 在 app 的 AppStore+SwapAsk.swift。
import Foundation

/// 一次最多列幾個
let SWAP_ASK_MAX: Int = 3
/// AI 給的位置離原本那一站直線超過這麼多公里，就不算附近，不列
let SWAP_ASK_KM: Double = 10
/// 再找的時候，最多提幾個前面給過的
private let SWAP_ASK_SEEN: Int = 9

/// AI 給的一個候選。每一欄都還沒核對過
struct SwapIdea: Identifiable, Equatable, Sendable {
    /// 名字整理過的樣子，同一份清單裡不會重複
    var id: String
    var place: AiPlace
    /// 離原本那一站大概幾公里（直線加三成，跟別處的估法一樣）。有一邊沒有位置就是 nil
    var away: Double?
}

/// 這一站能不能請 AI 換一個：別的城市、還沒去過、不是住的地方。鎖住的可以，跟首爾的換一個一樣（鎖住只管重排）
func swapAskable(_ t: Trip, _ it: Stop) -> Bool {
    return !t.hasPack && it.status == .kept && !stopIsStay(t, it)
}

/* ---------- 送出去的 ---------- */

/// 送給 AI 的那一句。seen 是前面給過、沒挑的。
/// 位置只寫 AI 加的站：自己加的可能是朋友家，只送名字
func swapAskText(_ it: Stop, seen: [String] = []) -> String {
    var local: String = ""
    if it.mine != true && !it.kr.isEmpty { local = "（\(it.kr)）" }
    var at: String = ""
    if it.ai == true, let lat = it.lat, let lng = it.lng {
        at = "（它大概在緯度 \(String(format: "%.3f", lat))、經度 \(String(format: "%.3f", lng))）"
    }
    var out: String = "我要把 [\(it.id)]「\(it.n)」\(local)換掉。"
    out += "app 會把你放在 ops 裡的地方列成三個讓我挑，我點了才會換，所以三個都要放進 ops，只寫在 reply 我看不到。"
    out += "ops 放三個 replace，id 都是 \(it.id)，with 是三個不同的 place 物件："
    out += "一樣是\(CAT[need: it.c])，s 都是 \(it.s.rawValue)，在這一站附近\(at)。"
    out += "附近想不滿三個，就補有名一點、遠一點的，5 公里內都可以，連鎖店的分店也可以。"
    out += "要是真的有的地方、有自己的名字，不要「某某小吃攤」這種統稱，也不要這一站或行程裡其他站裡面的一部分。"
    let old: [String] = Array(seen.suffix(SWAP_ASK_SEEN))
    if !old.isEmpty { out += "這幾個給過了，不要再給：\(old.joined(separator: "、"))。" }
    out += "tip 一句，30 字以內。reply 一句話就好。"
    return out
}

/// 送給 AI 的那一份行程：要換的那一站不標鎖住。提示詞寫了鎖住的站不能換，標著的話 AI 不會給
func swapAskTrip(_ t: Trip, _ stopId: String) -> Trip {
    var out: Trip = t
    if let x = findItem(out, stopId) { out.slots[x.si].items[x.ii].lock = nil }
    return out
}

/* ---------- 收回來的 ---------- */

private func swapText(_ v: Any?, _ max: Int) -> String {
    guard let s = v as? String else { return "" }
    return serverCut(oneLine(s).trimmingCharacters(in: .whitespacesAndNewlines), max)
}

/// 數字，寫成字串的也收
private func swapNum(_ v: Any?) -> Double? {
    if let s = v as? String { return Double(s.trimmingCharacters(in: .whitespacesAndNewlines)) }
    if let d = v as? Double { return d }
    if let i = v as? Int { return Double(i) }
    return nil
}

/// 認是不是同一個地方用的：整個名字，加上拿掉括號那一段的（「淺草寺（酸漿市）」也認得「淺草寺」）
private func swapKeys(_ name: String) -> [String] {
    var bare: String = ""
    var depth: Int = 0
    for ch in name {
        if ch == "（" || ch == "(" {
            depth += 1
        } else if ch == "）" || ch == ")" {
            depth = max(0, depth - 1)
        } else if depth == 0 {
            bare.append(ch)
        }
    }
    return [vetKey(name), vetKey(bare)].filter { (k: String) -> Bool in !k.isEmpty }
}

/// AI 回的 ops → 候選。不是換這一站的、沒名字的、重複的、行程裡已經有的、給過的、離太遠的都丟掉，最多 SWAP_ASK_MAX 個。
/// 一個都沒有回空的，畫面照實講
func swapIdeas(_ ops: [Any], _ t: Trip, _ stopId: String, seen: [String] = []) -> [SwapIdea] {
    guard let x = findItem(t, stopId) else { return [] }
    let city: CityInfo = t.cityNow
    var used: Set<String> = []
    for y in allItems(t) { used.formUnion(swapKeys(y.it.n) + swapKeys(y.it.kr)) }
    for name in seen { used.formUnion(swapKeys(name)) }
    var out: [SwapIdea] = []
    for raw in ops {
        if out.count >= SWAP_ASK_MAX { break }
        guard let o = raw as? [String: Any], (o["op"] as? String) == "replace", (o["id"] as? String) == stopId,
            let w = (o["with"] as? [String: Any]) ?? (o["place"] as? [String: Any])
        else { continue }
        let n: String = swapText(w["n"], 40)
        let kr: String = swapText(w["kr"], 60)
        guard let key = swapKeys(n).first else { continue }
        let keys: [String] = swapKeys(n) + swapKeys(kr)
        if keys.contains(where: { (k: String) -> Bool in used.contains(k) }) { continue }
        // 把首爾的地點搬過來的，換的時候也不會收（Chat.swift 的 chatMkPlace），先不列
        if PLACES.contains(where: { (p: Place) -> Bool in p.n == n || (!kr.isEmpty && p.kr == kr) }) { continue }
        var place: AiPlace = AiPlace(n: n)
        place.kr = kr.isEmpty ? nil : kr
        let tip: String = swapText(w["tip"], 80)
        place.tip = tip.isEmpty ? nil : tip
        let cat: Cat = (w["c"] as? String).flatMap { (c: String) -> Cat? in Cat(rawValue: c) } ?? x.it.c
        place.c = cat.rawValue
        let size: StopSize = (w["s"] as? String).flatMap { (s: String) -> StopSize? in StopSize(rawValue: s) } ?? x.it.s
        place.s = size.rawValue
        var away: Double? = nil
        if let lat = swapNum(w["lat"]), let lng = swapNum(w["lng"]) {
            if !aiSpotFits(city, lat, lng) { continue }
            away = km(GeoPt(x.it), GeoPt(lat: lat, lng: lng))
            // km() 是直線加三成，除回去
            if let far = away, far / 1.3 > SWAP_ASK_KM { continue }
            place.lat = lat
            place.lng = lng
        }
        used.formUnion(keys)
        out.append(SwapIdea(id: key, place: place, away: away))
    }
    return out
}

/* ---------- 換上去 ---------- */

/// 這個候選是不是已經在行程裡了。找到之後才從別站換上來、自己加的，列的時候擋不到
func swapHas(_ t: Trip, _ idea: SwapIdea) -> Bool {
    let keys: [String] = swapKeys(idea.place.n) + swapKeys(idea.place.kr ?? "")
    return allItems(t).contains { (x: Found) -> Bool in
        let here: [String] = swapKeys(x.it.n) + swapKeys(x.it.kr)
        return here.contains { (k: String) -> Bool in keys.contains(k) }
    }
}

/// 挑了的那一個寫成一步，拿去查地圖（IO/PlaceVet.swift 的 vetPlaces），跟聊天的 replace 同一種
func swapIdeaOp(_ idea: SwapIdea, _ stopId: String) -> [String: Any] {
    return opJSON(Op.replace(id: stopId, with: OpPlace.place(idea.place)))
}

/// 把查過地圖的那一步套上去。回提示條那一句，沒換成是 nil、d 不動。
/// 使用者自己點的：鎖住的、自己加的站也換，不再問一次；從下次再來排回來的那一站放回去
func swapTakeIdea(_ d: inout AppState, _ stopId: String, _ ops: [Any]) -> String? {
    guard var trip = d.trip, let x = findItem(trip, stopId), x.it.status == .kept else { return nil }
    let old: Stop = x.it
    trip.slots[x.si].items[x.ii].lock = nil
    var seeds: [Seed] = d.seeds
    let done: (changes: [String], notes: [String]) = applyOps(&trip, &seeds, ops, nil, true)
    if done.changes.isEmpty { return nil }
    let name: String = trip.slots[x.si].items[x.ii].n
    d.trip = trip
    d.seeds = seeds
    returnSwapped(&d, old)
    return "「\(old.n)」換成「\(name)」了。"
}

/* ---------- 畫面上的字 ---------- */

/// 還沒查過地圖的候選掛的小標，跟換上去之後那一站的一樣（aiTag）
let SWAP_ASK_TAG: String = "AI 加的・未核對"
/// AI 有回，但一個能用的都沒有
let SWAP_ASK_NONE: String = "這次沒找到可以換的，可以再試一次。"
/// 沒網路，沒有送
let SWAP_ASK_OFFLINE: String = "現在沒有網路，找不了。連上再試。"

/// 離原本那一站多遠
func swapAwayText(_ away: Double?) -> String? {
    guard let away = away else { return nil }
    if away < 0.1 { return "就在原本那站旁邊（估）" }
    return "離原本那站約 \(String(format: "%.1f", away)) 公里（估）"
}

/// 按之前寫的那一行：會算一句、還剩幾句。不限句數的（自己的金鑰、連電腦）是 nil
func swapCostText(_ left: Int?) -> String? {
    guard let left = left else { return nil }
    return "會用掉一句，AI 有回答才算。這趟還能問 AI \(left) 句。"
}
